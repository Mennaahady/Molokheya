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
 *
 * Anonymous accounts are refused. The app only ever signs people in with
 * Google, Apple or email, but Firebase's public web key lets any script create
 * as many anonymous accounts as it likes, each with its own daily allowance,
 * which would let one script use up the global cap for everybody. A token with
 * no sign-in provider at all is refused as well, so an unexpected kind of
 * token fails closed.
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
  const claim = payload.firebase as { sign_in_provider?: unknown } | undefined;
  const provider = claim?.sign_in_provider;
  if (typeof provider !== "string" || provider === "" || provider === "anonymous") {
    throw new Error("token is not from a signed-in account");
  }
  return { uid: payload.sub };
}
