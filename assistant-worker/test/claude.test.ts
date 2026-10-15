import { describe, expect, it } from "vitest";
import { askClaude, requireApiKey, type MessagesApi } from "../src/claude";

describe("requireApiKey", () => {
  it("strips the whitespace and line endings a pasted secret can carry", () => {
    expect(requireApiKey("  sk-ant-key\r\n")).toBe("sk-ant-key");
  });

  it("throws a clear error, rather than a TypeError, when the secret is not set", () => {
    expect(() => requireApiKey(undefined)).toThrow(/ANTHROPIC_API_KEY is not set/);
    expect(() => requireApiKey("   ")).toThrow(/ANTHROPIC_API_KEY is not set/);
  });
});

function api(response: Record<string, unknown>, seen: { params?: any } = {}): MessagesApi {
  return {
    create: async (params: any) => {
      seen.params = params;
      return response as any;
    },
  };
}

const base = { locale: "en" as const, history: [], message: "where is shopping?", system: "SYS" };

describe("askClaude", () => {
  it("returns the text of a normal answer", async () => {
    const result = await askClaude(
      api({ stop_reason: "end_turn", content: [{ type: "text", text: "Open the Shopping tab." }] }),
      { ...base, tier: "free" },
    );
    expect(result).toEqual({ kind: "reply", text: "Open the Shopping tab." });
  });

  it("uses Haiku with thinking off for free and Sonnet for Plus", async () => {
    const free: { params?: any } = {};
    await askClaude(api({ stop_reason: "end_turn", content: [{ type: "text", text: "ok" }] }, free), {
      ...base,
      tier: "free",
    });
    expect(free.params.model).toBe("claude-haiku-5-5");
    expect(free.params.thinking).toEqual({ type: "disabled" });
    expect(free.params.output_config).toEqual({ effort: "low" });

    const plus: { params?: any } = {};
    await askClaude(api({ stop_reason: "end_turn", content: [{ type: "text", text: "ok" }] }, plus), {
      ...base,
      tier: "plus",
    });
    expect(plus.params.model).toBe("claude-sonnet-5-5");
    expect(plus.params.thinking).toBeUndefined();
  });

  it("marks the system prompt cacheable", async () => {
    const seen: { params?: any } = {};
    await askClaude(api({ stop_reason: "end_turn", content: [{ type: "text", text: "ok" }] }, seen), {
      ...base,
      tier: "free",
    });
    expect(seen.params.system[0].cache_control).toEqual({ type: "ephemeral" });
  });

  it("maps the sentinel to plus_required even with punctuation or whitespace", async () => {
    for (const text of ["PLUS_REQUIRED", "PLUS_REQUIRED.", "  plus_required \n", "`PLUS_REQUIRED`"]) {
      const result = await askClaude(
        api({ stop_reason: "end_turn", content: [{ type: "text", text }] }),
        { ...base, tier: "free" },
      );
      expect(result).toEqual({ kind: "plus_required" });
    }
  });

  it("never shows the sentinel to a Plus user", async () => {
    const result = await askClaude(
      api({ stop_reason: "end_turn", content: [{ type: "text", text: "PLUS_REQUIRED" }] }),
      { ...base, tier: "plus" },
    );
    expect(result).toEqual({ kind: "declined" });
  });

  it("maps a safety refusal to declined", async () => {
    const result = await askClaude(api({ stop_reason: "refusal", content: [] }), {
      ...base,
      tier: "plus",
    });
    expect(result).toEqual({ kind: "declined" });
  });

  it("never ships a reply cut off by max_tokens", async () => {
    const result = await askClaude(
      api({ stop_reason: "max_tokens", content: [{ type: "text", text: "Your Thursday has 1,8" }] }),
      { ...base, tier: "plus" },
    );
    expect(result).toEqual({ kind: "declined" });
  });

  it("maps an empty answer to declined", async () => {
    const result = await askClaude(
      api({ stop_reason: "end_turn", content: [{ type: "text", text: "   " }] }),
      { ...base, tier: "free" },
    );
    expect(result).toEqual({ kind: "declined" });
  });
});
