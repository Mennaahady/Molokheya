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
  it("a Plus request costs far more than a free one, so the Plus pool needs its own cap", () => {
    expect(worstCaseRequestUsd("plus", systemChars.plus)).toBeGreaterThan(
      10 * worstCaseRequestUsd("free", systemChars.free),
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

  it("would have been far higher without the Plus pool", () => {
    const withoutPool = LIMITS.global * worstCaseRequestUsd("plus", systemChars.plus);
    expect(withoutPool).toBeGreaterThan(2 * worstCaseDailyUsd(systemChars));
  });

  it("reads the real output caps", () => {
    expect(MAX_OUTPUT_TOKENS).toEqual({ free: 500, plus: 1200 });
  });
});
