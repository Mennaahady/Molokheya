// Exports the prices users have reported in the app to
// tools/price_check/price_reports.json, for tools/price_check/ingest_reports.py.
//
// Usage: cd seed && node export_price_reports.js
// Needs seed/service-account.json, like seed_firestore.js. Read-only.
// The output holds device ids, so it is git-ignored.

const fs = require('fs');
const path = require('path');
const admin = require('firebase-admin');

const serviceAccountPath = path.join(__dirname, 'service-account.json');
if (!fs.existsSync(serviceAccountPath)) {
  console.error(`Missing ${serviceAccountPath}. See the header of seed_firestore.js.`);
  process.exit(1);
}
admin.initializeApp({ credential: admin.credential.cert(require(serviceAccountPath)) });

(async () => {
  const since = new Date(Date.now() - 60 * 24 * 3600 * 1000).toISOString();
  const snap = await admin.firestore().collection('price_reports')
    .where('reported_at', '>=', since).get();
  const reports = snap.docs.map((d) => d.data());
  const out = path.join(__dirname, '..', 'tools', 'price_check', 'price_reports.json');
  fs.writeFileSync(out, JSON.stringify(reports, null, 1));
  console.log(`${reports.length} report(s) written to ${out}`);
})();
