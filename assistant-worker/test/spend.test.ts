import { describe, expect, it } from "vitest";
import guide from "../guide/app_guide.md";
import { INPUT, LIMITS, MAX_OUTPUT_TOKENS } from "../src/config";
import { buildSystem } from "../src/prompt";
import { worstCaseDailyUsd, worstCaseInputTokens, worstCaseRequestUsd } from "../src/spend";

const systemChars = {
  free: buildSystem({ tier: "free", guide }).length,
  plus: buildSystem({ tier: "plus", guide }).length,
};

describe("worst-case spend", () => {
  it("a Plus request costs more than a free one (bigger snapshot and longer answers)", () => {
    expect(worstCaseRequestUsd("plus", systemChars.plus)).toBeGreaterThan(
      worstCaseRequestUsd("free", systemChars.free),
    );
  });

  it("counts a full-size snapshot only on the Plus route", () => {
    const extra = worstCaseInputTokens("plus", 1000) - worstCaseInputTokens("free", 1000);
    expect(extra).toBeGreaterThanOrEqual(INPUT.maxSnapshotChars / 2);
  });

  it("keeps the whole day under the ceiling Menna has been told", () => {
    // If this fails, a limit, a model price or an input cap changed: decide
    // whether the new number is acceptable, then update the figure here and
    // in COST_AND_SECURITY.md together.
    // About $12.76 at the time of writing, on deliberately pessimistic token counts.
    expect(worstCaseDailyUsd(systemChars)).toBeLessThanOrEqual(15);
  });

  it("stays under the ceiling even if every request of the day were a Plus one", () => {
    // Both routes run Haiku now, so the Plus pool is no longer what protects
    // the budget. If Plus moves to a dearer model again, restore the pool test.
    expect(LIMITS.global * worstCaseRequestUsd("plus", systemChars.plus)).toBeLessThanOrEqual(15);
  });

  it("reads the real output caps", () => {
    expect(MAX_OUTPUT_TOKENS).toEqual({ free: 500, plus: 1200 });
  });
});
