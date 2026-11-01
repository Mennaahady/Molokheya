# Verified Molokheya+ billing

Implemented and tested, but not deployed or store-certified. See [current release status](../docs/MOBILE_RELEASE_STATUS.md) for the successful unsigned iOS build, current Simulator result and owner-held rollout gates. Google/Apple developer accounts are outside the current authorization. Never deploy the rules by themselves or blindly copy legacy client-written premium records into the verified collection.

## Trust boundary

The Flutter app reads `users/{uid}/verifiedSubscription/current`. Only the Admin service creates or updates it. The assistant reads that same path and requires verification version 1 and a finite future expiry. Legacy `subscription/current` is ignored. Owner deletion permits account erasure, not issuing replacement access.

`billing` accepts authenticated JSON POST actions: `context`, `verify`, `trial`, `promo`, `waitlist`. Firebase token verification supplies the uid and verified email; body uid, tier, duration and expiry cannot grant access. Context creates an opaque UUID bound to that account. Native purchases pass it as the Play obfuscated account id / Apple appAccountToken. Store results must match the package, supported product, account token and environment. Receipt ownership is transactionally exclusive to one uid.

Google uses subscriptionsv2 status and authoritative expiry, including grace/hold/pause/cancel/expiry handling. Apple uses its official server library to verify signed transaction and renewal data, then reads the latest matching subscription status. An explicit server-side tester claim is required for sandbox credit. Local emulators refuse external store requests before reading credentials or contacting either store.

Delivery is committed before Play acknowledgement or client transaction completion. Verification failure leaves a valid pending purchase available for retry/restore. Valid inactive StoreKit history can be finished without granting access. Restore feedback says a request was made; it does not claim that a delayed store stream has finished or that an empty immediate batch means no purchases exist.

Private collections hold account binding, ownership, proof needed for rechecks and one-time grant ledgers. Trial duration is seven days, waitlist reward ninety days, and promo terms come from server-only definitions. Promo counters/claims are atomic. Legacy promo/trial markers are checked; deleting a visible marker does not remove a new private claim. Waitlist rewards require a verified email. No card details are collected.

Replaced Play tokens are tombstoned to prevent revocation followed by replay of an older token from resurrecting access. Older concurrent verification observations cannot overwrite a more recent observation for the same receipt. Source notifications trigger a fresh verification, rather than trusting a notification's claimed entitlement. A bounded six-hour sweep retries known receipts; superseded records are excluded from ordinary polling. Offline clients stop at the verified expiry, and server-side assistant access uses current server records.

An idempotent Auth deletion trigger removes user data, private billing ledgers/proofs and objects under the user's Storage prefix. It retries failures. In-app deletion retains the recent-login requirement. Deletion does not cancel the store subscription, and the existing warning remains visible.

## Local verification

Use Node 22 and project `demo-molokheya-qa` only. The QA entrypoint cannot run as a release. Firebase emulators: Auth 9099, Firestore 8080, Storage 9199, Functions 5001, all loopback. Use `firebase.qa.json`; production options must never be a fallback. On this Windows host, an isolated official Node 22 runtime is in the task artifacts; it avoids the Node 24 CLI shutdown crash. `FUNCTIONS_DISCOVERY_TIMEOUT=120` accommodates local SDK loading. Store libraries are loaded lazily.

From the repo root, with the documented local emulator environment:

```text
firebase emulators:start --project demo-molokheya-qa --only auth,firestore,storage,functions --config firebase.qa.json
node --test billing-service/test/*.test.js
node --test qa/rules.test.js
node --test qa/billing-http.test.js
node --test qa/billing-persistence.test.js
```

The persistence suite uses synthetic store responses and real local Firestore transactions to check commit-before-acknowledgement and replay protection; it never imports the external store adapter.

The HTTP suite creates a unique disposable account. It verifies token enforcement, owner binding, one-time trials, concurrent promos, invalid-proof failure, exact browser origins and server erasure. No real reset emails, payments or store calls occur. The initial emulator-worker cold start must be reported separately from warm functional checks; it is not a production cold-start benchmark.

Flutter: `flutter test`, `flutter analyze`; focused tests include `billing_client_test.dart`, `subscription_service_test.dart`, `entitlement_test.dart`. Store SDK responses in unit tests are simulated. They do not replace store sandbox/device lifecycle tests.

## Coordinated rollout gates, not performed

1. Inventory existing paid/trial/promo accounts using an authorized process. Client-written legacy records are not proof of payment. Purchases made before account tokens were bound need verified ownership migration or support handling; do not silently grant or transfer them, or cut over existing paying users before this is resolved.
2. An authorized account owner must configure store API permissions and server credentials, supported products, sandbox testers, Apple application id, Play RTDN publisher IAM and Apple signed notifications. No such account action is part of the current work.
3. Production configuration: Node 22, Firebase project/bucket; secrets `APPLE_IAP_PRIVATE_KEY`, `APPLE_IAP_KEY_ID`, `APPLE_IAP_ISSUER_ID`; non-secret `APPLE_APP_ID`. Google API access uses the function's authorized service identity. Never embed any of these credentials in Flutter, logs or source. The certificate files are public Apple roots, not signing credentials.
4. Review and deploy backend, rules and assistant as a coordinated change, then build the app with an HTTPS `BILLING_URL` for that deployed function. The default empty URL refuses new purchases before opening checkout. A local `main_qa.dart` build overrides the URL only to the demo function. Existing non-billing features remain independent.
5. Validate actual purchase, pending approval, acknowledgement, restore on another device, renewal, cancellation, grace, hold, expiry, revocation/refund, account switching, offline access and duplicate notifications using the approved store test setup. Configure refresh/notification delivery and monitoring. Emulator tests do not certify these gates.
6. Ship matching EN/AR privacy pages, purchase-history declarations and store disclosures. Validate signed iOS/Android builds and representative physical-device performance. No store upload or launch approval is implied by local green tests.

## Primary references

- [Google Play billing integration and verification](https://developer.android.com/google/play/billing/integrate)
- [Subscriptionsv2 resource](https://developers.google.com/android-publisher/api-ref/rest/v3/purchases.subscriptionsv2)
- [App Store Server API](https://developer.apple.com/documentation/appstoreserverapi)
- [Apple appAccountToken and original StoreKit applicationUsername](https://developer.apple.com/documentation/appstoreservernotifications/appaccounttoken)
- [Firebase initialization and idempotency guidance](https://firebase.google.com/docs/functions/tips)

## Legacy and deletion safety details

An old store receipt with no account token is accepted only if an authorized migration has placed `billing_migrations/{sha256(platform + ":" + originalId)}` with `{uid, approved:true}` after verifying ownership. Client writes to that collection are denied. A conflicting existing store account token is never overridden. Approval alone cannot grant access: the store proof still has to verify and supplies the expiry. Migration entries are erased with the account. No live approvals or legacy-data imports were performed.

Deleting the visible entitlement cannot extend a reward. Context can republish the existing private grant at its original expiry, which also permits recovery after a partial account-deletion failure. A hashed uid deletion barrier is read inside every billing transaction, preventing requests authenticated just before erasure from recreating data afterward. The barrier contains no email, purchase proof or raw uid. Its Timestamp TTL is configured in `firestore.indexes.json` to make it eligible for deletion after one day. TTL removal is asynchronous and must be activated in the coordinated rollout; it is not simulated by the emulator. The EN/AR privacy wording describes this limited marker.

`tools/release_preflight.py --probe --require-legacy-review` requires the deployed HTTPS endpoint and explicit `BILLING_LEGACY_REVIEW_COMPLETE=true` before the signed Codemagic workflow can proceed. Keep that acknowledgment unset pending manual review. The compile-only iOS workflow remains unsigned and does not access the Apple developer account; its native release build passed. Both workflows pin Flutter 3.47.5, matching this validation. Signed builds and store uploads have not been dispatched. Cloud Simulator checks use only a synthetic demo project.
