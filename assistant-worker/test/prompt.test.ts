import { describe, expect, it } from "vitest";
import { buildSystem, userContent } from "../src/prompt";

const GUIDE = "GUIDE-BODY";

describe("buildSystem", () => {
  it("includes the guide and the house rules", () => {
    const system = buildSystem({ tier: "free", guide: GUIDE });
    expect(system).toContain(GUIDE);
    expect(system).toMatch(/Egyptian/);
    expect(system).toMatch(/em dash/i);
  });

  it("tells the free route to answer PLUS_REQUIRED for personal questions", () => {
    expect(buildSystem({ tier: "free", guide: GUIDE })).toContain("PLUS_REQUIRED");
  });

  it("does not mention PLUS_REQUIRED on the Plus route", () => {
    expect(buildSystem({ tier: "plus", guide: GUIDE })).not.toContain("PLUS_REQUIRED");
  });

  it("tells the Plus route to use the snapshot and not to invent numbers", () => {
    const system = buildSystem({ tier: "plus", guide: GUIDE });
    expect(system).toContain("plan_snapshot");
  });

  it("is identical across calls so the cache prefix is stable", () => {
    expect(buildSystem({ tier: "plus", guide: GUIDE })).toBe(buildSystem({ tier: "plus", guide: GUIDE }));
  });
});

describe("userContent", () => {
  it("is the bare message with no snapshot", () => {
    expect(userContent("hello")).toBe("hello");
  });

  it("puts the snapshot before the question", () => {
    const content = userContent("how many calories today?", {
      today: "mon",
      days: {},
      dayTotals: {},
    });
    expect(content.startsWith("<plan_snapshot>")).toBe(true);
    expect(content.endsWith("how many calories today?")).toBe(true);
  });
});
