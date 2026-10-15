import Anthropic from "@anthropic-ai/sdk";
import { verifyFirebaseToken } from "./auth";
import { askClaude } from "./claude";
import { isPlus } from "./entitlement";
import guide from "../guide/app_guide.md";
import { handleRequest } from "./handler";
import { buildSystem } from "./prompt";
import type { UsageCounter } from "./usage-counter";
import { DurableObjectUsageStore } from "./usage-store";

export { UsageCounter } from "./usage-counter";

export interface Env {
  ANTHROPIC_API_KEY: string;
  FIREBASE_PROJECT_ID: string;
  ALLOWED_ORIGINS: string;
  USAGE: DurableObjectNamespace<UsageCounter>;
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    // A secret pasted on Windows can carry a trailing CR or spaces, which
    // would otherwise be sent inside the x-api-key header.
    const client = new Anthropic({ apiKey: env.ANTHROPIC_API_KEY.trim() });
    return handleRequest(request, {
      allowedOrigins: env.ALLOWED_ORIGINS.split(",").map((o) => o.trim()),
      verify: (token) => verifyFirebaseToken(token, env.FIREBASE_PROJECT_ID),
      isPlus: (uid, idToken) =>
        isPlus({ projectId: env.FIREBASE_PROJECT_ID, uid, idToken, now: new Date() }),
      usage: new DurableObjectUsageStore(env.USAGE),
      claude: (args) =>
        askClaude(client.messages, { ...args, system: buildSystem({ tier: args.tier, guide }) }),
      now: () => new Date(),
    });
  },
};
