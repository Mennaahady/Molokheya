import { createRemoteJWKSet, jwtVerify, type JWTVerifyGetKey } from "jose";

const GOOGLE_JWKS = createRemoteJWKSet(
  new URL(
    "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com",
  ),
);

/**
 * Verifies a Firebase Auth ID token (RS256, Google's securetoken keys) and
 * returns the user's uid. Throws on any problem: callers treat every throw
 * as "unauthorized" and never look at the reason.
 */
export async function verifyFirebaseToken(
  token: string,
  projectId: string,
  keySet: JWTVerifyGetKey = GOOGLE_JWKS,
): Promise<{ uid: string }> {
  const { payload } = await jwtVerify(token, keySet, {
    issuer: `https://securetoken.google.com/${projectId}`,
    audience: projectId,
    algorithms: ["RS256"],
  });
  if (typeof payload.sub !== "string" || payload.sub.length === 0) {
    throw new Error("token has no subject");
  }
  return { uid: payload.sub };
}
