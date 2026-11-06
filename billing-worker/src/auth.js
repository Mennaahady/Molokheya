import {createRemoteJWKSet, jwtVerify} from 'jose';

const GOOGLE_JWKS = createRemoteJWKSet(new URL(
  'https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com'));

/**
 * Verifies a Firebase ID token and returns the claims billing needs. Throws on
 * any problem; the caller answers 401 and never looks at the reason.
 *
 * Anonymous accounts are refused. Trials and promo claims are one per uid, and
 * Firebase's public key lets a script mint unlimited anonymous uids, so letting
 * them in would make the one-time trial unlimited. The app only offers Google,
 * Apple and email sign-in.
 *
 * This checks the signature and expiry, not revocation. A token stays usable
 * for up to an hour after sign-out or account deletion; the account-token
 * binding and the erase barrier in core.js are what contain that.
 */
export async function verifyFirebaseToken(token, projectId, keySet = GOOGLE_JWKS) {
  const {payload} = await jwtVerify(token, keySet, {
    issuer: `https://securetoken.google.com/${projectId}`,
    audience: projectId,
    algorithms: ['RS256'],
  });
  if (typeof payload.sub !== 'string' || payload.sub.length === 0) throw new Error('no subject');
  const provider = payload.firebase?.sign_in_provider;
  if (typeof provider !== 'string' || provider === '' || provider === 'anonymous') throw new Error('not a signed-in account');
  return {
    uid: payload.sub,
    email: typeof payload.email === 'string' ? payload.email : undefined,
    email_verified: payload.email_verified === true,
    billingSandbox: payload.billingSandbox === true,
  };
}
