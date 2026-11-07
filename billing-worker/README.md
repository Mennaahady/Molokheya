# Molokheya+ billing on a Cloudflare Worker

The same verified-billing service as `billing-service/`, running on a free Cloudflare Worker instead of Firebase Cloud Functions, so the Firebase project can stay on the free Spark plan. The Worker is deployed. On 7 November 2026, live authenticated pre-purchase context and account-cleanup checks passed; store purchase and lifecycle validation remain separate release gates. See [the context-failure repair](../docs/BILLING_CONTEXT_FIX.md).

The wire contract is unchanged: one HTTPS POST endpoint, `{action: context | verify | trial | promo | waitlist | erase}`, a Firebase ID token in `Authorization`. `BillingClient` in the app already speaks it; only `BILLING_URL` changes. The billing rules themselves (account binding, replay protection, grants, expiry maths) are not copied: this Worker imports `billing-service/src/core.js`, so the 31 tests of that file cover both. If `billing-service/` is ever deleted, move `core.js` here first.

## What differs from the Cloud Functions version

| Cloud Functions | Worker |
| --- | --- |
| Firebase Admin SDK, Firestore transactions | Firestore REST with the same transaction semantics (`src/firestore.js`), service-account OAuth |
| `@apple/app-store-server-library` | App Store Server API over `fetch` + `jose` (`src/stores.js`) |
| Auth `onDelete` trigger | `erase` action, called by the app right after it deletes the account |
| 6-hourly scheduler, 100 purchases a run | Cron every hour, 3 purchases a run (free plan: 50 subrequests per run). Each purchase is re-checked every 6 hours, so this serves about 70 subscribers; beyond that, use the paid Workers plan and raise `limit` in `sweep()` |
| Play real-time notifications (Pub/Sub) | Not wired. Pub/Sub needs a billing account on the Google project. The hourly sweep catches renewals, cancellations and refunds within hours instead |
| Apple server notifications | `POST /apple-notification`. The payload is never trusted for what it says; it only triggers a fresh lookup with Apple |

Apple's transaction JWS are decoded without re-checking the certificate chain, because they come straight from Apple's API over TLS in answer to our own authenticated request. A client or notification payload is only used to choose a transaction id to ask Apple about.

## Sandbox purchases

`ALLOW_SANDBOX = "true"` in `wrangler.toml` accepts store sandbox purchases from any signed-in account. Apple App Review and TestFlight pay in the sandbox, so refusing them gets the app rejected for a broken purchase. Sandbox identities are created by this team (Apple Sandbox accounts, Play license testers), so a customer cannot produce one. Set it to `"false"` to require the signed `billingSandbox` token claim instead.

## Limits of the free plan to know about

- 10 ms of CPU per request. Signing the store JWTs fits; if a request ever returns Cloudflare error 1102, that is the cause.
- 50 subrequests per request. A purchase verification uses about 20.
- 100,000 requests a day.

## Tests

```text
npm install
npm test                      # 38 tests: Firestore client, both stores, routing, auth, erase, sweep, safe diagnostics
FIRESTORE_EMULATOR_HOST=127.0.0.1:8091 node --test test/emulator.integration.js
```

The integration file needs a running Firestore emulator (firebase-tools 13 works with Java 17; newer needs Java 21). It checks concurrent transactions, a limited promo redeemed by five accounts at once, and a full purchase, cross-account refusal, refund-by-sweep and erase against real Firestore. Store answers are synthetic. No store or live project is contacted.

## Rollout, in order. These need the account owner

1. **Google Cloud, project `molokheyaapp`:** create a service account (for example `molokheya-billing`), give it the role *Cloud Datastore User*, create a JSON key. Enable the *Google Play Android Developer API* for the project.
2. **Play Console:** Users and permissions, invite that service account's email, grant *View financial data* and *Manage orders and subscriptions* for the Molokheya app.
3. **App Store Connect:** Users and Access, Integrations, In-App Purchase, generate a key. Keep the `.p8` (downloadable once), the Key ID and the Issuer ID.
4. **Secrets**, from this folder, each pasted when prompted:
   ```text
   npx wrangler secret put GOOGLE_SERVICE_ACCOUNT
   npx wrangler secret put APPLE_IAP_PRIVATE_KEY
   npx wrangler secret put APPLE_IAP_KEY_ID
   npx wrangler secret put APPLE_IAP_ISSUER_ID
   ```
5. **Deploy:** `npx wrangler deploy`. With the account that hosts `molokheya-assistant`, the URL is `https://molokheya-billing.mennaadel62.workers.dev`.
6. **Check it:** `BILLING_URL=<url> python tools/release_preflight.py --probe` from the repo root.
7. **App Store Connect:** App Information, App Store Server Notifications, set the production and sandbox URL to `<url>/apple-notification` (version 2).
8. **Firestore:** deploy `firestore.rules` (`npx firebase-tools deploy --only firestore:rules`) together with the app build that uses this endpoint, never before it. Older builds still write `subscription/current` and would lose Plus. There is no TTL policy on `billing_erased`: Google only allows TTL on projects with billing, so the small erase markers stay.
9. **Build the apps** with `--dart-define=BILLING_URL=<url>`.
10. **Test with real stores** before announcing paid launch: purchase, restore on a second device, cancel, refund, account deletion, using a Play license tester and an Apple sandbox account.
