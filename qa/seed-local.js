import {readFile} from 'node:fs/promises';
import {initializeApp} from 'firebase-admin/app';
import {getFirestore} from 'firebase-admin/firestore';
import {getAuth} from 'firebase-admin/auth';
import {createHash,randomUUID} from 'node:crypto';

// No service-account file or Application Default Credentials are used.
const projectId = 'demo-molokheya-qa';
if (process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8080' || process.env.FIREBASE_AUTH_EMULATOR_HOST !== '127.0.0.1:9099') throw Error('Local emulator hosts must be explicitly configured. Refusing any live write.');
process.env.GOOGLE_APPLICATION_CREDENTIALS = new URL('./.runtime/NO_LIVE_CREDENTIALS.json',import.meta.url).pathname;
initializeApp({projectId});
const db = getFirestore();
for (const [collection, file] of [
  ['meals', '../seed/seed_data/meals.json'],
  ['ingredients', '../seed/seed_data/ingredients.json'],
  ['store_types', '../seed/seed_data/store_types.json'],
  ['world_meals', '../seed/world_seed_data/world_meals.json'],
  ['world_ingredients', '../seed/world_seed_data/world_ingredients.json']
]) {
  const rows = JSON.parse(await readFile(new URL(file, import.meta.url), 'utf8'));
  for (let start = 0; start < rows.length; start += 400) {
    const batch = db.batch();
    for (const {id, ...data} of rows.slice(start, start + 400)) batch.set(db.doc(`${collection}/${id}`), data);
    await batch.commit();
  }
  console.log(collection, rows.length);
}
const payload = await readFile(new URL('../app/assets/data/brand_prices.json', import.meta.url), 'utf8');
await db.doc('price_catalogs/current').set({payload, revision: createHash('sha256').update(payload).digest('hex'), published_at: new Date().toISOString()});
for (const [uid, email] of [['qa-free', 'free@example.test'], ['qa-plus', 'plus@example.test'], ['qa-e2e', 'e2e@example.test'], ['qa-api','billing@example.test']]) {
  try { await getAuth().createUser({uid, email, password: 'LocalQa123!', emailVerified: true}); }
  catch (e) { if (e.code !== 'auth/uid-already-exists' && e.code !== 'auth/email-already-exists') throw e; }
}
const expiry = new Date(Date.now() + 7 * 86400000).toISOString();
const plusAccount = (await db.doc('billing_accounts/qa-plus').get()).data() ?? {};
await db.doc('billing_accounts/qa-plus').set({...plusAccount,
  accountToken:plusAccount.accountToken ?? randomUUID(),
  grants:{...plusAccount.grants,promotional:{source:'promo_code',expires_at:expiry,will_renew:false,billing_period:null,product_id:null}}});
await db.doc('users/qa-plus/verifiedSubscription/current').set({verification_version:1,tier:'premium',source:'promo_code',will_renew:false,last_verified_at:new Date().toISOString(),expires_at:expiry});
try { await getAuth().createUser({uid:'qa-verify',email:'verify@example.test',password:'LocalQa123!',emailVerified:false}); }
catch (e) { if (e.code !== 'auth/uid-already-exists' && e.code !== 'auth/email-already-exists') throw e; }
await db.doc('waitlist/verify@example.test').set({email:'verify@example.test',created_at:new Date().toISOString()});
console.log('Local-only test accounts ready. No real emails or cloud writes.');
