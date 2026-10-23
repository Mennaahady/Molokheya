import { beforeAll, describe, expect, it } from "vitest";
import { SignJWT, createLocalJWKSet, exportJWK, generateKeyPair, type JWK } from "jose";
import { verifyFirebaseToken } from "../src/auth";

const PROJECT = "molokheyaapp";
let privateKey: CryptoKey;
let otherPrivateKey: CryptoKey;
let keySet: ReturnType<typeof createLocalJWKSet>;

beforeAll(async () => {
  const pair = await generateKeyPair("RS256");
  const other = await generateKeyPair("RS256");
  privateKey = pair.privateKey;
  otherPrivateKey = other.privateKey;
  const jwk: JWK = { ...(await exportJWK(pair.publicKey)), kid: "k1", alg: "RS256", use: "sig" };
  keySet = createLocalJWKSet({ keys: [jwk] });
});

function sign(
  overrides: {
    aud?: string;
    iss?: string;
    exp?: string | number;
    sub?: string;
    key?: CryptoKey;
    /** The provider Firebase stamps into every ID token. `null` leaves the claim out. */
    provider?: string | null;
  } = {},
) {
  const provider = overrides.provider === undefined ? "password" : overrides.provider;
  const claims = provider === null ? {} : { firebase: { sign_in_provider: provider } };
  return new SignJWT(claims)
    .setProtectedHeader({ alg: "RS256", kid: "k1" })
    .setSubject(overrides.sub ?? "uid-123")
    .setAudience(overrides.aud ?? PROJECT)
    .setIssuer(overrides.iss ?? `https://securetoken.google.com/${PROJECT}`)
    .setIssuedAt()
    .setExpirationTime(overrides.exp ?? "1h")
    .sign(overrides.key ?? privateKey);
}

describe("verifyFirebaseToken", () => {
  it("accepts a valid token and returns the uid", async () => {
    await expect(verifyFirebaseToken(await sign(), PROJECT, keySet)).resolves.toEqual({
      uid: "uid-123",
    });
  });

  it("rejects an expired token", async () => {
    const past = Math.floor(Date.now() / 1000) - 3600;
    await expect(verifyFirebaseToken(await sign({ exp: past }), PROJECT, keySet)).rejects.toThrow();
  });

  it("rejects a token for another Firebase project", async () => {
    await expect(
      verifyFirebaseToken(await sign({ aud: "other-project" }), PROJECT, keySet),
    ).rejects.toThrow();
  });

  it("rejects the wrong issuer", async () => {
    await expect(
      verifyFirebaseToken(await sign({ iss: "https://evil.example" }), PROJECT, keySet),
    ).rejects.toThrow();
  });

  it("rejects a token signed by a different key", async () => {
    await expect(
      verifyFirebaseToken(await sign({ key: otherPrivateKey }), PROJECT, keySet),
    ).rejects.toThrow();
  });

  it("rejects garbage", async () => {
    await expect(verifyFirebaseToken("not-a-jwt", PROJECT, keySet)).rejects.toThrow();
  });

  describe("which accounts may use the assistant", () => {
    it.each(["password", "google.com", "apple.com", "custom"])("accepts a %s account", async (provider) => {
      await expect(verifyFirebaseToken(await sign({ provider }), PROJECT, keySet)).resolves.toEqual({
        uid: "uid-123",
      });
    });

    it("rejects an anonymous account, even with a valid signature", async () => {
      await expect(
        verifyFirebaseToken(await sign({ provider: "anonymous" }), PROJECT, keySet),
      ).rejects.toThrow("not from a signed-in account");
    });

    it("rejects a token that names no sign-in provider, so an unexpected kind fails closed", async () => {
      await expect(verifyFirebaseToken(await sign({ provider: null }), PROJECT, keySet)).rejects.toThrow();
    });

    it("rejects an empty provider", async () => {
      await expect(verifyFirebaseToken(await sign({ provider: "" }), PROJECT, keySet)).rejects.toThrow();
    });
  });
});
