// Creates or updates Molokheya+ promo codes in Firestore.
//
// Usage (same credential as seed_firestore.js):
//   1. Firebase console -> Project settings -> Service accounts -> Generate new private key.
//   2. Save it as seed/service-account.json (already gitignored).
//   3. cd seed && npm install && node seed_promo_codes.js
//
// Safe to re-run: the document id IS the code, so re-running updates the
// same docs rather than duplicating them. redeemed_count is preserved on
// codes that already exist, so re-running never resets anyone's usage.
//
// Schema must match data/models/promo_code.dart:
//   grants_days, max_redemptions, redeemed_count, active, expires_at

const fs = require('fs');
const path = require('path');
const admin = require('firebase-admin');

const serviceAccountPath = path.join(__dirname, 'service-account.json');
if (!fs.existsSync(serviceAccountPath)) {
  console.error(
    `Missing ${serviceAccountPath}.\n` +
    'Firebase console -> Project settings -> Service accounts -> Generate new private key.'
  );
  process.exit(1);
}

admin.initializeApp({ credential: admin.credential.cert(require(serviceAccountPath)) });
const db = admin.firestore();

// When the code itself stops being redeemable, which is separate from how
// long the access it grants lasts. 60 days, so there is still a fortnight to
// onboard a late tester after the 45 day grant was sized.
const EXPIRES_AT = new Date(Date.now() + 60 * 24 * 60 * 60 * 1000).toISOString();

const CODES = {
  // One code, one purpose: give a tester Molokheya+ for the length of the
  // test. 45 days covers Play's 14 day closed-testing window with room for
  // the build to slip, and still ends on its own afterwards.
  'MOLOKHEYA-TEST': { grants_days: 45, max_redemptions: 50 },
};

async function main() {
  for (const [code, cfg] of Object.entries(CODES)) {
    const ref = db.collection('promoCodes').doc(code);
    const existing = await ref.get();
    const redeemed = existing.exists ? (existing.data().redeemed_count || 0) : 0;

    await ref.set({
      grants_days: cfg.grants_days,
      max_redemptions: cfg.max_redemptions,
      redeemed_count: redeemed,
      active: true,
      expires_at: EXPIRES_AT,
    });

    console.log(
      `${existing.exists ? 'updated' : 'created'}  ${code.padEnd(18)} ` +
      `${String(cfg.grants_days).padStart(3)} days  ` +
      `limit ${cfg.max_redemptions}  redeemed so far ${redeemed}`
    );
  }
  console.log(`\nAll codes expire ${EXPIRES_AT.slice(0, 10)}.`);
}

main().then(() => process.exit(0)).catch((err) => {
  console.error(err);
  process.exit(1);
});
