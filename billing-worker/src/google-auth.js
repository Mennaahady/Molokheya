import {SignJWT, importPKCS8} from 'jose';

const TOKEN_URL = 'https://oauth2.googleapis.com/token';
export const SCOPES = [
  'https://www.googleapis.com/auth/datastore',
  'https://www.googleapis.com/auth/androidpublisher',
].join(' ');

/** A missing or malformed secret. The route answers 503; the Worker never crashes. */
export class ConfigError extends Error {
  constructor(message) { super(message); this.name = 'ConfigError'; }
}

/**
 * Parses the service-account JSON pasted into `wrangler secret put`. Windows
 * pastes can leave stray whitespace and escaped newlines, so both are
 * tolerated. The error names the secret and never its contents.
 */
export function parseServiceAccount(raw, secretName = 'GOOGLE_SERVICE_ACCOUNT') {
  const text = raw?.trim();
  if (!text) throw new ConfigError(`${secretName} is not set on this Worker`);
  let parsed;
  try { parsed = JSON.parse(text); } catch { throw new ConfigError(`${secretName} is not valid JSON`); }
  if (typeof parsed.client_email !== 'string' || typeof parsed.private_key !== 'string') {
    throw new ConfigError(`${secretName} has no client_email or private_key`);
  }
  return {clientEmail: parsed.client_email, privateKey: parsed.private_key.replace(/\n/g, '\n')};
}

const cache = new Map();

/**
 * OAuth access token for a service account (JWT-bearer grant), cached in the
 * isolate until a minute before it expires so a burst signs once.
 */
export async function serviceAccountToken({account, scope = SCOPES, now = new Date(), fetchImpl = fetch}) {
  const key = `${account.clientEmail}|${scope}`;
  const hit = cache.get(key);
  if (hit && hit.expiresAt - 60000 > now.getTime()) return hit.token;
  let assertion;
  try {
    const signingKey = await importPKCS8(account.privateKey, 'RS256');
    const issued = Math.floor(now.getTime() / 1000);
    assertion = await new SignJWT({scope})
      .setProtectedHeader({alg: 'RS256', typ: 'JWT'})
      .setIssuer(account.clientEmail).setSubject(account.clientEmail)
      .setAudience(TOKEN_URL).setIssuedAt(issued).setExpirationTime(issued + 3600)
      .sign(signingKey);
  } catch {
    throw new ConfigError('service account private_key is not a valid PKCS8 key');
  }
  const response = await fetchImpl(TOKEN_URL, {
    method: 'POST',
    headers: {'content-type': 'application/x-www-form-urlencoded'},
    body: new URLSearchParams({grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer', assertion}).toString(),
  });
  if (!response.ok) throw new ConfigError(`google oauth answered ${response.status}`);
  const body = await response.json();
  if (!body.access_token) throw new ConfigError('google oauth returned no token');
  cache.set(key, {token: body.access_token, expiresAt: now.getTime() + (body.expires_in ?? 3600) * 1000});
  return body.access_token;
}

export function clearTokenCache() { cache.clear(); }
