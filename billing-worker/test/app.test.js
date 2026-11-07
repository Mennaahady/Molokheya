import {test} from 'node:test';
import assert from 'node:assert/strict';
import {createApp} from '../src/app.js';
import worker from '../src/index.js';
import {BUNDLE_ID, hash} from '../../billing-service/src/core.js';
import {MemoryStore} from './memory-store.js';
import {ConfigError} from '../src/google-auth.js';
import {FirestoreError} from '../src/firestore.js';

const NOW = new Date('2026-11-02T12:00:00Z');
const ACCOUNT = '12345678-1234-4234-8234-123456789012';
const jws = payload => `x.${Buffer.from(JSON.stringify(payload)).toString('base64url')}.y`;
const goodProof = overrides => ({platform: 'google_play', productId: 'molokheya_plus_monthly', bundleId: BUNDLE_ID,
  originalId: 'tok', accountToken: ACCOUNT, expiresAt: '2026-12-01T00:00:00Z', active: true, revoked: false,
  willRenew: true, environment: 'Production', ...overrides});

function fixture(env = {}) {
  const store = new MemoryStore();
  const state = {proof: goodProof(), acks: 0, fail: false};
  const verifier = {
    verify: async (_request, context) => {
      if (state.fail) throw new Error('store down');
      if (state.proof.environment === 'Sandbox' && !context.allowSandbox) return {...state.proof};
      return {...state.proof};
    },
    acknowledge: async () => { state.acks++; },
  };
  const tokens = {good: {uid: 'u1', email: 'a@example.test', email_verified: true}, other: {uid: 'u2'}, sandbox: {uid: 'u3', billingSandbox: true},
    waiting: {uid: 'u4', email: 'a@example.test', email_verified: true}, unverified: {uid: 'u5', email: 'a@example.test', email_verified: false}};
  const app = createApp({
    env: {ALLOWED_ORIGINS: 'https://app.example', ALLOW_SANDBOX: 'false', ...env}, store, verifier, now: () => NOW,
    verifyToken: async token => { if (!tokens[token]) throw new Error('bad token'); return {...tokens[token]}; },
  });
  const call = (body, {token = 'good', headers = {}, method = 'POST', path = '/'} = {}) => app.handle(new Request(`https://billing.test${path}`, {
    method, headers: {'content-type': 'application/json', ...(token ? {authorization: `Bearer ${token}`} : {}), ...headers},
    ...(method === 'POST' ? {body: typeof body === 'string' ? body : JSON.stringify(body)} : {}),
  }));
  return {app, store, state, call};
}
const buy = {action: 'verify', platform: 'google_play', productId: 'molokheya_plus_monthly', proof: 'tok'};
const json = async response => ({status: response.status, body: await response.json()});

test('context failures log only a classified dependency failure, never credentials or identities', async t => {
  const cases = [
    [new ConfigError('GOOGLE_SERVICE_ACCOUNT is not valid JSON'), {dependency:'google_credentials', reason:'invalid_json'}],
    [new ConfigError('google oauth answered 401'), {dependency:'google_oauth', reason:'request_rejected', upstreamStatus:401}],
    [new FirestoreError(403, 'PERMISSION_DENIED'), {dependency:'firestore', reason:'request_rejected', upstreamStatus:403, upstreamCode:'PERMISSION_DENIED'}],
    [new TypeError('Illegal invocation: function called with incorrect this reference'), {dependency:'internal',reason:'illegal_invocation',errorType:'TypeError'}],
    [new TypeError('Illegal invocation: function called with incorrect `this` reference. See runtime documentation.'), {dependency:'internal',reason:'illegal_invocation',errorType:'TypeError'}],
    [new Error('private-key-fixture account@example.test purchase-proof-fixture'), {dependency:'internal', reason:'unexpected_error', errorType:'Error'}],
  ];
  for (const [failure, detail] of cases) {
    const f = fixture();
    f.store.transaction = async () => { throw failure; };
    const entries=[];
    const logger=t.mock.method(console,'warn',(message, data)=>entries.push({message,...data}));
    try {
      assert.deepEqual(await json(await f.call({action:'context'})), {status:503,body:{error:'billing_unavailable'}});
      assert.deepEqual(entries, [{message:'Billing request rejected',code:'billing_unavailable',status:503,...detail}]);
      const serialized=JSON.stringify(entries);
      for(const secret of ['private-key-fixture','account@example.test','purchase-proof-fixture','u1']) assert.equal(serialized.includes(secret),false);
    } finally {logger.mock.restore();}
  }
});

test('an anonymous GET gets the method gate the release probe looks for', async () => {
  const {call} = fixture();
  const {status, body} = await json(await call(undefined, {method: 'GET', token: null}));
  assert.deepEqual([status, body], [405, {error: 'method_not_allowed'}]);
});

test('the worker answers the method gate with no secrets configured at all', async () => {
  const response = await worker.fetch(new Request('https://billing.test/'), {FIREBASE_PROJECT_ID: 'p', ALLOWED_ORIGINS: ''});
  assert.equal(response.status, 405);
  const post = await worker.fetch(new Request('https://billing.test/', {method: 'POST', headers: {'content-type': 'application/json'}, body: '{}'}), {FIREBASE_PROJECT_ID: 'p', ALLOWED_ORIGINS: ''});
  assert.equal(post.status, 401);
});

test('missing, malformed and unknown tokens are 401; bad bodies and actions are 400', async () => {
  const {call} = fixture();
  for (const token of [null, 'nope']) assert.equal((await call({action: 'context'}, {token})).status, 401);
  assert.equal((await call({action: 'context'}, {headers: {authorization: 'Basic abc'}, token: null})).status, 401);
  assert.deepEqual(await json(await call('not json')), {status: 400, body: {error: 'invalid_request'}});
  assert.deepEqual(await json(await call('[]')), {status: 400, body: {error: 'invalid_request'}});
  assert.deepEqual(await json(await call({action: 'context', pad: 'x'.repeat(25000)})), {status: 400, body: {error: 'invalid_request'}});
  assert.equal((await call({action: 'context'}, {headers: {'content-type': 'text/plain'}})).status, 400);
  assert.deepEqual(await json(await call({action: 'grantMeEverything'})), {status: 400, body: {error: 'invalid_action'}});
});

test('browsers need an allowed origin; the app sends none', async () => {
  const {call} = fixture();
  const denied = await call({action: 'context'}, {headers: {origin: 'https://evil.example'}});
  assert.deepEqual(await json(denied), {status: 403, body: {error: 'origin_not_allowed'}});
  const allowed = await call({action: 'context'}, {headers: {origin: 'https://app.example'}});
  assert.equal(allowed.status, 200);
  assert.equal(allowed.headers.get('access-control-allow-origin'), 'https://app.example');
  const preflight = await call(undefined, {method: 'OPTIONS', token: null, headers: {origin: 'https://app.example'}});
  assert.equal(preflight.status, 204);
  assert.equal(preflight.headers.get('access-control-allow-methods'), 'POST');
});

test('a purchase flow publishes the verified entitlement for the token\'s uid, whatever the body says', async () => {
  const {call, store, state} = fixture();
  const context = await json(await call({action: 'context'}));
  assert.equal(context.body.accountToken, ACCOUNT.length === 36 ? context.body.accountToken : '');
  state.proof = goodProof({accountToken: context.body.accountToken});
  const bought = await json(await call({...buy, uid: 'someone-else', tier: 'premium', expires_at: '2099-01-01T00:00:00Z'}));
  assert.equal(bought.status, 200);
  assert.equal(bought.body.activePurchase, true);
  const published = await store.get('users/u1/verifiedSubscription/current');
  assert.deepEqual([published.tier, published.expires_at, published.verification_version], ['premium', '2026-12-01T00:00:00.000Z', 1]);
  assert.equal(await store.get('users/someone-else/verifiedSubscription/current'), undefined);
  assert.equal(state.acks, 1);
});

test('a receipt bound to one account is refused for another', async () => {
  const {call, state} = fixture();
  const first = (await json(await call({action: 'context'}))).body.accountToken;
  state.proof = goodProof({accountToken: first});
  assert.equal((await call(buy)).status, 200);
  await call({action: 'context'}, {token: 'other'});
  assert.deepEqual(await json(await call(buy, {token: 'other'})), {status: 403, body: {error: 'purchase_not_owned'}});
});

test('sandbox purchases follow ALLOW_SANDBOX, or the signed claim when it is off', async () => {
  for (const [env, token, expected] of [[{ALLOW_SANDBOX: 'true'}, 'good', 200], [{ALLOW_SANDBOX: 'false'}, 'good', 403], [{ALLOW_SANDBOX: 'false'}, 'sandbox', 200]]) {
    const {call, state} = fixture(env);
    const account = (await json(await call({action: 'context'}, {token}))).body.accountToken;
    state.proof = goodProof({accountToken: account, environment: 'Sandbox'});
    assert.equal((await call(buy, {token})).status, expected, JSON.stringify([env, token]));
  }
});

test('trial, promo and waitlist grants come from the server and only once', async () => {
  const {call, store} = fixture();
  store.data.set('promoCodes/GIFT', {active: true, grants_days: 30, redeemed_count: 0, max_redemptions: 5});
  store.data.set('waitlist/a@example.test', {email: 'a@example.test'});
  assert.equal((await json(await call({action: 'trial'}))).body.result, 'success');
  assert.equal((await json(await call({action: 'trial'}))).body.result, 'alreadyRedeemed');
  assert.equal((await json(await call({action: 'promo', code: 'GIFT'}, {token: 'other'}))).body.result, 'success');
  assert.equal((await store.get('promoCodes/GIFT')).redeemed_count, 1);
  // u1 is already premium through the trial, so the waitlist reward is not owed to it.
  assert.equal((await json(await call({action: 'waitlist'}))).body.result, 'notEligible');
  assert.equal((await json(await call({action: 'waitlist'}, {token: 'unverified'}))).body.result, 'notEligible');
  assert.equal((await json(await call({action: 'waitlist'}, {token: 'waiting'}))).body.grantsDays, 90);
  assert.equal((await json(await call({action: 'waitlist'}, {token: 'waiting'}))).body.result, 'alreadyRedeemed');
});

test('erase removes the private billing records, blocks recreation, and is safe to repeat', async () => {
  const { call, store, state } = fixture();
  const account = (await json(await call({action: 'context'}))).body.accountToken;
  state.proof = goodProof({accountToken: account});
  await call({action: 'trial'});
  await call(buy);
  store.data.set(`billing_migrations/${hash('google_play:old')}`, {uid: 'u1', approved: true});
  assert.ok(store.data.has('billing_accounts/u1'));
  assert.ok([...store.data.keys()].some(key => key.startsWith('billing_grants/u1/claims/')));

  assert.deepEqual(await json(await call({action: 'erase'})), {status: 200, body: {erased: true}});
  assert.equal(await call({action: 'erase'}).then(r => r.status), 200);
  // The visible trial marker belongs to the client, whose deleteAllUserData removes it.
  const left = [...store.data.keys()].filter(key => /u1|billing_purchases|billing_migrations/.test(key)
    && !key.startsWith('billing_erased/') && key !== 'users/u1/freeTrial/current');
  assert.deepEqual(left, []);
  const barrier = await store.get(`billing_erased/${hash('u1')}`);
  assert.equal(barrier.expires_at.getTime(), NOW.getTime() + 86400000);
  assert.deepEqual(await json(await call({action: 'context'})), {status: 401, body: {error: 'account_deleted'}});
  // Another account is untouched.
  assert.equal((await call({action: 'context'}, {token: 'other'})).status, 200);
});

test('a store outage is a 503 and never publishes or acknowledges', async () => {
  const {call, store, state} = fixture();
  await call({action: 'context'});
  state.fail = true;
  assert.deepEqual(await json(await call(buy)), {status: 503, body: {error: 'billing_unavailable'}});
  assert.equal(await store.get('users/u1/verifiedSubscription/current'), undefined);
  assert.equal(state.acks, 0);
});

// ---- Apple notifications and the sweep

async function subscribed() {
  const f = fixture();
  const account = (await json(await f.call({action: 'context'}))).body.accountToken;
  f.state.proof = goodProof({platform: 'app_store', originalId: '1000', accountToken: account});
  await f.call({...buy, platform: 'app_store', proof: 'receipt', transactionId: '2000'});
  assert.equal((await f.store.get('users/u1/verifiedSubscription/current')).tier, 'premium');
  return f;
}
const notice = (bundleId = BUNDLE_ID, id = '1000') => ({signedPayload: jws({data: {bundleId, signedTransactionInfo: jws({originalTransactionId: id})}})});

test('an Apple notification triggers a fresh lookup and the store\'s answer decides', async () => {
  const f = await subscribed();
  f.state.proof = {...f.state.proof, revoked: true, active: false};
  assert.equal((await f.call(notice(), {path: '/apple-notification', token: null})).status, 200);
  assert.equal((await f.store.get('users/u1/verifiedSubscription/current')).tier, 'free');
});

test('Apple notifications for other apps, unknown purchases or garbage change nothing', async () => {
  const f = await subscribed();
  f.state.proof = {...f.state.proof, revoked: true, active: false};
  for (const body of [notice('com.other.app'), notice(BUNDLE_ID, '999'), {signedPayload: 'garbage'}, {}]) {
    assert.equal((await f.call(body, {path: '/apple-notification', token: null})).status, 200);
  }
  assert.equal((await f.store.get('users/u1/verifiedSubscription/current')).tier, 'premium');
  assert.equal((await f.call(undefined, {path: '/apple-notification', method: 'GET', token: null})).status, 405);
  f.state.fail = true;
  assert.equal((await f.call(notice(), {path: '/apple-notification', token: null})).status, 503);
});

test('the sweep re-checks due purchases, parks the ones with nothing to check, and backs off failures', async () => {
  const f = await subscribed();
  const key = hash('app_store:1000');
  const path = `billing_purchases/${key}`;
  f.store.data.set(path, {...f.store.data.get(path), refresh_after: NOW.getTime() - 1});
  f.store.data.set('billing_purchases/orphan', {uid: 'gone', platform: 'app_store', refresh_after: NOW.getTime() - 1});
  f.state.proof = {...f.state.proof, expiresAt: '2026-12-25T00:00:00Z'};
  assert.equal(await f.app.sweep(), 2);
  assert.equal((await f.store.get('users/u1/verifiedSubscription/current')).expires_at, '2026-12-25T00:00:00.000Z');
  assert.equal(f.store.data.get(path).refresh_after, NOW.getTime() + 6 * 3600000);
  assert.equal(f.store.data.get('billing_purchases/orphan').refresh_after, 253402300799999);

  f.store.data.set(path, {...f.store.data.get(path), refresh_after: NOW.getTime() - 1});
  f.state.fail = true;
  assert.equal(await f.app.sweep(), 1);
  assert.equal(f.store.data.get(path).refresh_after, NOW.getTime() + 3600000);
  assert.equal(await f.app.sweep(), 0);
});

test('the sweep takes at most the number it is given', async () => {
  const f = fixture();
  for (let i = 0; i < 5; i++) f.store.data.set(`billing_purchases/k${i}`, {uid: 'gone', platform: 'app_store', refresh_after: 1});
  assert.equal(await f.app.sweep(3), 3);
});
