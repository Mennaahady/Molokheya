// Read-only diagnostic: lists Auth users and dumps their nutritionProfile +
// weeklyPlan docs, so we can see what's actually stored vs. what the app
// displays. Never writes anything.
const admin = require('firebase-admin');
const path = require('path');

admin.initializeApp({
  credential: admin.credential.cert(require(path.join(__dirname, 'service-account.json'))),
});

const db = admin.firestore();
const auth = admin.auth();

async function main() {
  const list = await auth.listUsers(50);
  for (const user of list.users) {
    console.log('=== User', user.uid, user.email || '(no email)', '===');
    const profileSnap = await db.collection('users').doc(user.uid).collection('nutritionProfile').doc('current').get();
    console.log('nutritionProfile:', profileSnap.exists ? JSON.stringify(profileSnap.data(), null, 2) : '(none)');
    const planSnap = await db.collection('users').doc(user.uid).collection('weeklyPlan').doc('current').get();
    if (planSnap.exists) {
      const data = planSnap.data();
      console.log('weeklyPlan generated_week_start:', data.generated_week_start);
      console.log('weeklyPlan days:', JSON.stringify(data.days));
      console.log('weeklyPlan has servings field:', Object.prototype.hasOwnProperty.call(data, 'servings'));
    } else {
      console.log('weeklyPlan: (none)');
    }
    console.log();
  }
}

main().catch((err) => {
  console.error('Inspection failed:', err);
  process.exit(1);
});
