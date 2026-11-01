import {initializeApp} from 'firebase-admin/app';
import {getFirestore} from 'firebase-admin/firestore';
import {getAuth} from 'firebase-admin/auth';
import {onRequest} from 'firebase-functions/v2/https';
import {onSchedule} from 'firebase-functions/v2/scheduler';
import {onMessagePublished} from 'firebase-functions/v2/pubsub';
import {runWith} from 'firebase-functions/v1';
import {getStorage} from 'firebase-admin/storage';
import {BillingService, BillingError, hash} from './core.js';
import {StoreVerifier} from './stores.js';

const demoProject = process.env.GCLOUD_PROJECT ?? process.env.GOOGLE_CLOUD_PROJECT ?? '';
if (process.env.FUNCTIONS_EMULATOR === 'true' && !demoProject.startsWith('demo-')) throw Error('Only demo projects are allowed locally.');
const localDemo = process.env.FUNCTIONS_EMULATOR === 'true' && demoProject.startsWith('demo-');
if (localDemo) {
  if (!/^(127\.0\.0\.1|localhost):8080$/.test(process.env.FIRESTORE_EMULATOR_HOST ?? '') ||
      !/^(127\.0\.0\.1|localhost):9099$/.test(process.env.FIREBASE_AUTH_EMULATOR_HOST ?? '')) throw Error('Local demo hosts are required.');
  process.env.GOOGLE_APPLICATION_CREDENTIALS = new URL('../.runtime/NO_LIVE_CREDENTIALS.json',import.meta.url).pathname;
  initializeApp({projectId:demoProject,storageBucket:`${demoProject}.appspot.com`});
} else { initializeApp(); }
const db = getFirestore();
const store = {
  get: async path => (await db.doc(path).get()).data(),
  transaction: action => db.runTransaction(tx=>action({
    get:async path=>(await tx.get(db.doc(path))).data(),
    set:(path,data)=>tx.set(db.doc(path),data),
  })),
};
const verifier = new StoreVerifier();
const service = new BillingService(store,verifier);
const options = {region:'europe-west1', maxInstances:3, timeoutSeconds:120,
  secrets:process.env.FUNCTIONS_EMULATOR === 'true' ? [] : ['APPLE_IAP_PRIVATE_KEY','APPLE_IAP_KEY_ID','APPLE_IAP_ISSUER_ID']};

// Native requests have no Origin. Browser requests require an exact allowed origin.
const origins = new Set(['https://molokheyaapp.web.app','https://molokheyaapp.firebaseapp.com',
  ...(process.env.FUNCTIONS_EMULATOR === 'true' ? ['http://localhost:8766','http://localhost:8767'] : [])]);
export const billing = onRequest({...options,cors:false},async (req,res)=>{
  res.set('Cache-Control','no-store');
  const origin = req.get('origin');
  if (origin && !origins.has(origin)) { console.warn('Billing request rejected',{code:'origin_not_allowed',status:403}); res.status(403).json({error:'origin_not_allowed'}); return; }
  if (origin) { res.set('Access-Control-Allow-Origin',origin); res.set('Vary','Origin'); }
  if (req.method === 'OPTIONS') {
    res.set('Access-Control-Allow-Methods','POST'); res.set('Access-Control-Allow-Headers','Authorization,Content-Type'); res.status(204).send(''); return;
  }
  if (req.method !== 'POST') { res.status(405).json({error:'method_not_allowed'}); return; }
  try {
    if (!req.is('application/json') || !req.body || Buffer.byteLength(JSON.stringify(req.body)) > 24000) throw new BillingError('invalid_request');
    const bearer = req.get('authorization')?.match(/^Bearer (\S+)$/)?.[1];
    if (!bearer) throw new BillingError('unauthorized',401);
    let claims;
    try { claims = await getAuth().verifyIdToken(bearer,true); } catch { throw new BillingError('unauthorized',401); }
    const uid = claims.uid;
    const {action} = req.body;
    let result;
    if (action === 'context') result = {accountToken:(await service.context(uid,claims)).accountToken};
    else if (action === 'verify') result = await service.verify(uid,req.body,claims);
    else if (['trial','promo','waitlist'].includes(action)) result = await service.grant(uid,action,
      {code:req.body.code,email:claims.email,emailVerified:claims.email_verified === true},claims);
    else throw new BillingError('invalid_action');
    res.json(result);
  } catch (error) {
    // Never print purchase tokens, JWTs, private keys or provider error bodies.
    const code = error instanceof BillingError ? error.code : 'billing_unavailable';
    console.warn('Billing request rejected', {code, status:error instanceof BillingError ? error.status : 503});
    res.status(error instanceof BillingError ? error.status : 503).json({error:code});
  }
});

async function refreshPurchase(key) {
  const record = await store.get(`billing_purchases/${key}`);
  if (!record || record.superseded_by || !record.platform) return;
  const account = await store.get(`billing_accounts/${record.uid}`);
  if (!account) return;
  const request = {platform:record.platform,proof:record.proof,productId:record.product_id,transactionId:record.transaction_id};
  const observedAt = new Date().toISOString();
  const proof = {...await verifier.verify(request,account), observedAt};
  await service.applyProof(record.uid,proof,request,account);
}

// IAM on this Pub/Sub topic, not a public client message, authenticates RTDN.
export const playBillingNotification = onMessagePublished({...options,topic:'play-billing'},async event=>{
  if (process.env.FUNCTIONS_EMULATOR === 'true') return;
  const body = event.data.message.json;
  if (body?.packageName !== 'com.molokheya.app') return;
  const token = body.subscriptionNotification?.purchaseToken;
  if (typeof token === 'string' && token.length <= 16000) await refreshPurchase(hash(`google_play:${token}`));
});

export const appleBillingNotification = onRequest({...options,cors:false},async (req,res)=>{
  if (process.env.FUNCTIONS_EMULATOR === 'true') { res.status(503).send('local_only'); return; }
  if (req.method !== 'POST' || typeof req.body?.signedPayload !== 'string' || req.body.signedPayload.length > 24000) { res.status(400).send('invalid_request'); return; }
  try {
    const {verifier:apple} = await verifier.appleTools('Production');
    const notice = await apple.verifyAndDecodeNotification(req.body.signedPayload);
    if (notice.data?.signedTransactionInfo) {
      const tx = await apple.verifyAndDecodeTransaction(notice.data.signedTransactionInfo);
      await refreshPurchase(hash(`app_store:${tx.originalTransactionId}`));
    }
    res.status(200).send('ok');
  } catch { res.status(503).send('verification_unavailable'); }
});

export const refreshBilling = onSchedule({...options,schedule:'every 6 hours',timeZone:'Africa/Cairo'},async ()=>{
  if (process.env.FUNCTIONS_EMULATOR === 'true') return;
  const pending = await db.collection('billing_purchases').where('refresh_after','<=',Date.now()).limit(100).get();
  for (const row of pending.docs) {
    try { await refreshPurchase(row.id); }
    catch { await row.ref.update({refresh_after:Date.now()+3600000}); }
  }
});

// Private one-time ledgers survive client marker deletion, but not account erasure.
export const erasePrivateBillingData = runWith({failurePolicy:true}).auth.user().onDelete(async user=>{
  if (localDemo && !/^(127\.0\.0\.1|localhost):9199$/.test(process.env.FIREBASE_STORAGE_EMULATOR_HOST ?? '')) throw Error('Local storage host required.');
  // Read by every billing transaction. Prevent requests authenticated just
  // before Auth deletion from recreating records after cleanup finishes.
  await db.doc(`billing_erased/${hash(user.uid)}`).set({expires_at:new Date(Date.now()+86400000)});
  try { await getStorage().bucket().deleteFiles({prefix:`users/${user.uid}/`}); }
  catch (error) { if (error.code !== 404) throw error; }
  await db.doc(`billing_accounts/${user.uid}`).delete();
  await db.recursiveDelete(db.doc(`users/${user.uid}`));
  await db.recursiveDelete(db.doc(`billing_grants/${user.uid}`));
  const purchases = await db.collection('billing_purchases').where('uid','==',user.uid).get();
  for (const row of purchases.docs) await row.ref.delete();
  const migrations = await db.collection('billing_migrations').where('uid','==',user.uid).get();
  for (const row of migrations.docs) await row.ref.delete();
});
