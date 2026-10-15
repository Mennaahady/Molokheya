import { describe, expect, it } from "vitest";
import { InMemoryUsageStore } from "../src/usage-store";

describe("InMemoryUsageStore", () => {
  it("starts every scope and day at zero", async () => {
    const store = new InMemoryUsageStore();
    expect(await store.count("u:a", "2026-10-15")).toBe(0);
  });

  it("reserves slots up to the limit, then refuses without counting", async () => {
    const store = new InMemoryUsageStore();
    expect(await store.reserve("u:a", "2026-10-15", 2)).toEqual({ allowed: true, count: 1 });
    expect(await store.reserve("u:a", "2026-10-15", 2)).toEqual({ allowed: true, count: 2 });
    expect(await store.reserve("u:a", "2026-10-15", 2)).toEqual({ allowed: false, count: 2 });
    expect(await store.count("u:a", "2026-10-15")).toBe(2);
  });

  it("gives a slot back on release and never goes below zero", async () => {
    const store = new InMemoryUsageStore();
    await store.reserve("u:a", "2026-10-15", 5);
    await store.release("u:a", "2026-10-15");
    expect(await store.count("u:a", "2026-10-15")).toBe(0);
    await store.release("u:a", "2026-10-15");
    expect(await store.count("u:a", "2026-10-15")).toBe(0);
  });

  it("keeps scopes independent", async () => {
    const store = new InMemoryUsageStore();
    await store.reserve("u:a", "2026-10-15", 5);
    expect(await store.count("u:b", "2026-10-15")).toBe(0);
    expect(await store.count("global", "2026-10-15")).toBe(0);
  });

  it("starts a new day from zero", async () => {
    const store = new InMemoryUsageStore();
    await store.reserve("u:a", "2026-10-15", 5);
    expect(await store.count("u:a", "2026-10-16")).toBe(0);
  });

  it("never hands out more slots than the limit under parallel reservations", async () => {
    const store = new InMemoryUsageStore();
    const results = await Promise.all(
      Array.from({ length: 50 }, () => store.reserve("u:a", "2026-10-15", 8)),
    );
    expect(results.filter((r) => r.allowed).length).toBe(8);
    expect(await store.count("u:a", "2026-10-15")).toBe(8);
  });
});
