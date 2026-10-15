import { describe, expect, it } from "vitest";
import { cairoDayKey } from "../src/day";

describe("cairoDayKey", () => {
  // January: Cairo is UTC+2, so local midnight is 22:00 UTC.
  it("is still the same day one second before Cairo midnight", () => {
    expect(cairoDayKey(new Date("2026-01-15T21:59:59Z"))).toBe("2026-01-15");
  });

  it("rolls over exactly at Cairo midnight", () => {
    expect(cairoDayKey(new Date("2026-01-15T22:00:00Z"))).toBe("2026-01-16");
  });

  it("uses Cairo's summer offset (UTC+3) in July", () => {
    expect(cairoDayKey(new Date("2026-07-15T20:59:59Z"))).toBe("2026-07-15");
    expect(cairoDayKey(new Date("2026-07-15T21:00:00Z"))).toBe("2026-07-16");
  });
});
