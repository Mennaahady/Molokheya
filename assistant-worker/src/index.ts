import Anthropic from "@anthropic-ai/sdk";
import { verifyFirebaseToken } from "./auth";
import { askClaude, requireApiKey } from "./claude";
import { isPlus } from "./entitlement";
import guide from "../guide/app_guide.md";
import { handleRequest } from "./handler";
import { buildSystem } from "./prompt";
import type { UsageCounter } from "./usage-counter";
import { DurableObjectUsageStore } from "./usage-store";

export { UsageCounter } from "./usage-counter";

export interface Env {
  // Optional on purpose: a Worker deployed before its secret is set must
  // still answer 401 and CORS correctly and fail soft at the Claude call.
  ANTHROPIC_API_KEY?: string;
  FIREBASE_PROJECT_ID: string;
  ALLOWED_ORIGINS: string;
  // Daily cap across all users. Raise it with `wrangler secret`/vars when
  // usage grows; unset or invalid falls back to LIMITS.global.
  GLOBAL_DAILY_LIMIT?: string;
  USAGE: DurableObjectNamespace<UsageCounter>;
}

function parseLimit(raw: string | undefined): number | undefined {
  const n = Number(raw);
  return Number.isInteger(n) && n > 0 ? n : undefined;
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    return handleRequest(request, {
      allowedOrigins: env.ALLOWED_ORIGINS.split(",").map((o) => o.trim()),
      verify: (token) => verifyFirebaseToken(token, env.FIREBASE_PROJECT_ID),
      isPlus: (uid, idToken) =>
        isPlus({ projectId: env.FIREBASE_PROJECT_ID, uid, idToken, now: new Date() }),
      usage: new DurableObjectUsageStore(env.USAGE),
      claude: (args) => {
        // Built per call, and only here, so a missing key fails this one
        // request softly instead of throwing on every route.
        const client = new Anthropic({ apiKey: requireApiKey(env.ANTHROPIC_API_KEY) });
        return askClaude(client.messages, {
          ...args,
          system: buildSystem({ tier: args.tier, guide }),
        });
      },
      now: () => new Date(),
      globalLimit: parseLimit(env.GLOBAL_DAILY_LIMIT),
    });
  },
};
