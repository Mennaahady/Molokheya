import {test} from 'node:test';
import assert from 'node:assert/strict';
import {StoreVerifier} from '../src/stores.js';
const proof='simulated-token';
function google(body) {
  const calls=[];
  const verifier=new StoreVerifier({local:()=>false,
    authFactory:()=>({getClient:async()=>({getAccessToken:async()=>({token:'simulated-server-token'})})}),
    fetchImpl:async(url,options)=>{calls.push({url,method:options.method}); return new Response(options.method==='POST' ? '' : JSON.stringify(body),{status:200});}});
  return {verifier,calls};
}
const body={subscriptionState:'SUBSCRIPTION_STATE_ACTIVE',externalAccountIdentifiers:{obfuscatedExternalAccountId:'opaque-account'},
  acknowledgementState:'ACKNOWLEDGEMENT_STATE_PENDING',lineItems:[{productId:'molokheya_plus_monthly',expiryTime:'2026-12-01T00:00:00Z',autoRenewingPlan:{autoRenewEnabled:true}}]};
test('local emulators refuse external store access before reading credentials or making requests',async()=>{
  let accessed=false;
  const verifier=new StoreVerifier({local:()=>true,authFactory:()=>{accessed=true; throw Error('unexpected');},fetchImpl:()=>{accessed=true; throw Error('unexpected');}});
  await assert.rejects(verifier.verify({platform:'google_play',proof},{}),e=>e.code==='store_verification_unavailable');
  assert.equal(accessed,false);
});
test('simulated Play API response supplies account binding, expiry and renewal state',async()=>{
  const {verifier,calls}=google(body);
  const result=await verifier.verify({platform:'google_play',proof},{});
  assert.equal(result.accountToken,'opaque-account'); assert.equal(result.expiresAt,'2026-12-01T00:00:00Z'); assert.equal(result.active,true);
  await verifier.acknowledge(result); assert.equal(calls[1].method,'POST');
  assert(calls[0].url.startsWith('https://androidpublisher.googleapis.com/androidpublisher/v3/applications/com.molokheya.app/'));
});
test('empty acknowledgement response is accepted without JSON parsing errors',async()=>{
  const {verifier}=google(body); const result=await verifier.verify({platform:'google_play',proof},{});
  await assert.doesNotReject(verifier.acknowledge(result));
});
test('paused and held subscriptions are not active even with a future expiry',async()=>{
  for(const state of ['SUBSCRIPTION_STATE_PAUSED','SUBSCRIPTION_STATE_ON_HOLD','SUBSCRIPTION_STATE_PENDING']) {
    const {verifier}=google({...body,subscriptionState:state});
    assert.equal((await verifier.verify({platform:'google_play',proof},{})).active,false);
  }
});
test('unknown store products and missing expiry are rejected',async()=>{
  for(const lineItems of [[{productId:'unknown',expiryTime:'2026-12-01'}],[{productId:'molokheya_plus_monthly'}]]) {
    await assert.rejects(google({...body,lineItems}).verifier.verify({platform:'google_play',proof},{}));
  }
});
