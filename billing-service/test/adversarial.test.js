import {test} from 'node:test';
import assert from 'node:assert/strict';
import {BillingService, BUNDLE_ID, hash} from '../src/core.js';

const token='12345678-1234-4234-8234-123456789012';
const now=new Date('2026-11-01T00:00:00Z');
const request={platform:'google_play',productId:'molokheya_plus_monthly',proof:'old'};
const proof=overrides=>({platform:'google_play',productId:request.productId,bundleId:BUNDLE_ID,
 originalId:'old',accountToken:token,expiresAt:'2026-12-01T00:00:00Z',active:true,
 revoked:false,willRenew:true,environment:'Production',...overrides});
class Store {
 data=new Map(); chain=Promise.resolve();
 async get(key){return structuredClone(this.data.get(key));}
 transaction(work){
  const next=this.chain.then(async()=>{
   const pending=new Map();
   const result=await work({get:key=>this.get(key),set:(key,value)=>pending.set(key,structuredClone(value))});
   for(const [key,value] of pending)this.data.set(key,value);
   return result;
  }); this.chain=next.catch(()=>{});return next;
 }
}
function fixture(){const store=new Store();let value=proof({});const service=new BillingService(store,{verify:async()=>value},{clock:()=>now,uuid:()=>token});return {store,service,set:valueNext=>value=valueNext};}
test('a replaced Play token cannot resurrect access after its replacement is revoked',async()=>{
 const {store,service,set}=fixture();await service.verify('u',request);
 set(proof({originalId:'new',linkedOriginalId:'old',expiresAt:'2027-01-01T00:00:00Z'}));
 await service.verify('u',{...request,proof:'new'});
 set(proof({originalId:'new',linkedOriginalId:'old',revoked:true,active:false}));
 await service.verify('u',{...request,proof:'new'});
 set(proof({}));await service.verify('u',request);
 assert.equal((await store.get('users/u/verifiedSubscription/current')).tier,'free');
 assert.equal((await store.get(`billing_purchases/${hash('google_play:old')}`)).superseded_by,hash('google_play:new'));
});
test('an older in-flight response cannot overwrite a more recent revocation',async()=>{
 const {store,service}=fixture();const context=await service.context('u');
 await service.applyProof('u',proof({observedAt:'2026-11-01T00:00:02Z',revoked:true,active:false}),request,context);
 await service.applyProof('u',proof({observedAt:'2026-11-01T00:00:01Z'}),request,context);
 assert.equal((await store.get('users/u/verifiedSubscription/current')).tier,'free');
});
test('legacy promo markers prevent repeated credit after migration',async()=>{
 const {store,service}=fixture();
 store.data.set('promoCodes/OLD',{active:true,grants_days:14});
 store.data.set('users/u/redeemedPromoCodes/OLD',{redeemed_at:'2026-10-01'});
 assert.equal((await service.grant('u','promo',{code:'OLD'})).result,'alreadyRedeemed');
 assert.equal(await store.get('users/u/verifiedSubscription/current'),undefined);
});
test('malformed promo limits do not create an unbounded grant',async()=>{
 const {store,service}=fixture();
 for(const extra of [{max_redemptions:-1},{max_redemptions:'100'},{redeemed_count:-1}]){
  store.data.set('promoCodes/BAD',{active:true,grants_days:14,...extra});
  await assert.rejects(service.grant('u','promo',{code:'BAD'}),e=>e.code==='invalid_promo');
 }
});
test('a receipt cannot escape a sandbox account into production access',async()=>{
 const {service,set,store}=fixture();set(proof({environment:'Sandbox'}));
 await assert.rejects(service.verify('u',request),e=>e.code==='sandbox_not_allowed');
 assert.equal(await store.get('users/u/verifiedSubscription/current'),undefined);
 await service.verify('u',request,{billingSandbox:true});
 assert.equal((await store.get('users/u/verifiedSubscription/current')).tier,'premium');
});

test('legacy receipts require a private explicit ownership approval',async()=>{
 const {service,store,set}=fixture();set(proof({accountToken:undefined}));
 await assert.rejects(service.verify('u',request),e=>e.code==='purchase_not_owned');
 const migration=`billing_migrations/${hash('google_play:old')}`;
 store.data.set(migration,{uid:'another',approved:true});
 await assert.rejects(service.verify('u',request),e=>e.code==='purchase_not_owned');
 store.data.set(migration,{uid:'u',approved:true});
 await service.verify('u',request);
 assert.equal((await store.get('users/u/verifiedSubscription/current')).tier,'premium');
 set(proof({accountToken:'conflicting-owner'}));
 await assert.rejects(service.verify('u',request),e=>e.code==='purchase_not_owned');
});
test('an erased account cannot recreate billing state from an in-flight request',async()=>{
 const {service,store}=fixture();const context=await service.context('u');
 store.data.set(`billing_erased/${hash('u')}`,{expires_at:new Date(now.getTime()+86400000)});
 store.data.delete('billing_accounts/u');
 await assert.rejects(service.context('u'),e=>e.code==='account_deleted');
 await assert.rejects(service.grant('u','trial'),e=>e.code==='account_deleted');
 await assert.rejects(service.applyProof('u',proof({}),request,context),e=>e.code==='account_deleted');
 assert.equal(await store.get('billing_accounts/u'),undefined);
 assert.equal(await store.get('users/u/verifiedSubscription/current'),undefined);
});
test('private grant recovery restores access without extending it or reclaiming a reward',async()=>{
 const {service,store}=fixture();await service.grant('u','trial');
 const before=await store.get('users/u/verifiedSubscription/current');
 store.data.delete('users/u/verifiedSubscription/current');
 await service.context('u');
 assert.equal((await store.get('users/u/verifiedSubscription/current')).expires_at,before.expires_at);
 assert.equal((await service.grant('u','trial')).result,'alreadyRedeemed');
});
