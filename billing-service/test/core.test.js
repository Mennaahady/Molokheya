import {test} from 'node:test';
import assert from 'node:assert/strict';
import {BillingService, summarize, validateProof, BUNDLE_ID} from '../src/core.js';
const NOW = new Date('2026-10-31T12:00:00Z');
const ACCOUNT = '12345678-1234-4234-8234-123456789012';
class MemoryStore {
  data = new Map(); queue = Promise.resolve();
  async get(key) { return structuredClone(this.data.get(key)); }
  transaction(action) {
    const run = this.queue.then(async () => {
      const writes = new Map();
      const result = await action({get: key => this.get(key), set:(key,value) => writes.set(key, structuredClone(value))});
      for (const [key,value] of writes) this.data.set(key,value);
      return result;
    });
    this.queue = run.catch(() => {}); return run;
  }
}
const request = {platform:'google_play', productId:'molokheya_plus_monthly', proof:'public-test-token'};
const goodProof = overrides => ({platform:'google_play', productId:request.productId, bundleId:BUNDLE_ID,
  originalId:'public-test-token', accountToken:ACCOUNT, expiresAt:'2026-12-01T12:00:00Z',
  active:true, revoked:false, willRenew:true, environment:'Production', ...overrides});
function fixture(overrides = {}) {
  const store = new MemoryStore(); let acknowledgements = 0;
  const verifier = {verify:async () => goodProof(overrides), acknowledge:async () => { acknowledgements++; }};
  const service = new BillingService(store, verifier, {clock:()=>NOW, uuid:()=>ACCOUNT});
  return {store, service, acknowledgements:()=>acknowledgements};
}
test('untrusted/client-supplied tier and expiry never determine a purchase grant', async () => {
  const {store,service} = fixture();
  await service.verify('owner', {...request,tier:'premium',expires_at:'2099-01-01T00:00:00Z'});
  const published = await store.get('users/owner/verifiedSubscription/current');
  assert.equal(published.expires_at,'2026-12-01T12:00:00.000Z');
  assert.equal(await store.get('users/owner/subscription/current'),undefined);
});
test('replaying the same receipt cannot extend its authoritative expiry', async () => {
  const {store,service,acknowledgements} = fixture();
  await service.verify('owner',request); await service.verify('owner',request);
  assert.equal((await store.get('users/owner/verifiedSubscription/current')).expires_at,'2026-12-01T12:00:00.000Z');
  assert.equal(acknowledgements(),2);
});
test('a receipt bound to one account cannot be claimed by another', async () => {
  const {service} = fixture(); await service.verify('owner',request);
  await assert.rejects(service.verify('other',request), e=>e.code==='purchase_already_claimed');
});
test('changed package, unknown product, wrong account and unauthorized sandbox are rejected', () => {
  for (const change of [{bundleId:'com.other.app'},{productId:'unknown'},{accountToken:'other'},{environment:'Sandbox'}]) {
    assert.throws(()=>validateProof(goodProof(change),{accountToken:ACCOUNT,allowSandbox:false},NOW));
  }
});
test('expired, revoked and inactive subscriptions fail closed and are never acknowledged', async () => {
  for (const change of [{expiresAt:'2026-01-01T00:00:00Z'},{revoked:true},{active:false}]) {
    const {store,service,acknowledgements} = fixture(change);
    await service.verify('owner',request);
    assert.equal((await store.get('users/owner/verifiedSubscription/current')).tier,'free');
    assert.equal(acknowledgements(),0);
  }
});
test('verification failures never publish or acknowledge', async () => {
  const {store,service,acknowledgements} = fixture();
  service.verifier.verify = async () => { throw Error('simulated_provider_outage'); };
  await assert.rejects(service.verify('owner',request));
  assert.equal(await store.get('users/owner/verifiedSubscription/current'),undefined);
  assert.equal(acknowledgements(),0);
});
test('a one-time trial cannot be reclaimed by deleting its client-visible marker', async () => {
  const {store,service} = fixture();
  assert.equal((await service.grant('owner','trial')).result,'success');
  store.data.delete('users/owner/freeTrial/current');
  assert.equal((await service.grant('owner','trial')).result,'alreadyRedeemed');
});
test('concurrent promo redemption respects server limits and one-time claims', async () => {
  const {store,service} = fixture();
  store.data.set('promoCodes/QA14',{active:true,grants_days:14,redeemed_count:0,max_redemptions:1});
  const result = await Promise.all([service.grant('one','promo',{code:'QA14'}),service.grant('two','promo',{code:'QA14'})]);
  assert.deepEqual(result.map(r=>r.result).sort(),['limitReached','success']);
  assert.equal((await store.get('promoCodes/QA14')).redeemed_count,1);
});
test('expired and fabricated promo codes cannot grant premium', async () => {
  const {store,service} = fixture();
  store.data.set('promoCodes/OLD',{active:true,grants_days:90,redeemed_count:0,expires_at:'2020-01-01T00:00:00Z'});
  assert.equal((await service.grant('owner','promo',{code:'OLD'})).result,'expired');
  assert.equal((await service.grant('owner','promo',{code:'FAKE'})).result,'notFound');
});
test('waitlist rewards require the signed-in verified address and are granted only once', async () => {
  const {store,service} = fixture(); store.data.set('waitlist/qa@example.test',{email:'qa@example.test'});
  assert.equal((await service.grant('owner','waitlist',{email:'qa@example.test',emailVerified:false})).result,'notEligible');
  assert.equal((await service.grant('owner','waitlist',{email:'qa@example.test',emailVerified:true})).grantsDays,90);
  assert.equal((await service.grant('owner','waitlist',{email:'qa@example.test',emailVerified:true})).result,'alreadyRedeemed');
});
test('refund of an old replaced token cannot erase a newer valid subscription', async () => {
  const {store,service} = fixture(); await service.verify('owner',request);
  service.verifier.verify = async () => goodProof({originalId:'new-token',linkedOriginalId:'public-test-token',expiresAt:'2026-12-15T00:00:00Z'});
  await service.verify('owner',{...request,proof:'new-token'});
  service.verifier.verify = async () => goodProof({revoked:true});
  await service.verify('owner',request);
  assert.equal((await store.get('users/owner/verifiedSubscription/current')).expires_at,'2026-12-15T00:00:00.000Z');
});
test('a missing or malformed expiry never confers access', () => {
  assert.equal(summarize({invalid:{expires_at:null}},NOW).tier,'free');
  assert.equal(summarize({invalid:{expires_at:'broken'}},NOW).tier,'free');
});

test('a promo extension preserves the active store renewal status',()=>{
  const summary=summarize({paid:{source:'app_store',expires_at:'2026-11-15T00:00:00Z',will_renew:true,billing_period:'monthly',product_id:'molokheya_plus_monthly'},gift:{source:'promo_code',expires_at:'2027-01-01T00:00:00Z',will_renew:false}},NOW);
  assert.equal(summary.expires_at,'2027-01-01T00:00:00Z'); assert.equal(summary.will_renew,true);
  assert.equal(summary.source,'app_store');
});
