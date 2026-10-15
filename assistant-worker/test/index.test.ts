import { describe, expect, it } from "vitest";
import worker, { type Env } from "../src/index";

// The deployed Worker once answered Cloudflare error 1101 on EVERY route
// because the Anthropic secret was not set yet and the entry point called
// .trim() on undefined. These tests drive the real entry point, with no
// secret, to keep that from coming back.

const ENV_WITHOUT_KEY = {
  FIREBASE_PROJECT_ID: "molokheyaapp",
  ALLOWED_ORIGINS: "https://molokheyaapp.web.app,https://molokheya-app.com",
  USAGE: {} as unknown,
} as unknown as Env;

describe("Worker entry point without the Anthropic secret", () => {
  it("still refuses an unsigned request with 401", async () => {
    const res = await worker.fetch(
      new Request("https://assistant.example/chat", { method: "POST", body: "{}" }),
      ENV_WITHOUT_KEY,
    );
    expect(res.status).toBe(401);
  });

  it("still answers CORS preflight for an allowed origin and refuses a foreign one", async () => {
    const ok = await worker.fetch(
      new Request("https://assistant.example/chat", {
        method: "OPTIONS",
        headers: { origin: "https://molokheyaapp.web.app" },
      }),
      ENV_WITHOUT_KEY,
    );
    expect(ok.status).toBe(204);

    const foreign = await worker.fetch(
      new Request("https://assistant.example/chat", {
        method: "OPTIONS",
        headers: { origin: "https://evil.example" },
      }),
      ENV_WITHOUT_KEY,
    );
    expect(foreign.status).toBe(403);
  });

  it("returns 404 for other paths rather than crashing", async () => {
    const res = await worker.fetch(new Request("https://assistant.example/"), ENV_WITHOUT_KEY);
    expect(res.status).toBe(404);
  });
});
