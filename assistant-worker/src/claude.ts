import type Anthropic from "@anthropic-ai/sdk";
import { MAX_OUTPUT_TOKENS, MODELS, PLUS_REQUIRED_SENTINEL } from "./config";
import type { Tier } from "./limits";
import { userContent } from "./prompt";
import type { Locale, Snapshot, Turn } from "./types";

export type ClaudeResult =
  | { kind: "reply"; text: string }
  | { kind: "plus_required" }
  | { kind: "declined" };

/**
 * The secret as the Worker should use it. A secret pasted on Windows can
 * carry a trailing CR or spaces, and one that was never set is undefined:
 * both must surface as a clear error at the Claude call, never as a crash
 * that takes down every route (Cloudflare error 1101).
 */
export function requireApiKey(raw: string | undefined): string {
  const key = raw?.trim();
  if (!key) throw new Error("ANTHROPIC_API_KEY is not set on this Worker");
  return key;
}

export interface MessagesApi {
  create(params: Anthropic.MessageCreateParamsNonStreaming): Promise<Anthropic.Message>;
}

export async function askClaude(
  api: MessagesApi,
  args: {
    tier: Tier;
    system: string;
    locale: Locale;
    history: Turn[];
    message: string;
    snapshot?: Snapshot;
  },
): Promise<ClaudeResult> {
  const free = args.tier === "free";
  const params: Anthropic.MessageCreateParamsNonStreaming = {
    model: MODELS[args.tier],
    max_tokens: MAX_OUTPUT_TOKENS[args.tier],
    system: [{ type: "text", text: args.system, cache_control: { type: "ephemeral" } }],
    messages: [
      ...args.history.map((t) => ({ role: t.role, content: t.content })),
      {
        role: "user" as const,
        content: `[app language: ${args.locale}]\n${userContent(args.message, args.snapshot)}`,
      },
    ],
    output_config: { effort: free ? "low" : "medium" },
    // Short how-to answers do not need to think, and thinking tokens would
    // eat into a small max_tokens. Sonnet 5.5 rejects "disabled", so Plus
    // keeps adaptive thinking at medium effort.
    ...(free ? { thinking: { type: "disabled" as const } } : {}),
  };

  const response = await api.create(params);
  // A reply cut off mid-sentence is worse than a polite fallback. On the Plus
  // route thinking tokens share max_tokens, so this can happen.
  if (response.stop_reason === "refusal" || response.stop_reason === "max_tokens") {
    return { kind: "declined" };
  }

  const text = response.content
    .filter((block): block is Anthropic.TextBlock => block.type === "text")
    .map((block) => block.text)
    .join("")
    .trim();

  if (text.toUpperCase().includes(PLUS_REQUIRED_SENTINEL)) {
    return free ? { kind: "plus_required" } : { kind: "declined" };
  }
  if (text === "") return { kind: "declined" };
  return { kind: "reply", text };
}
