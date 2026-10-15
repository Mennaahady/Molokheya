import { describe, expect, it } from "vitest";
import { limitFor } from "../src/limits";

describe("limitFor", () => {
  it("returns the per-tier daily cap", () => {
    expect(limitFor("free")).toBe(8);
    expect(limitFor("plus")).toBe(40);
  });
});
