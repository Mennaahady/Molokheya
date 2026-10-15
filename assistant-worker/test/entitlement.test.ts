import { describe, expect, it } from "vitest";
import { EntitlementLookupError, isPlus, planIsActive } from "../src/entitlement";

const NOW = new Date("2026-10-15T12:00:00Z");

describe("planIsActive", () => {
  it("is true for premium with no expiry", () => {
    expect(planIsActive({ tier: { stringValue: "premium" } }, NOW)).toBe(true);
  });

  it("is true for premium that expires in the future", () => {
    expect(
      planIsActive(
        { tier: { stringValue: "premium" }, expires_at: { stringValue: "2026-11-01T00:00:00Z" } },
        NOW,
      ),
    ).toBe(true);
  });

  it("is false for premium that has expired", () => {
    expect(
      planIsActive(
        { tier: { stringValue: "premium" }, expires_at: { stringValue: "2026-10-01T00:00:00Z" } },
        NOW,
      ),
    ).toBe(false);
  });

  it("is false for the free tier", () => {
    expect(planIsActive({ tier: { stringValue: "free" } }, NOW)).toBe(false);
  });

  it("fails closed on an unparseable expiry", () => {
    expect(
      planIsActive(
        { tier: { stringValue: "premium" }, expires_at: { stringValue: "garbage" } },
        NOW,
      ),
    ).toBe(false);
  });

  it("treats a null expiry as no expiry", () => {
    expect(
      planIsActive({ tier: { stringValue: "premium" }, expires_at: { nullValue: null } }, NOW),
    ).toBe(true);
  });
});

function fakeFetch(status: number, body: unknown, seen: { url?: string; auth?: string } = {}) {
  return (async (url: string, init?: RequestInit) => {
    seen.url = url;
    seen.auth = (init?.headers as Record<string, string>)?.authorization;
    return new Response(JSON.stringify(body), { status });
  }) as unknown as typeof fetch;
}

describe("isPlus", () => {
  it("reads the user's own subscription document with their token", async () => {
    const seen: { url?: string; auth?: string } = {};
    const result = await isPlus({
      projectId: "molokheyaapp",
      uid: "abc",
      idToken: "tok",
      now: NOW,
      fetchImpl: fakeFetch(200, { fields: { tier: { stringValue: "premium" } } }, seen),
    });
    expect(result).toBe(true);
    expect(seen.url).toBe(
      "https://firestore.googleapis.com/v1/projects/molokheyaapp/databases/(default)/documents/users/abc/subscription/current",
    );
    expect(seen.auth).toBe("Bearer tok");
  });

  it("is false when the document does not exist", async () => {
    await expect(
      isPlus({ projectId: "p", uid: "u", idToken: "t", now: NOW, fetchImpl: fakeFetch(404, {}) }),
    ).resolves.toBe(false);
  });

  it("throws when Firestore itself fails, so the caller can say unavailable", async () => {
    await expect(
      isPlus({ projectId: "p", uid: "u", idToken: "t", now: NOW, fetchImpl: fakeFetch(500, {}) }),
    ).rejects.toBeInstanceOf(EntitlementLookupError);
  });
});
