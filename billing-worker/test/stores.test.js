import {test} from 'node:test';
import assert from 'node:assert/strict';
import {generateKeyPair, exportPKCS8} from 'jose';
import {StoreVerifier, appleNotificationTarget} from '../src/stores.js';
import {clearTokenCache} from '../src/google-auth.js';
import {BUNDLE_ID} from '../../billing-service/src/core.js';

const NOW = new Date('2026-11-02T00:00:00Z');
const b64 = value => Buffer.from(JSON.stringify(value)).toString('base64url');
const jws = payload => `${b64({alg: 'ES256'})}.${b64(payload)}.sig`;
const reply = (status, body) => new Response(typeof body === 'string' ? body : JSON.stringify(body), {status});

const rsa = await generateKeyPair('RS256', {extractable: true});
const ec = await generateKeyPair('ES256', {extractable: true});
const serviceAccount = JSON.stringify({client_email: 'sa@p.iam.gserviceaccount.com', private_key: await exportPKCS8(rsa.privateKey)});
const appleEnv = async () => ({APPLE_IAP_PRIVATE_KEY: await exportPKCS8(ec.privateKey), APPLE_IAP_KEY_ID: 'KID', APPLE_IAP_ISSUER_ID: 'ISS'});

test('store HTTP transports do not receive the verifier instance as this', async () => {
  clearTokenCache();
  const fetchImpl = async function (url) {
    if (this !== undefined) throw new TypeError('Illegal invocation: function called with incorrect `this` reference.');
    return String(url)==='https://oauth2.googleapis.com/token'
      ? reply(200,{access_token:'fixture-token',expires_in:3600})
      : reply(200,{ok:true});
  };
  const v = new StoreVerifier({env:{GOOGLE_SERVICE_ACCOUNT:serviceAccount},fetchImpl,now:()=>NOW});
  assert.deepEqual(await v.appleGet('Sandbox','/inApps/v1/transactions/123','fixture-jwt'),{ok:true});
  assert.deepEqual(await v.googleRequest('purchases/subscriptionsv2/tokens/fixture'),{ok:true});
});

function verifier(env, routes) {
  clearTokenCache();
  const calls = [];
  const fetchImpl = async (url, init = {}) => {
    const call = {url: String(url), method: init.method ?? 'GET', auth: init.headers?.authorization};
    calls.push(call);
    if (call.url === 'https://oauth2.googleapis.com/token') return reply(200, {access_token: 'sa-token', expires_in: 3600});
    return routes(call);
  };
  return {calls, verifier: new StoreVerifier({env, fetchImpl, now: () => NOW})};
}

// ---- Google Play

const playBody = {subscriptionState: 'SUBSCRIPTION_STATE_ACTIVE', acknowledgementState: 'ACKNOWLEDGEMENT_STATE_PENDING',
  externalAccountIdentifiers: {obfuscatedExternalAccountId: 'opaque-account'},
  lineItems: [{productId: 'molokheya_plus_monthly', expiryTime: '2026-12-01T00:00:00Z', autoRenewingPlan: {autoRenewEnabled: true}}]};
const play = body => verifier({GOOGLE_SERVICE_ACCOUNT: serviceAccount}, call => call.method === 'POST' ? reply(200, '') : reply(200, body));

test('Play: the API answer supplies account binding, expiry, renewal and environment', async () => {
  const {verifier: v, calls} = play(playBody);
  const proof = await v.verify({platform: 'google_play', proof: 'tok/1'}, {});
  assert.equal(proof.accountToken, 'opaque-account');
  assert.equal(proof.expiresAt, '2026-12-01T00:00:00Z');
  assert.deepEqual([proof.active, proof.revoked, proof.willRenew, proof.environment], [true, false, true, 'Production']);
  assert.equal(calls[1].url, `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${BUNDLE_ID}/purchases/subscriptionsv2/tokens/tok%2F1`);
  assert.equal(calls[1].auth, 'Bearer sa-token');
});

test('Play: a test purchase is reported as Sandbox; paused, held and pending are not active', async () => {
  assert.equal((await play({...playBody, testPurchase: {}}).verifier.verify({platform: 'google_play', proof: 't'}, {})).environment, 'Sandbox');
  for (const subscriptionState of ['SUBSCRIPTION_STATE_PAUSED', 'SUBSCRIPTION_STATE_ON_HOLD', 'SUBSCRIPTION_STATE_PENDING']) {
    assert.equal((await play({...playBody, subscriptionState}).verifier.verify({platform: 'google_play', proof: 't'}, {})).active, false);
  }
  const expired = await play({...playBody, subscriptionState: 'SUBSCRIPTION_STATE_EXPIRED'}).verifier.verify({platform: 'google_play', proof: 't'}, {});
  assert.equal(expired.revoked, true);
});

test('Play: acknowledgement is sent only when still pending, and an empty reply is fine', async () => {
  const {verifier: v, calls} = play(playBody);
  const proof = await v.verify({platform: 'google_play', proof: 'tok'}, {});
  await v.acknowledge(proof);
  assert.equal(calls.at(-1).method, 'POST');
  assert.match(calls.at(-1).url, /purchases\/subscriptions\/molokheya_plus_monthly\/tokens\/tok:acknowledge$/);
  const done = play({...playBody, acknowledgementState: 'ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED'});
  const before = done.calls.length;
  await done.verifier.acknowledge(await done.verifier.verify({platform: 'google_play', proof: 'tok'}, {}));
  assert.equal(done.calls.length, before + 2);
});

test('Play: unknown products, missing expiry, a missing secret and store errors all fail closed', async () => {
  for (const lineItems of [[{productId: 'unknown', expiryTime: '2026-12-01'}], [{productId: 'molokheya_plus_monthly'}]]) {
    await assert.rejects(play({...playBody, lineItems}).verifier.verify({platform: 'google_play', proof: 't'}, {}), e => e.code === 'invalid_store_expiry');
  }
  await assert.rejects(verifier({}, () => reply(200, playBody)).verifier.verify({platform: 'google_play', proof: 't'}, {}),
    e => e.code === 'store_verification_unavailable' && e.status === 503);
  await assert.rejects(verifier({GOOGLE_SERVICE_ACCOUNT: serviceAccount}, () => reply(404, {})).verifier.verify({platform: 'google_play', proof: 't'}, {}),
    e => e.code === 'purchase_not_found');
  await assert.rejects(verifier({GOOGLE_SERVICE_ACCOUNT: serviceAccount}, () => reply(500, {})).verifier.verify({platform: 'google_play', proof: 't'}, {}),
    e => e.code === 'store_verification_unavailable');
});

// ---- Apple

const T0 = Date.parse('2026-11-01T00:00:00Z');
const tx = (extra = {}) => ({bundleId: BUNDLE_ID, productId: 'molokheya_plus_yearly', originalTransactionId: '1000', transactionId: '2000',
  appAccountToken: 'opaque-account', type: 'Auto-Renewable Subscription', environment: 'Production',
  purchaseDate: T0, expiresDate: Date.parse('2027-11-01T00:00:00Z'), ...extra});
function apple({production, sandbox} = {}) {
  return async env => verifier({...await appleEnv(), ...env}, call => {
    const body = call.url.includes('sandbox') ? sandbox : production;
    return body ? reply(200, call.url.includes('/transactions/') ? {signedTransactionInfo: jws(body.tx)} : {data: [{lastTransactions: [{
      status: body.status ?? 1, signedTransactionInfo: jws(body.tx), signedRenewalInfo: jws(body.renewal ?? {autoRenewStatus: 1})}]}]}) : reply(404, {errorCode: 4040010});
  });
}
const context = {allowSandbox: false};

test('Apple: an active production subscription carries its account binding, expiry and renewal', async () => {
  const {verifier: v, calls} = await apple({production: {tx: tx()}})({});
  const proof = await v.verify({platform: 'app_store', proof: 'receipt', transactionId: '2000'}, context);
  assert.deepEqual([proof.originalId, proof.accountToken, proof.active, proof.revoked, proof.willRenew, proof.environment],
    ['1000', 'opaque-account', true, false, true, 'Production']);
  assert.equal(proof.expiresAt, '2027-11-01T00:00:00.000Z');
  assert.equal(calls.filter(c => c.url.includes('api.storekit.itunes')).length, 2);
  assert.equal(calls.some(c => c.url.includes('sandbox')), false);
  assert.match(calls[0].auth, /^Bearer [\w-]+\.[\w-]+\.[\w-]+$/);
});

test('Apple: a StoreKit 2 signed transaction is used only to pick the transaction id', async () => {
  const {verifier: v, calls} = await apple({production: {tx: tx()}})({});
  await v.verify({platform: 'app_store', proof: jws({transactionId: '2000'})}, context);
  assert.match(calls[0].url, /\/inApps\/v1\/transactions\/2000$/);
});

test('Apple: sandbox is asked only when the account may use it', async () => {
  const sandboxOnly = apple({sandbox: {tx: tx({environment: 'Sandbox'})}});
  const closed = await sandboxOnly({});
  await assert.rejects(closed.verifier.verify({platform: 'app_store', proof: 'r', transactionId: '2000'}, context), e => e.code === 'invalid_purchase');
  assert.equal(closed.calls.some(c => c.url.includes('sandbox')), false);
  const open = await sandboxOnly({});
  const proof = await open.verifier.verify({platform: 'app_store', proof: 'r', transactionId: '2000'}, {allowSandbox: true});
  assert.equal(proof.environment, 'Sandbox');
});

test('Apple: grace period is active and uses the later expiry; revoked and expired are not', async () => {
  const grace = await apple({production: {status: 4, tx: tx({expiresDate: T0}), renewal: {gracePeriodExpiresDate: Date.parse('2026-11-10T00:00:00Z')}}})({});
  const proof = await grace.verifier.verify({platform: 'app_store', proof: 'r', transactionId: '2000'}, context);
  assert.deepEqual([proof.active, proof.expiresAt], [true, '2026-11-10T00:00:00.000Z']);
  const revoked = await (await apple({production: {status: 5, tx: tx()}})({})).verifier.verify({platform: 'app_store', proof: 'r', transactionId: '2000'}, context);
  assert.deepEqual([revoked.active, revoked.revoked], [false, true]);
  const expired = await (await apple({production: {status: 2, tx: tx()}})({})).verifier.verify({platform: 'app_store', proof: 'r', transactionId: '2000'}, context);
  assert.equal(expired.active, false);
});

test('Apple: bad ids, other product types, missing keys and Apple errors fail closed', async () => {
  const ok = await apple({production: {tx: tx()}})({});
  for (const transactionId of [undefined, 'abc', '1'.repeat(129)]) {
    await assert.rejects(ok.verifier.verify({platform: 'app_store', proof: 'r', transactionId}, context), e => e.code === 'invalid_purchase');
  }
  const consumable = await apple({production: {tx: tx({type: 'Consumable'})}})({});
  await assert.rejects(consumable.verifier.verify({platform: 'app_store', proof: 'r', transactionId: '2000'}, context), e => e.code === 'invalid_purchase');
  await assert.rejects(verifier({}, () => reply(200, {})).verifier.verify({platform: 'app_store', proof: 'r', transactionId: '2000'}, context),
    e => e.code === 'store_verification_unavailable' && e.status === 503);
  const broken = verifier(await appleEnv(), () => reply(500, {}));
  await assert.rejects(broken.verifier.verify({platform: 'app_store', proof: 'r', transactionId: '2000'}, context), e => e.code === 'store_verification_unavailable');
});

test('Apple notifications: only a payload for this app yields a lookup target, and nothing is trusted from it', () => {
  const payload = (bundleId, id = '1000') => jws({data: {bundleId, signedTransactionInfo: jws({originalTransactionId: id})}});
  assert.equal(appleNotificationTarget(payload(BUNDLE_ID)), '1000');
  assert.equal(appleNotificationTarget(payload('com.other.app')), null);
  assert.equal(appleNotificationTarget(payload(BUNDLE_ID, 'not-a-number')), null);
  assert.equal(appleNotificationTarget('garbage'), null);
  assert.equal(appleNotificationTarget(jws({data: {bundleId: BUNDLE_ID}})), null);
});
