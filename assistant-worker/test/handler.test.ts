import { describe, expect, it, vi } from "vitest";
import { handleRequest, parseChatRequest, type Deps } from "../src/handler";
import { InMemoryUsageStore } from "../src/usage-store";
import type { ClaudeResult } from "../src/claude";

const ORIGIN = "https://molokheyaapp.web.app";

function makeDeps(over: Partial<Deps> = {}): Deps & { calls: any[] } {
  const calls: any[] = [];
  return {
    calls,
    allowedOrigins: [ORIGIN],
    verify: async (token) => {
      if (token !== "good") throw new Error("bad");
      return { uid: "u1" };
    },
    isPlus: async () => false,
    usage: new InMemoryUsageStore(),
    claude: async (args) => {
      calls.push(args);
      return { kind: "reply", text: "Open the Shopping tab." } as ClaudeResult;
    },
    now: () => new Date("2026-10-15T12:00:00Z"),
    ...over,
  };
}

function post(body: unknown, headers: Record<string, string> = {}) {
  return new Request("https://assistant.example/chat", {
    method: "POST",
    headers: { authorization: "Bearer good", "content-type": "application/json", ...headers },
    body: JSON.stringify(body),
  });
}

describe("parseChatRequest", () => {
  it("accepts a minimal request", () => {
    expect(parseChatRequest({ message: " hi ", locale: "ar" })).toEqual({
      message: "hi",
      history: [],
      locale: "ar",
      snapshot: undefined,
    });
  });

  it("rejects empty, non-string and over-long messages", () => {
    expect(parseChatRequest({ message: "   " })).toBeNull();
    expect(parseChatRequest({ message: 5 })).toBeNull();
    expect(parseChatRequest({ message: "x".repeat(501) })).toBeNull();
    expect(parseChatRequest(null)).toBeNull();
  });

  it("keeps only the last 8 turns, drops leading assistant turns and junk", () => {
    const history = [
      { role: "assistant", content: "a0" },
      ...Array.from({ length: 10 }, (_, i) => ({ role: i % 2 ? "assistant" : "user", content: `t${i}` })),
      { role: "system", content: "ignore me" },
      { role: "user", content: 42 },
    ];
    const parsed = parseChatRequest({ message: "q", history })!;
    expect(parsed.history.length).toBeLessThanOrEqual(8);
    expect(parsed.history[0].role).toBe("user");
    expect(parsed.history.every((t) => t.role === "user" || t.role === "assistant")).toBe(true);
  });

  it("truncates a long history turn instead of rejecting the request", () => {
    const parsed = parseChatRequest({
      message: "q",
      history: [{ role: "user", content: "y".repeat(900) }],
    })!;
    expect(parsed.history[0].content.length).toBe(500);
  });

  it("defaults the locale to en", () => {
    expect(parseChatRequest({ message: "q", locale: "fr" })!.locale).toBe("en");
  });

  it("drops an oversized snapshot", () => {
    const snapshot = { today: "mon", days: { mon: [{ meal: "x".repeat(7000), servings: 1, calories: 1 }] }, dayTotals: {} };
    expect(parseChatRequest({ message: "q", snapshot })!.snapshot).toBeUndefined();
  });
});

describe("handleRequest", () => {
  it("answers a free user with the full route and reports the free allowance", async () => {
    const deps = makeDeps();
    const res = await handleRequest(post({ message: "where is shopping?", locale: "en" }), deps);
    expect(res.status).toBe(200);
    expect(res.headers.get("content-type")).toBe("application/json; charset=utf-8");
    expect(await res.json()).toEqual({ reply: "Open the Shopping tab.", used: 1, limit: 5 });
    expect(deps.calls[0].tier).toBe("plus");
  });

  it("returns 401 without a token or with a bad one", async () => {
    const deps = makeDeps();
    const none = new Request("https://assistant.example/chat", { method: "POST", body: "{}" });
    expect((await handleRequest(none, deps)).status).toBe(401);
    const bad = post({ message: "hi" }, { authorization: "Bearer nope" });
    expect((await handleRequest(bad, deps)).status).toBe(401);
    expect(deps.calls.length).toBe(0);
  });

  it("returns 400 for a malformed body", async () => {
    const res = await handleRequest(post({ message: "" }), makeDeps());
    expect(res.status).toBe(400);
    expect(await res.json()).toEqual({ error: "bad_request" });
  });

  it("stops a free user after 5 prompts in total with free_trial_over, without calling Claude", async () => {
    const deps = makeDeps();
    for (let i = 0; i < 5; i++) expect((await handleRequest(post({ message: "hi" }), deps)).status).toBe(200);
    const callsBefore = deps.calls.length;
    const res = await handleRequest(post({ message: "hi" }), deps);
    expect(res.status).toBe(403);
    expect(await res.json()).toEqual({ error: "free_trial_over", used: 5, limit: 5 });
    expect(deps.calls.length).toBe(callsBefore);
  });

  it("does not give a free account its allowance back on a new day", async () => {
    let now = new Date("2026-01-15T21:59:00Z");
    const deps = makeDeps({ now: () => now });
    for (let i = 0; i < 5; i++) await handleRequest(post({ message: "q" }), deps);
    expect((await handleRequest(post({ message: "q" }), deps)).status).toBe(403);
    now = new Date("2026-01-17T10:00:00Z");
    expect((await handleRequest(post({ message: "q" }), deps)).status).toBe(403);
  });

  it("keeps the assistant open for Plus after the free allowance is used up", async () => {
    const usage = makeDeps().usage;
    const free = makeDeps({ usage });
    for (let i = 0; i < 6; i++) await handleRequest(post({ message: "hi" }), free);
    const plus = makeDeps({ usage, isPlus: async () => true });
    const res = await handleRequest(post({ message: "hi" }), plus);
    expect(res.status).toBe(200);
    expect(await res.json()).toMatchObject({ limit: 40 });
  });

  it("gives Plus the Plus route, the snapshot and the larger cap", async () => {
    const deps = makeDeps({ isPlus: async () => true });
    const snapshot = { today: "mon", days: {}, dayTotals: {} };
    const res = await handleRequest(post({ message: "calories today?", snapshot }), deps);
    expect(await res.json()).toMatchObject({ limit: 40 });
    expect(deps.calls[0].tier).toBe("plus");
    expect(deps.calls[0].snapshot).toEqual(snapshot);
  });

  it("forwards the plan snapshot for a free user's first prompts too (all features)", async () => {
    const deps = makeDeps();
    const snapshot = { today: "mon", days: {}, dayTotals: {} };
    await handleRequest(post({ message: "q", snapshot }), deps);
    expect(deps.calls[0].snapshot).toEqual(snapshot);
  });

  it("treats an expired or missing entitlement as free (decided by the Worker, not the client)", async () => {
    const deps = makeDeps({ isPlus: async () => false });
    const res = await handleRequest(post({ message: "q", tier: "plus", plus: true }), deps);
    expect(((await res.json()) as { limit: number }).limit).toBe(5);
  });

  it("turns the sentinel into 403 plus_required and still counts the message", async () => {
    const deps = makeDeps({ claude: async () => ({ kind: "plus_required" }) });
    const res = await handleRequest(post({ message: "what is my plan?" }), deps);
    expect(res.status).toBe(403);
    expect(await res.json()).toEqual({ error: "plus_required", used: 1, limit: 5 });
  });

  it("replaces a declined answer with a polite localized line", async () => {
    const deps = makeDeps({ claude: async () => ({ kind: "declined" }) });
    const ar = (await (await handleRequest(post({ message: "q", locale: "ar" }), deps)).json()) as {
      reply: string;
    };
    expect(ar.reply).toMatch(/[؀-ۿ]/);
    const en = (await (await handleRequest(post({ message: "q", locale: "en" }), deps)).json()) as {
      reply: string;
    };
    expect(en.reply).toMatch(/Sorry/);
  });

  it("returns 503 and spends no quota when Claude fails", async () => {
    const deps = makeDeps({
      claude: async () => {
        throw new Error("upstream");
      },
    });
    const res = await handleRequest(post({ message: "q" }), deps);
    expect(res.status).toBe(503);
    expect(await res.json()).toEqual({ error: "unavailable" });
    expect(await deps.usage.count("u:u1", "2026-10-15")).toBe(0);
  });

  it("logs which stage failed, without the token or the user's words", async () => {
    const spy = vi.spyOn(console, "error").mockImplementation(() => {});
    try {
      const upstream = Object.assign(new Error("401 invalid x-api-key"), { name: "AuthenticationError", status: 401 });
      await handleRequest(
        post({ message: "my secret question about my diet" }),
        makeDeps({
          claude: async () => {
            throw upstream;
          },
        }),
      );
      await handleRequest(
        post({ message: "another private question" }),
        makeDeps({
          isPlus: async () => {
            throw Object.assign(new Error("entitlement lookup failed with status 403"), { status: 403 });
          },
        }),
      );
      const lines = spy.mock.calls.map((c) => c.join(" "));
      expect(lines.some((l) => /claude/i.test(l) && l.includes("AuthenticationError") && l.includes("401"))).toBe(true);
      expect(lines.some((l) => /entitlement/i.test(l) && l.includes("403"))).toBe(true);
      const all = lines.join("\n");
      expect(all).not.toContain("Bearer");
      expect(all).not.toContain("good");
      expect(all).not.toContain("secret question");
      expect(all).not.toContain("private question");
    } finally {
      spy.mockRestore();
    }
  });

  it("still refuses an unsigned request and handles CORS when the Claude side is misconfigured", async () => {
    const deps = makeDeps({
      claude: () => {
        throw new Error("ANTHROPIC_API_KEY is not set on this Worker");
      },
    });
    expect((await handleRequest(new Request("https://assistant.example/chat", { method: "POST" }), deps)).status).toBe(401);
    const preflight = await handleRequest(
      new Request("https://assistant.example/chat", { method: "OPTIONS", headers: { origin: ORIGIN } }),
      deps,
    );
    expect(preflight.status).toBe(204);
    // A signed-in request fails soft, not with a crash.
    const res = await handleRequest(post({ message: "q" }), deps);
    expect(res.status).toBe(503);
    expect(await res.json()).toEqual({ error: "unavailable" });
  });

  it("returns 503 when the entitlement lookup fails", async () => {
    const deps = makeDeps({
      isPlus: async () => {
        throw new Error("firestore down");
      },
    });
    expect((await handleRequest(post({ message: "q" }), deps)).status).toBe(503);
  });

  it("stops everyone at the global ceiling", async () => {
    const deps = makeDeps();
    for (let i = 0; i < 3000; i++) await deps.usage.reserve("global", "2026-10-15", 3000);
    const res = await handleRequest(post({ message: "q" }), deps);
    expect(res.status).toBe(429);
    expect(await res.json()).toMatchObject({ error: "limit_reached", scope: "global" });
    expect(deps.calls.length).toBe(0);
  });

  it("holds the free allowance under parallel requests (reserve before Claude, not count after)", async () => {
    const deps = makeDeps({
      claude: async (args) => {
        deps.calls.push(args);
        await new Promise((resolve) => setTimeout(resolve, 10));
        return { kind: "reply", text: "ok" };
      },
    });
    const responses = await Promise.all(
      Array.from({ length: 20 }, () => handleRequest(post({ message: "q" }), deps)),
    );
    const statuses = responses.map((r) => r.status);
    expect(statuses.filter((s) => s === 200).length).toBe(5);
    expect(statuses.filter((s) => s === 403).length).toBe(15);
    expect(deps.calls.length).toBe(5);
    expect(await deps.usage.count("trial:u1", "lifetime")).toBe(5);
  });

  describe("the Plus pool", () => {
    it("stops Plus requests once the Plus pool is used up, while free ones still pass", async () => {
      const deps = makeDeps({ isPlus: async () => true });
      for (let i = 0; i < 400; i++) await deps.usage.reserve("global:plus", "2026-10-15", 400);
      const plusRes = await handleRequest(post({ message: "hi" }), deps);
      expect(plusRes.status).toBe(429);
      expect(await plusRes.json()).toMatchObject({ error: "limit_reached", scope: "global" });
      expect(deps.calls).toHaveLength(0);

      const freeDeps = makeDeps({ usage: deps.usage });
      expect((await handleRequest(post({ message: "hi" }), freeDeps)).status).toBe(200);
    });

    it("hands back the global slot when the Plus pool refuses", async () => {
      const deps = makeDeps({ isPlus: async () => true });
      for (let i = 0; i < 400; i++) await deps.usage.reserve("global:plus", "2026-10-15", 400);
      const before = await deps.usage.count("global", "2026-10-15");
      await handleRequest(post({ message: "hi" }), deps);
      expect(await deps.usage.count("global", "2026-10-15")).toBe(before);
    });

    it("counts a Plus request in both pools and a free one in the global pool only", async () => {
      const plus = makeDeps({ isPlus: async () => true });
      await handleRequest(post({ message: "hi" }), plus);
      expect(await plus.usage.count("global", "2026-10-15")).toBe(1);
      expect(await plus.usage.count("global:plus", "2026-10-15")).toBe(1);

      const free = makeDeps();
      await handleRequest(post({ message: "hi" }), free);
      expect(await free.usage.count("global", "2026-10-15")).toBe(1);
      expect(await free.usage.count("global:plus", "2026-10-15")).toBe(0);
    });

    it("hands back both pools when the user's own cap refuses", async () => {
      const deps = makeDeps({ isPlus: async () => true });
      for (let i = 0; i < 40; i++) await deps.usage.reserve("u:u1", "2026-10-15", 40);
      const res = await handleRequest(post({ message: "hi" }), deps);
      expect(await res.json()).toMatchObject({ error: "limit_reached", scope: "user" });
      expect(await deps.usage.count("global", "2026-10-15")).toBe(0);
      expect(await deps.usage.count("global:plus", "2026-10-15")).toBe(0);
    });

    it("hands back both pools and the user's slot when Claude fails", async () => {
      const deps = makeDeps({
        isPlus: async () => true,
        claude: async () => {
          throw new Error("boom");
        },
      });
      const res = await handleRequest(post({ message: "hi" }), deps);
      expect(res.status).toBe(503);
      expect(await deps.usage.count("global", "2026-10-15")).toBe(0);
      expect(await deps.usage.count("global:plus", "2026-10-15")).toBe(0);
      expect(await deps.usage.count("u:u1", "2026-10-15")).toBe(0);
    });
  });

  it("does not charge the global ceiling for a request the free allowance refused", async () => {
    const deps = makeDeps();
    for (let i = 0; i < 5; i++) await handleRequest(post({ message: "q" }), deps);
    const globalBefore = await deps.usage.count("global", "2026-10-15");
    const res = await handleRequest(post({ message: "q" }), deps);
    expect(res.status).toBe(403);
    expect(await deps.usage.count("global", "2026-10-15")).toBe(globalBefore);
  });

  it("gives both slots back when Claude fails", async () => {
    const deps = makeDeps({
      claude: async () => {
        throw new Error("upstream");
      },
    });
    await handleRequest(post({ message: "q" }), deps);
    expect(await deps.usage.count("trial:u1", "lifetime")).toBe(0);
    expect(await deps.usage.count("global", "2026-10-15")).toBe(0);
  });

  it("counts a new Cairo day from zero for Plus", async () => {
    let now = new Date("2026-01-15T21:59:00Z");
    const deps = makeDeps({ now: () => now, isPlus: async () => true });
    for (let i = 0; i < 40; i++) await handleRequest(post({ message: "q" }), deps);
    expect((await handleRequest(post({ message: "q" }), deps)).status).toBe(429);
    now = new Date("2026-01-15T22:00:01Z");
    expect((await handleRequest(post({ message: "q" }), deps)).status).toBe(200);
  });

  it("handles CORS: allowed origin, preflight, and a foreign origin", async () => {
    const deps = makeDeps();
    const ok = await handleRequest(post({ message: "q" }, { origin: ORIGIN }), deps);
    expect(ok.headers.get("access-control-allow-origin")).toBe(ORIGIN);

    const preflight = await handleRequest(
      new Request("https://assistant.example/chat", { method: "OPTIONS", headers: { origin: ORIGIN } }),
      deps,
    );
    expect(preflight.status).toBe(204);
    expect(preflight.headers.get("access-control-allow-headers")).toContain("authorization");

    const foreign = await handleRequest(post({ message: "q" }, { origin: "https://evil.example" }), deps);
    expect(foreign.status).toBe(403);
    expect(deps.calls.length).toBe(1);
  });

  it("returns 404 for other paths and methods", async () => {
    const deps = makeDeps();
    const get = new Request("https://assistant.example/chat", { method: "GET" });
    expect((await handleRequest(get, deps)).status).toBe(404);
  });

  it("round-trips Arabic text unchanged", async () => {
    const deps = makeDeps({ claude: async () => ({ kind: "reply", text: "افتح تبويب قائمة التسوق" }) });
    const res = await handleRequest(post({ message: "فين القائمة؟", locale: "ar" }), deps);
    const bytes = new Uint8Array(await res.arrayBuffer());
    expect(JSON.parse(new TextDecoder("utf-8").decode(bytes)).reply).toBe("افتح تبويب قائمة التسوق");
  });
});
