// Uploader for the International Kitchens catalogue: world_ingredients and
// world_meals. A separate script from seed_firestore.js on purpose, so
// seeding the Egyptian catalogue can never write foreign dishes by accident,
// and so this one can be reviewed and run on its own.
//
// It does NOTHING by default. Run it as a dry run first:
//
//   cd seed && node seed_world_kitchens.js
//
// and only when the output is what you expect, add --write:
//
//   node seed_world_kitchens.js --write
//
// Before either, from the repo root:
//
//   python tools/world_kitchen/build.py
//   (from app/, in PowerShell)  flutter test test/tool_compute_world.dart
//   python tools/world_kitchen/check_world_data.py      must end at 0 failures
//
// The script refuses to write a meal that has not been through the compute
// step, because an uncomputed dish would show up in the app with no cost and
// no calories. Safe to re-run: every id is fixed, so a second run overwrites
// the same documents. It also needs the firestore.rules that allow public
// read of the two collections to be deployed before the app can see them.

const fs = require('fs');
const path = require('path');

const write = process.argv.includes('--write');

function loadJson(fileName) {
  const filePath = path.join(__dirname, 'world_seed_data', fileName);
  return JSON.parse(fs.readFileSync(filePath, 'utf8'));
}

const CUISINES = new Set(['italian', 'mexican', 'asian', 'lebanese']);

function problemsWith(meal) {
  const problems = [];
  if (!CUISINES.has(meal.cuisine)) problems.push(`cuisine "${meal.cuisine}"`);
  if (meal.cost_data_complete !== true || !meal.cost_per_serving) problems.push('cost not computed');
  if (meal.nutrition_data_complete !== true || !meal.nutrition_per_serving) problems.push('nutrition not computed');
  if (!meal.tags) problems.push('no allergen tags');
  return problems;
}

async function main() {
  const ingredients = loadJson('world_ingredients.json');
  const meals = loadJson('world_meals.json');

  const bad = meals.map((m) => [m.id, problemsWith(m)]).filter(([, p]) => p.length > 0);
  if (bad.length > 0) {
    for (const [id, problems] of bad) console.error(`${id}: ${problems.join(', ')}`);
    console.error('\nRefusing to continue: run the compute step and the data gate first.');
    process.exit(1);
  }

  console.log(`${ingredients.length} ingredients, ${meals.length} meals ready.`);
  for (const cuisine of CUISINES) {
    console.log(`  ${cuisine}: ${meals.filter((m) => m.cuisine === cuisine).length} dishes`);
  }

  if (!write) {
    console.log('\nDry run only. Nothing was written. Add --write to upload.');
    return;
  }

  const admin = require('firebase-admin');
  const serviceAccountPath = path.join(__dirname, 'service-account.json');
  if (!fs.existsSync(serviceAccountPath)) {
    console.error(`Missing ${serviceAccountPath}. See docs/SETUP.md.`);
    process.exit(1);
  }
  admin.initializeApp({ credential: admin.credential.cert(require(serviceAccountPath)) });
  const db = admin.firestore();

  for (const [collectionName, docs] of [
    ['world_ingredients', ingredients],
    ['world_meals', meals],
  ]) {
    const batch = db.batch();
    for (const doc of docs) {
      const { id, ...fields } = doc;
      batch.set(db.collection(collectionName).doc(id), fields);
    }
    await batch.commit();
    console.log(`Seeded ${docs.length} docs into "${collectionName}".`);
  }
  console.log('Done.');
}

main().catch((err) => {
  console.error('Seeding failed:', err);
  process.exit(1);
});
