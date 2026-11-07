import {BillingService, BillingError, hash} from '../../billing-service/src/core.js';
import {appleNotificationTarget} from './stores.js';
import {ConfigError} from './google-auth.js';
import {FirestoreError} from './firestore.js';

const MAX_BODY = 24000;
const NEVER = 253402300799999;
const HOUR = 3600000;

// A closed vocabulary keeps dependency diagnosis useful without logging raw
// exception messages, provider bodies, user ids, keys or purchase proofs.
function failureDetail(error) {
  if (error instanceof ConfigError) {
    const reasons = new Map([
      ['GOOGLE_SERVICE_ACCOUNT is not set on this Worker', 'missing'],
      ['GOOGLE_SERVICE_ACCOUNT is not valid JSON', 'invalid_json'],
      ['GOOGLE_SERVICE_ACCOUNT has no client_email or private_key', 'missing_fields'],
      ['service account private_key is not a valid PKCS8 key', 'invalid_key'],
      ['google oauth returned no token', 'missing_access_token'],
    ]);
    const status = /^google oauth answered (\d{3})$/.exec(error.message);
    if (status) return {dependency:'google_oauth',reason:'request_rejected',upstreamStatus:Number(status[1])};
    return {dependency:'google_credentials',reason:reasons.get(error.message) ?? 'invalid_configuration'};
  }
  if (error instanceof FirestoreError) {
    const codes = new Set(['PERMISSION_DENIED','UNAUTHENTICATED','INVALID_ARGUMENT','NOT_FOUND','ALREADY_EXISTS','ABORTED','UNAVAILABLE','RESOURCE_EXHAUSTED','FAILED_PRECONDITION','INTERNAL','DEADLINE_EXCEEDED']);
    return {dependency:'firestore',reason:'request_rejected',
      ...(Number.isInteger(error.status) && error.status>=400 && error.status<=599 ? {upstreamStatus:error.status} : {}),
      ...(codes.has(error.code) ? {upstreamCode:error.code} : {})};
  }
  if (error instanceof BillingError) return {};
  if (error instanceof TypeError && /^Illegal invocation\b/.test(error.message)) {
    return {dependency:'internal',reason:'illegal_invocation',errorType:'TypeError'};
  }
  const types = new Set(['Error','TypeError','RangeError','ReferenceError','SyntaxError']);
  return {dependency:'internal',reason:'unexpected_error',errorType:types.has(error?.name) ? error.name : 'Error'};
}

/**
 * Request handling for the billing Worker. Everything the outside world can
 * change is injected (`store`, `verifier`, `verifyToken`, `now`) so the same
 * code runs in tests with memory fakes and in production with Firestore REST
 * and the real stores.
 *
 * The wire contract is the one billing-service exposes and BillingClient in
 * the app speaks: one POST endpoint, `{action, ...}`, a Firebase ID token in
 * `Authorization`. The uid always comes from the token, never the body.
 */
export function createApp({env, store, verifier, verifyToken, now = () => new Date()}) {
  const service = new BillingService(store, verifier, {clock: now});
  const origins = new Set((env.ALLOWED_ORIGINS ?? '').split(',').map(o => o.trim()).filter(Boolean));
  const sandboxForAll = env.ALLOW_SANDBOX === 'true';

  // A 204 must carry no body at all, not even an empty string.
  const reply = (status, body, headers = {}) => new Response(status === 204 ? null : JSON.stringify(body),
    {status, headers: {'content-type': 'application/json', 'cache-control': 'no-store', ...headers}});

  async function readJson(request) {
    if (!(request.headers.get('content-type') ?? '').toLowerCase().startsWith('application/json')) throw new BillingError('invalid_request');
    const text = await request.text();
    if (text.length > MAX_BODY) throw new BillingError('invalid_request');
    try {
      const body = JSON.parse(text);
      if (body === null || typeof body !== 'object' || Array.isArray(body)) throw new Error();
      return body;
    } catch { throw new BillingError('invalid_request'); }
  }

  /** Re-checks one stored purchase with its store. True when it did, false when there was nothing to do. */
  async function refreshPurchase(key) {
    const record = await store.get(`billing_purchases/${key}`);
    if (!record || record.superseded_by || !record.platform) return false;
    const account = await store.get(`billing_accounts/${record.uid}`);
    if (!account) return false;
    const request = {platform: record.platform, proof: record.proof, productId: record.product_id, transactionId: record.transaction_id};
    const context = {...account, allowSandbox: account.allowSandbox === true || sandboxForAll};
    const proof = {...await verifier.verify(request, context), observedAt: now().toISOString()};
    await service.applyProof(record.uid, proof, request, account);
    return true;
  }

  /**
   * Removes the private billing records of an account that is being deleted.
   * Idempotent, so the app can simply call it again if it was interrupted.
   * The barrier goes first: it is what stops a request authenticated just
   * before the deletion from recreating what is removed below.
   */
  async function erase(uid) {
    await store.write({sets: [[`billing_erased/${hash(uid)}`, {expires_at: new Date(now().getTime() + 24 * HOUR)}]]});
    const [purchases, migrations, claims] = await Promise.all([
      store.where('billing_purchases', 'uid', 'EQUAL', uid),
      store.where('billing_migrations', 'uid', 'EQUAL', uid),
      store.list(`billing_grants/${uid}/claims`),
    ]);
    await store.write({deletes: [...purchases, ...migrations, ...claims].map(row => row.path).concat(
      `billing_accounts/${uid}`, `billing_grants/${uid}`, `users/${uid}/verifiedSubscription/current`)});
    return {erased: true};
  }

  async function dispatch(uid, claims, body) {
    const {action} = body;
    if (action === 'context') return {accountToken: (await service.context(uid, claims)).accountToken};
    if (action === 'verify') return service.verify(uid, body, claims);
    if (['trial', 'promo', 'waitlist'].includes(action)) {
      return service.grant(uid, action, {code: body.code, email: claims.email, emailVerified: claims.email_verified === true}, claims);
    }
    if (action === 'erase') return erase(uid);
    throw new BillingError('invalid_action');
  }

  async function handleMain(request, cors) {
    if (request.method === 'OPTIONS') {
      return reply(204, null, {...cors, 'access-control-allow-methods': 'POST', 'access-control-allow-headers': 'Authorization,Content-Type'});
    }
    if (request.method !== 'POST') return reply(405, {error: 'method_not_allowed'}, cors);
    try {
      const body = await readJson(request);
      const bearer = (request.headers.get('authorization') ?? '').match(/^Bearer (\S+)$/)?.[1];
      if (!bearer) throw new BillingError('unauthorized', 401);
      let claims;
      try { claims = await verifyToken(bearer); } catch { throw new BillingError('unauthorized', 401); }
      const withSandbox = {...claims, billingSandbox: claims.billingSandbox === true || sandboxForAll};
      return reply(200, await dispatch(claims.uid, withSandbox, body), cors);
    } catch (error) {
      // Never log purchase tokens, JWTs, keys or provider bodies.
      const known = error instanceof BillingError;
      console.warn('Billing request rejected', {code: known ? error.code : 'billing_unavailable', status: known ? error.status : 503, ...failureDetail(error)});
      return reply(known ? error.status : 503, {error: known ? error.code : 'billing_unavailable'}, cors);
    }
  }

  /** Apple's server notifications are never trusted for what they claim; they only trigger a fresh lookup. */
  async function handleAppleNotification(request) {
    if (request.method !== 'POST') return reply(405, {error: 'method_not_allowed'});
    try {
      const body = await readJson(request);
      const target = typeof body.signedPayload === 'string' ? appleNotificationTarget(body.signedPayload) : null;
      if (target) await refreshPurchase(hash(`app_store:${target}`));
      return reply(200, {ok: true});
    } catch (error) {
      if (error instanceof BillingError && error.status < 500) return reply(400, {error: error.code});
      return reply(503, {error: 'verification_unavailable'});
    }
  }

  return {
    refreshPurchase,
    erase,
    async handle(request) {
      const url = new URL(request.url);
      if (url.pathname === '/apple-notification') return handleAppleNotification(request);
      // Native requests carry no Origin. A browser must come from an allowed one.
      const origin = request.headers.get('origin');
      if (origin && !origins.has(origin)) return reply(403, {error: 'origin_not_allowed'});
      return handleMain(request, origin ? {'access-control-allow-origin': origin, vary: 'Origin'} : {});
    },
    /** Hourly: re-check the few purchases that are due. The free plan allows 50 subrequests a run, so three. */
    async sweep(limit = 3) {
      const due = await store.where('billing_purchases', 'refresh_after', 'LESS_THAN_OR_EQUAL', now().getTime(), limit);
      for (const row of due) {
        let next;
        try { next = (await refreshPurchase(row.path.split('/')[1])) ? null : NEVER; }
        catch { next = now().getTime() + HOUR; }
        if (next != null) await store.write({patches: [[row.path, {refresh_after: next}]]}).catch(() => {});
      }
      return due.length;
    },
  };
}
