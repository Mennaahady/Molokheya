# Billing pre-purchase failure repair — 7 November 2026

The iOS TestFlight build from app commit `7d61360` failed immediately after Subscribe, before Apple's confirmation sheet. The shared billing endpoint returned HTTP 503 for its authenticated `context` action, so the same failure affected Android builds using that endpoint.

## Confirmed causes and repairs

1. The Worker's `GOOGLE_SERVICE_ACCOUNT` secret was not valid JSON. The owner approved replacement with a locally validated credential for the existing billing service account. Credential contents are not in the repository or diagnostic logs.
2. Firestore and store clients invoked native `fetch` with their class instance as its receiver. Cloudflare rejected this with `Illegal invocation`; ordinary Node transport fakes had concealed it. Arrow wrappers now call the transport without that receiver. Strict-receiver regression tests reproduced both failures before the fix.
3. The billing service account had no project IAM roles, so Firestore rejected access. With explicit owner approval, only `roles/datastore.user` was added to that account in `molokheyaapp`. Existing bindings were preserved and read back. No billing-plan or store-account changes were made.

## Verification

- All 38 Worker tests passed, including the new transport regressions and checks that diagnostic logs exclude raw exception messages, identities, credentials and purchase proofs.
- Independent code review found no actionable issues.
- Live pre-purchase context returned HTTP 200 with an account token for a disposable email/password account.
- Billing cleanup and Firebase Auth deletion both returned HTTP 200. The standard hashed account-erasure marker remains by design.
- A direct Firestore diagnostic transaction began and rolled back successfully after IAM propagation.
- Deployed Firestore rules matched the reviewed repository source, including denial of client-created or client-updated verified subscriptions.
- The owner reported that Apple's purchase sheet now opens. A saved verified purchase must still be checked independently; opening the sheet is not proof of payment verification.

The deployment is a backend repair. Existing compatible Android and iOS builds do not need recompilation for these changes. The live diagnostic version after the transport fix was `471eeed3-ba0a-434e-9541-895ce3fcf889`.

## Remaining release checks

Confirm store purchase, restore, renewal, expiry, cancellation/refund and cross-account ownership behavior on both stores. Do not infer Android store verification from the iOS checkout opening. Legacy trial/promo handling remains subject to the owner's manual review; this repair creates no migration gifts or verified legacy purchases.

The configuration inventory also revealed key-like material used as secret names. Cleanup of those unused entries and owner rotation of any affected private keys remain outstanding. No store keys were rotated or developer accounts accessed during this repair.
