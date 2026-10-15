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
  overrides: { aud?: string; iss?: string; exp?: string | number; sub?: string; key?: CryptoKey } = {},
) {
  return new SignJWT({})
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
});
