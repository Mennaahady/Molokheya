import {randomUUID} from 'node:crypto';
import {getAuth as getAdminAuth} from 'firebase-admin/auth';
import {before,after,test} from 'node:test';
import assert from 'node:assert/strict';
import {initializeApp as clientApp,deleteApp as deleteClient} from 'firebase/app';
import {getAuth,connectAuthEmulator,signInWithEmailAndPassword} from 'firebase/auth';
import {initializeApp as adminApp,deleteApp as deleteAdmin} from 'firebase-admin/app';
import {getFirestore} from 'firebase-admin/firestore';

if(process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080' || process.env.FIREBASE_AUTH_EMULATOR_HOST !== '127.0.0.1:9099') throw Error('Local emulator hosts are required; no live testing is allowed.');
const endpoint='http://127.0.0.1:5001/demo-molokheya-qa/europe-west1/billing';
const runUid='qa-billing-'+randomUUID();
const otherUid='qa-unrelated-'+randomUUID();
let app,admin,db,token,userDeleted=false;
before(async()=>{
  process.env.GOOGLE_APPLICATION_CREDENTIALS=new URL('./.runtime/NO_LIVE_CREDENTIALS.json',import.meta.url).pathname;
  admin=adminApp({projectId:'demo-molokheya-qa'},'qa-http-admin'); db=getFirestore(admin);
  app=clientApp({projectId:'demo-molokheya-qa',apiKey:'demo-qa-key'},'qa-http-client');
  const auth=getAuth(app); connectAuthEmulator(auth,'http://127.0.0.1:9099',{disableWarnings:true});
  const email=runUid+'@example.test';
  await getAdminAuth(admin).createUser({uid:runUid,email,password:'LocalQa123!',emailVerified:true});
  const user=(await signInWithEmailAndPassword(auth,email,'LocalQa123!')).user;
  token=await user.getIdToken();
});
after(async()=>{if(admin && !userDeleted)await getAdminAuth(admin).deleteUser(runUid);if(app)await deleteClient(app);if(admin)await deleteAdmin(admin);});
async function post(body,{authorized=true,origin}={}) {
  const response=await fetch(endpoint,{method:'POST',headers:{'content-type':'application/json',...(authorized?{authorization:`Bearer ${token}`} : {}),...(origin?{origin}:{})},body:JSON.stringify(body),signal:AbortSignal.timeout(30000)});
  return {status:response.status,body:await response.json()};
}
test('billing requires an authenticated Firebase user',async()=>{
  assert.equal((await post({action:'context'},{authorized:false})).status,401);
});
test('context returns an opaque account token and ignores client uid overrides',async()=>{
  const result=await post({action:'context',uid:otherUid});
  assert.equal(result.status,200);assert.match(result.body.accountToken,/^[a-f0-9-]{36}$/);
  assert.equal((await db.doc(`billing_accounts/${otherUid}`).get()).exists,false);
});
test('trial duration and owner are decided on the server',async()=>{
  const result=await post({action:'trial',uid:otherUid,grantsDays:9999});
  assert.equal(result.status,200);assert.equal(result.body.grantsDays,7);
  assert.equal((await db.doc(`users/${runUid}/verifiedSubscription/current`).get()).data().tier,'premium');
  assert.equal((await db.doc(`users/${otherUid}/verifiedSubscription/current`).get()).exists,false);
});
test('deleting a public trial marker cannot reclaim the trial',async()=>{
  await db.doc(`users/${runUid}/freeTrial/current`).delete();
  const result=await post({action:'trial'});assert.equal(result.body.result,'alreadyRedeemed');
});
test('concurrent redemption grants a code only once',async()=>{
  await db.doc('promoCodes/QA_SERVER14').set({active:true,grants_days:14,max_redemptions:2,redeemed_count:0});
  const result=await Promise.all([post({action:'promo',code:'QA_SERVER14'}),post({action:'promo',code:'QA_SERVER14'})]);
  assert.deepEqual(result.map(r=>r.body.result).sort(),['alreadyRedeemed','success']);
  assert.equal((await db.doc('promoCodes/QA_SERVER14').get()).data().redeemed_count,1);
});
test('local store-verification attempts fail closed without replacing existing access',async()=>{
  const before=(await db.doc(`users/${runUid}/verifiedSubscription/current`).get()).data();
  const result=await post({action:'verify',platform:'google_play',productId:'molokheya_plus_monthly',proof:'fake-local-proof',expires_at:'2099-01-01T00:00:00Z'});
  assert.equal(result.status,503);assert.equal(result.body.error,'store_verification_unavailable');
  assert.deepEqual((await db.doc(`users/${runUid}/verifiedSubscription/current`).get()).data(),before);
});
test('unapproved browser origins are refused',async()=>{
  assert.equal((await post({action:'context'},{origin:'https://unapproved.invalid'})).status,403);
});

test('account deletion erases verified access, private proof and one-time ledgers',async()=>{
  const proofPath=`billing_purchases/erasure-${runUid}`;
  await db.doc(proofPath).set({uid:runUid,proof:'synthetic-local-proof'});
  await db.doc(`users/${runUid}/favorites/current`).set({meal_ids:['qa-meal']});
  await getAdminAuth(admin).deleteUser(runUid);userDeleted=true;
  const paths=[proofPath,`billing_accounts/${runUid}`,`billing_grants/${runUid}/claims/trial`,
    `users/${runUid}/verifiedSubscription/current`,`users/${runUid}/favorites/current`];
  const deadline=Date.now()+45000;
  while(Date.now()<deadline){
    const remaining=await Promise.all(paths.map(path=>db.doc(path).get()));
    if(remaining.every(snapshot=>!snapshot.exists))return;
    await new Promise(resolve=>setTimeout(resolve,300));
  }
  assert.fail('Server erasure did not complete for the disposable account.');
});
