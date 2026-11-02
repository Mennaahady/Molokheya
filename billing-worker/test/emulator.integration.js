// Runs the Firestore REST client and the whole request path against a real
// Firestore emulator. Not part of `npm test`: it needs an emulator running.
//   FIRESTORE_EMULATOR_HOST=127.0.0.1:8091 node --test test/emulator.integration.js
// Store results are synthetic; no store or live project is ever contacted.
import {test} from 'node:test';
import assert from 'node:assert/strict';
import {randomUUID} from 'node:crypto';
import {Firestore} from '../src/firestore.js';
import {createApp} from '../src/app.js';
import {BUNDLE_ID, hash} from '../../billing-service/src/core.js';

const host = process.env.FIRESTORE_EMULATOR_HOST;
if (!/^(127\.0\.0\.1|localhost):\d+$/.test(host ?? '')) throw new Error('A local Firestore emulator is required; live access refused.');
const projectId = 'demo-molokheya-worker';
const db = new Firestore({projectId, token: async () => 'owner', apiBase: `http://${host}/v1`});

const run = randomUUID().slice(0, 8);
const goodProof = overrides => ({platform: 'google_play', productId: 'molokheya_plus_monthly', bundleId: BUNDLE_ID,
  originalId: `tok-${run}`, expiresAt: '2099-01-01T00:00:00Z', active: true, revoked: false, willRenew: true,
  environment: 'Production', ...overrides});

function appFor(state) {
  return createApp({
    env: {ALLOWED_ORIGINS: '', ALLOW_SANDBOX: 'false'}, store: db,
    verifier: {verify: async () => state.proof, acknowledge: async () => {}},
    verifyToken: async token => ({uid: token, email: `${token}@example.test`, email_verified: true}),
  });
}
const post = (app, token, body) => app.handle(new Request('https://b.test/', {method: 'POST',
  headers: {'content-type': 'application/json', authorization: `Bearer ${token}`}, body: JSON.stringify(body)}));

test('documents round-trip with nested maps, big integers and timestamps', async () => {
  const path = `it_${run}/doc`;
  await db.write({sets: [[path, {a: {b: {c: [1, 'x', {d: true}]}}, big: 253402300799999, at: new Date('2026-11-02T00:00:00Z')}]]});
  const got = await db.get(path);
  assert.deepEqual(got.a, {b: {c: [1, 'x', {d: true}]}});
  assert.equal(got.big, 253402300799999);
  assert.equal(Date.parse(got.at), Date.parse('2026-11-02T00:00:00Z'));
  assert.equal(await db.get(`it_${run}/missing`), undefined);
});

test('concurrent transactions on one document never lose an increment', async () => {
  const path = `it_${run}/counter`;
  await db.write({sets: [[path, {n: 0}]]});
  await Promise.all(Array.from({length: 6}, () => db.transaction(async tx => {
    const doc = await tx.get(path);
    tx.set(path, {n: doc.n + 1});
  })));
  assert.equal((await db.get(path)).n, 6);
});

test('a limited promo redeemed by many accounts at once grants exactly the limit', async () => {
  const code = `PROMO${run}`;
  await db.write({sets: [[`promoCodes/${code}`, {active: true, grants_days: 14, redeemed_count: 0, max_redemptions: 2}]]});
  const app = appFor({proof: goodProof({})});
  const outcomes = await Promise.all(Array.from({length: 5}, (_, i) => post(app, `promo-${run}-${i}`, {action: 'promo', code})
    .then(r => r.json()).then(body => body.result ?? body.error)));
  assert.deepEqual(outcomes.sort(), ['limitReached', 'limitReached', 'limitReached', 'success', 'success']);
  assert.equal((await db.get(`promoCodes/${code}`)).redeemed_count, 2);
});

test('purchase, restore on a second account, refund by sweep, then erase, all through real Firestore', async () => {
  const state = {proof: goodProof({})};
  const app = appFor(state);
  const uid = `buyer-${run}`;
  const other = `other-${run}`;
  const account = (await (await post(app, uid, {action: 'context'})).json()).accountToken;
  state.proof = goodProof({accountToken: account});

  const bought = await (await post(app, uid, {action: 'verify', platform: 'google_play', productId: 'molokheya_plus_monthly', proof: `tok-${run}`})).json();
  assert.equal(bought.activePurchase, true);
  const visible = await db.get(`users/${uid}/verifiedSubscription/current`);
  assert.deepEqual([visible.tier, visible.verification_version, visible.will_renew], ['premium', 1, true]);

  await post(app, other, {action: 'context'});
  const stolen = await post(app, other, {action: 'verify', platform: 'google_play', productId: 'molokheya_plus_monthly', proof: `tok-${run}`});
  assert.equal(stolen.status, 403);

  const key = hash(`google_play:tok-${run}`);
  await db.write({patches: [[`billing_purchases/${key}`, {refresh_after: 1}]]});
  state.proof = goodProof({accountToken: account, revoked: true, active: false});
  assert.ok(await app.sweep(500) >= 1);
  assert.equal((await db.get(`users/${uid}/verifiedSubscription/current`)).tier, 'free');

  assert.deepEqual(await (await post(app, uid, {action: 'erase'})).json(), {erased: true});
  for (const path of [`billing_accounts/${uid}`, `billing_purchases/${key}`]) assert.equal(await db.get(path), undefined, path);
  assert.ok(await db.get(`billing_erased/${hash(uid)}`));
  assert.equal((await post(app, uid, {action: 'context'})).status, 401);
  assert.equal((await post(app, other, {action: 'context'})).status, 200);
});
