# Mobile release status, 1 November 2026

The product is the Android/iOS app. The existing landing page is already prepared; no web app or landing-page rebuild is part of this release. Browser builds remain internal test previews.

## Verified code and builds

- The reviewed release is in [PR #1](https://github.com/Mennaahady/Molokheya/pull/1), branch `codex/mobile-launch-build`.
- [Unsigned iOS build 41286347935](https://github.com/Mennaahady/Molokheya/actions/runs/41286347935) passed analysis, **671 tests**, and native release compilation on macOS. It produced `com.molokheya.app`, version 1.0.0+24, from app source commit `d13b906`. The app has no signing signature or provisioning profile. Vendor framework signatures do not make the app installable on an iPhone.
- The downloaded archive's SHA-256 is `124afc47fddbcc84e621260a1d700f21a64c849590ead2f5dbf3f9529a61eaac`. It is a compile-only artifact, not a store submission or paid-launch approval. `BILLING_URL` was not configured for live purchases.
- All three Node dependency trees (billing, collector, QA) report **zero audit vulnerabilities** after the scoped filesystem-helper fix. After that update: billing **31**, access rules **13**, billing/database integration **10**, collector **11**, Windows helper compatibility **3** tests passed. All **10** focused Windows accessibility/visual checks also passed after host-specific golden references were separated.
- Android debug/AOT builds and emulator sign-in, saved plans, server-owned Plus, local billing feedback and EN/AR navigation passed. Emulator performance evidence does not certify physical-device performance; the initial debug ANR and local Firestore connection warning remain documented in the detailed audit.
- The initial [iOS Simulator QA run](https://github.com/Mennaahady/Molokheya/actions/runs/41288106699) failed before app launch because AuthService imports the ignored Firebase options file even for demo email sign-in. The cloud-only fixture now supplies a synthetic demo configuration, without production credentials or Apple account access. The corrected [Simulator run 41313706523](https://github.com/Mennaahady/Molokheya/actions/runs/41313706523), test-fixture commit `d63692f`, **passed** native compilation and the end-to-end flow: local account sign-in, catalog retrieval, persisted plan, generated shopping list, persisted purchased status, planner/shopping rendering, English-to-Arabic RTL and back, and disposable-data cleanup. The test reported no unhandled Flutter exception. The captured Arabic shopping screenshot was visually reviewed for layout, localized prices and RTL; no overflow was observed. The final Simulator screenshot shows its Home screen after driver teardown. This does not certify store purchases, production startup latency or physical-device behavior.

## Owner-held rollout gates

The owner approved source push/merge and a guarded Firebase billing rollout, with no billing-plan changes, store-account access or purchases by the agent.

The deployment attempt stopped because `molokheyaapp` must use Firebase's Blaze plan before Cloud Build can be enabled. No billing function deployment or security-rules cutover completed. The owner chose to enable Blaze themselves and reconfirmed on 1 November that it is **not enabled yet**. Do not infer completion from elapsed time or change the billing plan on their behalf.

A minimal read-only migration inventory found **16** legacy subscription documents and **0** verified documents. Legacy sources: **9 trial**, **7 promo**; **5** have future expiries, **9** are expired and **2** lack a valid expiry. None lists a store-purchase source; that is not proof of payment or absence of payment. No identifiers, emails or individual records were printed or saved in the aggregate evidence.

The owner explicitly chose **manual migration review** rather than promotional carryover. Do not copy these records into verified entitlements, create continuity gifts, or deploy rules that cut them over. Review completion and compatible server grant paths are required before distributing the new client.

The signed Codemagic preflight now requires both the deployed HTTPS billing route and explicit `BILLING_LEGACY_REVIEW_COMPLETE=true`. Leave that acknowledgment unset until the owner completes review. The gate runs before signing/account operations. Unsigned compilation remains available independently.

Store API credentials/permissions, real purchase/restore/renewal/refund tests, and a signed installable iPhone build remain unverified. Neither store developer account has been accessed. The scheduled price collector remains prepared but inactive. Do not describe bundled observations as continuously live prices.

## Checkout safety

The integration checkout is `C:/Users/menna.adel/.codex/visualizations/2026/10/31/01a1907a-3652-7d20-901f-418b4a57f7d3/mobile-release-integration`. It contains a SHA-verified copy of the reviewed release changes from the build-24 preview worktree. That preview's old Git lock/staging was left untouched. The original build-18 checkout and its unrelated work were preserved. Public Firebase app configuration is held in an encrypted private-repository CI secret; no service-account file, private store key, upload key or signing certificate was uploaded.
