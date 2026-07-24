// One-time uploader for the Molokheya Firestore catalog.
//
// Usage (see docs/SETUP.md for the full first-run walkthrough):
//   1. In the Firebase console: Project settings -> Service accounts -> Generate new private key.
//   2. Save the downloaded file as seed/service-account.json (already gitignored).
//   3. cd seed && npm install && npm run seed
//
// Safe to re-run: every document id is deterministic (the ingredient_id /
// meal id / store id from the JSON files), so re-running overwrites the same
// docs instead of duplicating them.

const fs = require('fs');
const path = require('path');
const admin = require('firebase-admin');

const serviceAccountPath = path.join(__dirname, 'service-account.json');

if (!fs.existsSync(serviceAccountPath)) {
  console.error(
    `Missing ${serviceAccountPath}.\n` +
      'Download a service account key from Firebase console -> Project settings -> ' +
      'Service accounts -> Generate new private key, and save it at that path.'
  );
  process.exit(1);
}

admin.initializeApp({
  credential: admin.credential.cert(require(serviceAccountPath)),
});

const db = admin.firestore();

function loadJson(fileName) {
  const filePath = path.join(__dirname, 'seed_data', fileName);
  return JSON.parse(fs.readFileSync(filePath, 'utf8'));
}

async function seedCollection(collectionName, docs) {
  const batch = db.batch();
  for (const doc of docs) {
    const { id, ...fields } = doc;
    batch.set(db.collection(collectionName).doc(id), fields);
  }
  await batch.commit();
  console.log(`Seeded ${docs.length} docs into "${collectionName}".`);
}

async function main() {
  const meals = loadJson('meals.json');
  const ingredients = loadJson('ingredients.json');
  const storeTypes = loadJson('store_types.json');

  await seedCollection('meals', meals);
  await seedCollection('ingredients', ingredients);
  await seedCollection('store_types', storeTypes);

  console.log('Done.');
}

main().catch((err) => {
  console.error('Seeding failed:', err);
  process.exit(1);
});
