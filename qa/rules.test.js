import {before, after, test} from 'node:test';
import {readFile} from 'node:fs/promises';
import {initializeTestEnvironment, assertFails, assertSucceeds} from '@firebase/rules-unit-testing';
import {doc, getDoc, setDoc, collection, getDocs, deleteDoc} from 'firebase/firestore';
import {ref, uploadBytes, getBytes, deleteObject} from 'firebase/storage';
let env;
before(async () => {
  env = await initializeTestEnvironment({projectId: 'demo-molokheya-qa',
    firestore: {host: '127.0.0.1', port: 8080, rules: await readFile(new URL('../firestore.rules', import.meta.url), 'utf8')},
    storage: {host: '127.0.0.1', port: 9199, rules: await readFile(new URL('../storage.rules', import.meta.url), 'utf8')}});

});
after(async () => { await env?.cleanup(); });
const owner = () => env.authenticatedContext('qa-owner').firestore();
const guest = () => env.unauthenticatedContext().firestore();
test('anonymous reader can fetch public catalog but cannot write it', async () => {
  await assertSucceeds(getDoc(doc(guest(), 'meals/qa-meal')));
  await assertFails(setDoc(doc(guest(), 'meals/qa-meal'), {name_en: 'unauthorized'}));
});
test('published price snapshot is readable without permitting enumeration or writes', async () => {
  await assertSucceeds(getDoc(doc(guest(), 'price_catalogs/current')));
  await assertFails(getDocs(collection(guest(), 'price_catalogs')));
  await assertFails(setDoc(doc(owner(), 'price_catalogs/current'), {payload: 'tampered'}));
  await assertFails(getDoc(doc(owner(), 'price_catalogs/other')));
});
test('sync leases and reports are private even to signed-in users', async () => {
  await assertFails(getDoc(doc(owner(), 'price_sync_private/latest_run')));
  await assertFails(setDoc(doc(owner(), 'price_sync_private/lease'), {owner: 'qa-owner'}));
});
test('users cannot read or write someone else’s plan or shopping list', async () => {
  for (const path of ['weeklyPlan/current','shoppingList/current','nutritionProfile/current','cookedMeals/qa-entry']) {
    await assertFails(getDoc(doc(owner(), `users/qa-other/${path}`)));
    await assertFails(setDoc(doc(owner(), `users/qa-other/${path}`), {}));
  }
});
test('unauthenticated requests cannot read private user data', async () => {
  await assertFails(getDoc(doc(guest(), 'users/qa-owner/weeklyPlan/current')));
});
test('malformed own plan and forged premium entitlement are denied', async () => {
  await assertFails(setDoc(doc(owner(), 'users/qa-owner/weeklyPlan/current'), {days: 'invalid'}));
  await assertFails(setDoc(doc(owner(), 'users/qa-owner/subscription/current'), {tier: 'premium', source: 'app_store', last_verified_at: new Date().toISOString(), expires_at: '2099-01-01T00:00:00Z'}));
});
test('waitlist is not enumerable and another person’s email cannot be read', async () => {
  await assertFails(getDocs(collection(owner(), 'waitlist')));
  await assertFails(getDoc(doc(owner(), 'waitlist/other@example.test')));
});
test('photo owner can upload, read and remove a JPEG; another user cannot read it', async () => {
  const storage = env.authenticatedContext('qa-owner').storage();
  const path = 'users/qa-owner/cooked/qa-photo.jpg';
  await assertSucceeds(uploadBytes(ref(storage, path), new Uint8Array([255,216,255,217]), {contentType:'image/jpeg'}));
  await assertSucceeds(getBytes(ref(storage, path)));
  await assertFails(getBytes(ref(env.authenticatedContext('qa-other').storage(), path)));
  await assertFails(getBytes(ref(env.unauthenticatedContext().storage(), path)));
  await assertSucceeds(deleteObject(ref(storage, path)));
});
test('photo type, extension and size are enforced by server rules', async () => {
  const storage = env.authenticatedContext('qa-owner').storage();
  await assertFails(uploadBytes(ref(storage, 'users/qa-owner/cooked/qa.png'), new Uint8Array(8), {contentType:'image/png'}));
  await assertFails(uploadBytes(ref(storage, 'users/qa-owner/cooked/qa.jpg'), new Uint8Array(8), {contentType:'text/plain'}));
  await assertFails(uploadBytes(ref(storage, 'users/qa-owner/cooked/qa-big.jpg'), new Uint8Array(2 * 1024 * 1024), {contentType:'image/jpeg'}));
});

test('verified access can only be published by the server and remains private', async () => {
  const path = 'users/qa-owner/verifiedSubscription/current';
  const forged = {verification_version:1,tier:'premium',expires_at:'2099-01-01T00:00:00Z'};
  await assertFails(setDoc(doc(owner(), path), forged));
  await env.withSecurityRulesDisabled(async context => setDoc(doc(context.firestore(), path), forged));
  await assertSucceeds(getDoc(doc(owner(), path)));
  await assertFails(setDoc(doc(owner(), path), {...forged,expires_at:'2199-01-01T00:00:00Z'}));
  await assertFails(getDoc(doc(env.authenticatedContext('qa-other').firestore(), path)));
  await assertFails(getDoc(doc(guest(), path)));
  // Account erasure can remove access, but cannot create a replacement grant.
  await assertSucceeds(deleteDoc(doc(owner(), path)));
  await assertFails(setDoc(doc(owner(), path), forged));
});
test('purchase ownership, receipts and one-time ledgers cannot be read or written by clients', async () => {
  for (const path of ['billing_accounts/qa-owner','billing_purchases/fake','billing_grants/qa-owner/claims/trial','billing_migrations/fake','billing_erased/fake']) {
    await assertFails(getDoc(doc(owner(),path)));
    await assertFails(setDoc(doc(owner(),path),{uid:'qa-owner'}));
    await assertFails(deleteDoc(doc(owner(),path)));
  }
});
test('promo definitions, counters and grant markers cannot be forged by clients', async () => {
  await assertFails(getDoc(doc(owner(),'promoCodes/PRIVATE')));
  await assertFails(setDoc(doc(owner(),'promoCodes/PRIVATE'),{active:true,grants_days:365,redeemed_count:0}));
  for(const path of ['users/qa-owner/freeTrial/current','users/qa-owner/redeemedPromoCodes/PRIVATE']) {
    await assertFails(setDoc(doc(owner(),path),{claimed_at:new Date().toISOString(),redeemed_at:new Date().toISOString()}));
  }
});

test('owners can erase plans, shopping, favorites and preferences without relaxing write validation',async()=>{
  for(const collection of ['weeklyPlan','shoppingList','favorites','preferences']){
    const path=`users/qa-owner/${collection}/current`;
    await env.withSecurityRulesDisabled(async context=>setDoc(doc(context.firestore(),path),{legacy:true}));
    await assertFails(deleteDoc(doc(env.authenticatedContext('qa-other').firestore(),path)));
    await assertSucceeds(deleteDoc(doc(owner(),path)));
  }
});
