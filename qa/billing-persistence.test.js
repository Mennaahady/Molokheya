import {test, after} from 'node:test';
import assert from 'node:assert/strict';
import {randomUUID} from 'node:crypto';
import {initializeApp, deleteApp} from 'firebase-admin/app';
import {getFirestore} from 'firebase-admin/firestore';
import {BillingService, BUNDLE_ID, hash} from '../billing-service/src/core.js';

// Store results are synthetic; persistence and transactions use real local
// Firestore. Never import the external store adapter or production credentials.
if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080') {
  throw Error('Explicit local Firestore emulator required; live writes refused.');
}
process.env.GOOGLE_APPLICATION_CREDENTIALS = new URL('./.runtime/NO_LIVE_CREDENTIALS.json', import.meta.url).pathname;
const app = initializeApp({projectId: 'demo-molokheya-qa'}, `persistence-${randomUUID()}`);
const db = getFirestore(app);
const store = {
  get: async path => (await db.doc(path).get()).data(),
  transaction: action => db.runTransaction(tx => action({
    get: async path => (await tx.get(db.doc(path))).data(),
    set: (path, value) => tx.set(db.doc(path), value),
  })),
};
after(() => deleteApp(app));

async function fixture(run) {
  const prefix = `qa-persistence-${randomUUID()}`;
  const uids = [`${prefix}-owner`, `${prefix}-other`];
  const originals = [`${prefix}-old`, `${prefix}-new`];
  const now = new Date();
  try {
    await run({uids, originals, now});
  } finally {
    for (const uid of uids) {
      await db.doc(`billing_accounts/${uid}`).delete();
      await db.recursiveDelete(db.doc(`users/${uid}`));
    }
    for (const original of originals) {
      await db.doc(`billing_purchases/${hash(`google_play:${original}`)}`).delete();
    }
  }
}

test('local Firestore commits purchase delivery before acknowledgement and locks replay ownership', async () => {
  await fixture(async ({uids: [owner, other], originals: [originalId], now}) => {
    let acknowledgements = 0;
    const service = new BillingService(store, {
      verify: async (_request, context) => ({
        platform: 'google_play', productId: 'molokheya_plus_monthly',
        bundleId: BUNDLE_ID, originalId, accountToken: context.accountToken,
        environment: 'Production', active: true, willRenew: true,
        expiresAt: new Date(now.getTime() + 30 * 86400000).toISOString(),
      }),
      acknowledge: async () => {
        const visible = await store.get(`users/${owner}/verifiedSubscription/current`);
        const privateProof = await store.get(`billing_purchases/${hash(`google_play:${originalId}`)}`);
        assert.equal(visible?.tier, 'premium');
        assert.equal(visible?.verification_version, 1);
        assert.equal(privateProof?.uid, owner);
        acknowledgements++;
      },
    }, {clock: () => now});
    const request = {platform: 'google_play', productId: 'molokheya_plus_monthly', proof: 'synthetic-local-proof'};
    const results = await Promise.all([service.verify(owner, request), service.verify(owner, request)]);
    assert.ok(results.every(r => r.activePurchase && r.entitlement.tier === 'premium'));
    assert.equal(acknowledgements, 2); // Store acknowledgement must be retry-safe.
    const before = await store.get(`users/${owner}/verifiedSubscription/current`);
    await assert.rejects(service.verify(other, request), error => error.code === 'purchase_already_claimed');
    assert.equal(await store.get(`users/${other}/verifiedSubscription/current`), undefined);
    assert.deepEqual(await store.get(`users/${owner}/verifiedSubscription/current`), before);
  });
});

test('local Firestore replacement tombstone prevents revoked access being revived by an old active token', async () => {
  await fixture(async ({uids: [uid], originals: [oldId, newId], now}) => {
    const service = new BillingService(store, {}, {clock: () => now});
    const context = await service.context(uid);
    const base = {platform: 'google_play', productId: 'molokheya_plus_monthly', bundleId: BUNDLE_ID,
      accountToken: context.accountToken, environment: 'Production', active: true, willRenew: true,
      expiresAt: new Date(now.getTime() + 30 * 86400000).toISOString()};
    const request = {proof: 'synthetic-local-proof'};
    await service.applyProof(uid, {...base, originalId: oldId}, request, context);
    await service.applyProof(uid, {...base, originalId: newId, linkedOriginalId: oldId}, request, context);
    const revoked = await service.applyProof(uid, {...base, originalId: newId, active: false, revoked: true}, request, context);
    assert.equal(revoked.tier, 'free');
    const replay = await service.applyProof(uid, {...base, originalId: oldId}, request, context);
    assert.equal(replay.tier, 'free');
    assert.equal((await store.get(`users/${uid}/verifiedSubscription/current`)).tier, 'free');
    assert.equal((await store.get(`billing_purchases/${hash(`google_play:${oldId}`)}`)).superseded_by,
      hash(`google_play:${newId}`));
  });
});
