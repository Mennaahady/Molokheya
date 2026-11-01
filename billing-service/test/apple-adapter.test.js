import {test} from 'node:test';
import assert from 'node:assert/strict';
import {StoreVerifier} from '../src/stores.js';
const tx={type:'Auto-Renewable Subscription',transactionId:'123',originalTransactionId:'100',
 bundleId:'com.molokheya.app',productId:'molokheya_plus_monthly',appAccountToken:'opaque-owner',
 expiresDate:Date.parse('2026-12-01T00:00:00Z'),purchaseDate:Date.parse('2026-11-01T00:00:00Z'),environment:'Production'};
function fixture({status=1,transaction=tx,renewal={autoRenewStatus:1},badSignature=false}={}){
 const verifier=new StoreVerifier({local:()=>false});const checked=[];
 verifier.appleTools=async()=>({
  client:{getTransactionInfo:async()=>({signedTransactionInfo:'signed-first'}),
   getAllSubscriptionStatuses:async()=>({data:[{lastTransactions:[{status,signedTransactionInfo:'signed-latest',signedRenewalInfo:'signed-renewal'}]}]})},
  verifier:{verifyAndDecodeTransaction:async value=>{
   checked.push(value);if(badSignature)throw Error('Invalid signature');return transaction;
  },verifyAndDecodeRenewalInfo:async value=>{checked.push(value);return renewal;}},
 });return {verifier,checked};
}
const request={platform:'app_store',transactionId:'123',proof:'123'};
test('Apple adapter verifies both the current transaction and its renewal record',async()=>{
 const {verifier,checked}=fixture();const result=await verifier.verify(request,{});
 assert.deepEqual(checked,['signed-first','signed-latest','signed-renewal']);
 assert.equal(result.accountToken,'opaque-owner');assert.equal(result.originalId,'100');
 assert.equal(result.expiresAt,'2026-12-01T00:00:00.000Z');assert.equal(result.willRenew,true);
});
test('Apple grace period uses the verified grace expiry; revoked purchases are inactive',async()=>{
 const grace=Date.parse('2026-12-04T00:00:00Z');
 const result=await fixture({status:4,renewal:{autoRenewStatus:1,gracePeriodExpiresDate:grace}}).verifier.verify(request,{});
 assert.equal(result.active,true);assert.equal(result.expiresAt,new Date(grace).toISOString());
 const revoked=await fixture({status:5,transaction:{...tx,revocationDate:Date.now()}}).verifier.verify(request,{});
 assert.equal(revoked.revoked,true);assert.equal(revoked.active,false);
});
test('expired and billing-retry Apple statuses do not confer access',async()=>{
 for(const status of [2,3])assert.equal((await fixture({status}).verifier.verify(request,{})).active,false);
});
test('unverified Apple transaction data cannot become a proof',async()=>{
 await assert.rejects(fixture({badSignature:true}).verifier.verify(request,{}));
});
test('Apple subscription types and expiry are validated before granting',async()=>{
 for(const transaction of [{...tx,type:'Consumable'},{...tx,expiresDate:undefined}])
  await assert.rejects(fixture({transaction}).verifier.verify(request,{}));
});
