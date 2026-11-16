import type { ClaudeResult } from "./claude";
import { FREE_TRIAL_KEY, FREE_TRIAL_SCOPE_PREFIX, INPUT, LIMITS } from "./config";
import { cairoDayKey } from "./day";
import { limitFor, type Tier } from "./limits";
import type { ChatRequest, ErrorCode, Locale, Snapshot, Turn } from "./types";
import type { UsageStore } from "./usage-store";

export interface Deps {
  allowedOrigins: string[];
  verify(token: string): Promise<{ uid: string }>;
  isPlus(uid: string, idToken: string): Promise<boolean>;
  usage: UsageStore;
  claude(args: {
    tier: Tier;
    locale: Locale;
    history: Turn[];
    message: string;
    snapshot?: Snapshot;
  }): Promise<ClaudeResult>;
  now(): Date;
  /** Daily cap across all users; defaults to LIMITS.global. */
  globalLimit?: number;
}

const PLUS_POOL = "global:plus";

const FALLBACK: Record<Locale, string> = {
  en: "Sorry, I can't help with that one. Try asking where something is or how to use a feature.",
  ar: "آسف، مقدرش أساعد في ده. جرب تسأل عن مكان حاجة أو إزاي تستخدم ميزة.",
};

export function parseChatRequest(body: unknown): ChatRequest | null {
  if (typeof body !== "object" || body === null) return null;
  const b = body as Record<string, unknown>;
  if (typeof b.message !== "string") return null;
  const message = b.message.trim();
  if (message.length === 0 || message.length > INPUT.maxMessageChars) return null;

  const locale: Locale = b.locale === "ar" ? "ar" : "en";

  const history: Turn[] = [];
  const raw = Array.isArray(b.history) ? b.history : [];
  for (const entry of raw.slice(-INPUT.maxHistoryTurns)) {
    if (typeof entry !== "object" || entry === null) continue;
    const { role, content } = entry as Record<string, unknown>;
    if ((role !== "user" && role !== "assistant") || typeof content !== "string") continue;
    const text = content.trim().slice(0, INPUT.maxMessageChars);
    if (text.length === 0) continue;
    history.push({ role, content: text });
  }
  while (history.length > 0 && history[0].role !== "user") history.shift();

  let snapshot: Snapshot | undefined;
  if (typeof b.snapshot === "object" && b.snapshot !== null) {
    const size = JSON.stringify(b.snapshot).length;
    if (size <= INPUT.maxSnapshotChars) snapshot = b.snapshot as Snapshot;
  }

  return { message, history, locale, snapshot };
}

/**
 * Names the stage and the error class and status, nothing else: never the
 * token, never what the user typed. Without this a 503 is a blank wall.
 */
function logFailure(stage: "entitlement" | "claude", err: unknown): void {
  const e = (err ?? {}) as { name?: unknown; status?: unknown; message?: unknown };
  const name = typeof e.name === "string" ? e.name : "Error";
  const status = typeof e.status === "number" ? e.status : "n/a";
  const message = typeof e.message === "string" ? e.message.slice(0, 200) : "";
  console.error(`assistant ${stage} failed: ${name} status=${status} ${message}`);
}

function corsHeaders(origin: string | null, allowed: string[]): Record<string, string> | null {
  if (origin === null) return {}; // native apps send no Origin
  if (!allowed.includes(origin)) return null;
  return {
    "access-control-allow-origin": origin,
    "access-control-allow-headers": "authorization, content-type",
    "access-control-allow-methods": "POST, OPTIONS",
    "access-control-max-age": "86400",
    vary: "Origin",
  };
}

function json(
  status: number,
  body: { error?: ErrorCode; [key: string]: unknown },
  headers: Record<string, string>,
): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...headers, "content-type": "application/json; charset=utf-8" },
  });
}

export async function handleRequest(req: Request, deps: Deps): Promise<Response> {
  const origin = req.headers.get("origin");
  const cors = corsHeaders(origin, deps.allowedOrigins);
  if (cors === null) return json(403, { error: "bad_request" }, {});

  if (req.method === "OPTIONS") return new Response(null, { status: 204, headers: cors });
  if (new URL(req.url).pathname !== "/chat" || req.method !== "POST") {
    return json(404, { error: "bad_request" }, cors);
  }

  const authorization = req.headers.get("authorization") ?? "";
  const token = authorization.startsWith("Bearer ") ? authorization.slice(7) : "";
  if (token === "") return json(401, { error: "unauthorized" }, cors);

  let uid: string;
  try {
    uid = (await deps.verify(token)).uid;
  } catch {
    return json(401, { error: "unauthorized" }, cors);
  }

  let parsed: ChatRequest | null;
  try {
    parsed = parseChatRequest(await req.json());
  } catch {
    parsed = null;
  }
  if (parsed === null) return json(400, { error: "bad_request" }, cors);

  let plus: boolean;
  try {
    plus = await deps.isPlus(uid, token);
  } catch (err) {
    logFailure("entitlement", err);
    return json(503, { error: "unavailable" }, cors);
  }
  // A free account gets LIMITS.freeTrial prompts in total, with every feature (the Plus
  // route and the plan snapshot), then is asked to subscribe. Plus keeps its daily allowance.
  const tier: Tier = "plus";
  const limit = plus ? limitFor("plus") : LIMITS.freeTrial;

  // Reserve before spending: the check and the increment are one atomic step,
  // so a burst of parallel requests cannot all see room under the cap.
  const day = cairoDayKey(deps.now());
  const userScope = `u:${uid}`;

  const globalSlot = await deps.usage.reserve("global", day, deps.globalLimit ?? LIMITS.global);
  if (!globalSlot.allowed) {
    const used = await deps.usage.count(userScope, day);
    return json(429, { error: "limit_reached", scope: "global", used, limit }, cors);
  }
  // The Plus route has its own, smaller pool (see LIMITS.plusGlobal).
  if (plus) {
    const plusSlot = await deps.usage.reserve(PLUS_POOL, day, LIMITS.plusGlobal);
    if (!plusSlot.allowed) {
      await deps.usage.release("global", day);
      const used = await deps.usage.count(userScope, day);
      return json(429, { error: "limit_reached", scope: "global", used, limit }, cors);
    }
  }
  const releasePools = () =>
    Promise.all([
      deps.usage.release("global", day),
      ...(plus ? [deps.usage.release(PLUS_POOL, day)] : []),
    ]);
  // The free allowance is counted on its own scope and key, so it never shares a row with
  // a daily count and survives the day rolling over.
  const slotScope = plus ? userScope : `${FREE_TRIAL_SCOPE_PREFIX}${uid}`;
  const slotKey = plus ? day : FREE_TRIAL_KEY;
  const userSlot = await deps.usage.reserve(slotScope, slotKey, limit);
  if (!userSlot.allowed) {
    await releasePools();
    if (!plus) return json(403, { error: "free_trial_over", used: userSlot.count, limit }, cors);
    return json(
      429,
      { error: "limit_reached", scope: "user", used: userSlot.count, limit },
      cors,
    );
  }
  const used = userSlot.count;

  let result: ClaudeResult;
  try {
    result = await deps.claude({
      tier,
      locale: parsed.locale,
      history: parsed.history,
      message: parsed.message,
      snapshot: parsed.snapshot,
    });
  } catch (err) {
    logFailure("claude", err);
    // A failed call costs the user nothing.
    await Promise.all([deps.usage.release(slotScope, slotKey), releasePools()]);
    return json(503, { error: "unavailable" }, cors);
  }

  if (result.kind === "plus_required") {
    return json(403, { error: "plus_required", used, limit }, cors);
  }
  const reply = result.kind === "reply" ? result.text : FALLBACK[parsed.locale];
  return json(200, { reply, used, limit }, cors);
}
