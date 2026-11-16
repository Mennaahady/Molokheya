# Referral program (planned for 1.0.2)

Built 2026-11-16 on branch `referral-program` (app) and in `_billingworker` branch `billing-worker` (server). Nothing is deployed and nothing is built. Menna chose: both people get 30 days, up to 5 friends each, ships in 1.0.2, not in 1.0.1.

## What a person sees

On the Molokheya+ screen (signed-in accounts only, never a guest) there is a card: "Invite a friend, you both get 30 free days", the person's own 7-letter code, "2 of 5 friends joined", and Share and Copy buttons. Share sends a message with the code and the Google Play link (Android only wording, no iPhone). The friend types the code in the existing code box on Molokheya+. There is no second box: the Worker treats a code that is not a promo code as a possible invite code.

## Rules (all enforced on the server, in `billing-service/src/core.js`)

- 30 days each, `REFERRAL_DAYS`. A person can bring in at most 5 friends, `MAX_REFERRALS`, so 150 free days at most.
- The friend's account must be new to the billing Worker: its `first_seen` is within the last 7 days. `first_seen` is stamped the first time an account reaches the Worker, which is when it first opens Molokheya+ or redeems a code. So "new" means new to Molokheya+, not new to Firebase: an older account that never opened Molokheya+ can still use a code, once, within the cap. The Firebase sign-up date is not in the sign-in token, and looking it up costs an extra request per redeem. Accounts that existed before this version have no `first_seen`, so they are never "new". This also means the program only starts working for people who update to the version that calls the Worker with the code.
- One invite code per account, ever (`billing_grants/{uid}/claims/referral`). Never your own code. Refused while free days are already running (same one-at-a-time rule as promo codes), and then the owner is not rewarded either.
- The owner's reward extends their free days if they are running, otherwise starts them. It is created even if the owner never opened Molokheya+.
- Guests (anonymous accounts) cannot take part: the Worker refuses anonymous tokens before any of this runs.
- Email verification is not required, so a person could make throwaway accounts to reach the cap. The cap (5) and the 30 days cost nothing real; if it is abused, add a check on email or on the sign-in provider in `redeemReferral`.

## Firestore data

`referral_codes/{CODE}` = `{uid}`, `referral_owners/{uid}` = `{code, count}`, `referral_claims/{uid}` = `{referrer, claimed_at}`. All are written only by the Worker (service account), so the security rules need no change: clients cannot read or write them (default deny). `firestore.rules` has no rule for these collections, and Firestore denies any path without a matching rule, so clients cannot touch them (checked 2026-11-16).

## Order to ship

1. Deploy the Worker (`cd C:\Personal\Molokheya\_billingworker\billing-worker; npx wrangler deploy`). It is backward compatible: the new `referralCode` action is only called by the 1.0.2 app, and the invite fallback only runs when no promo code matches.
2. Merge `referral-program` into the release branch, bump the version, run the tests.
3. Build Android and iPhone.

## Tests

Server: `billing-service/test/referral.test.js` (6), one HTTP test in `billing-worker/test/app.test.js`. App: `test/referral_test.dart` (code load, refusals, the card in English and Arabic, error with Retry).

## Not covered

The Share sheet and Copy button were not run on a phone. The message text should be read once on a phone in both languages. The one-person-many-accounts abuse above is a known gap, not a bug.
