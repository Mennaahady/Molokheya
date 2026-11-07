# Faster subscription checkout implementation plan

> Execute inline using superpowers:executing-plans. Preserve server verification and account binding; do not access developer accounts or initiate store purchases.

The user reports roughly 10–20 seconds waiting for prices and again for Apple's purchase sheet. The current page queries products once, then Subscribe waits for server context and repeats the store query serially. The design is to share the current catalog query, prepare server context while the paywall loads, and start a nonblocking catalog prefetch after sign-in. Product objects are not persisted: retain a completed prefetch for only 30 seconds without a visible paywall, refresh on app resume, and bind preparation to the current Firebase uid.

- [x] Add failing service tests for shared catalog use, parallel preparation, retry after preparation errors, and rejection of account changes before store launch.
- [x] Add catalog/preparation providers with bounded catalog prefetch and page-scoped, account-bound server context. Reuse those futures in Subscribe; preserve verification and restore semantics.
- [x] Wire nonblocking catalog prefetch after sign-in and parallel context warming on the subscription page. Show plan choices/loading feedback immediately; add retry for failed catalog loads. Refresh prices on resume; preserve English/Egyptian Arabic.
- [x] Test prefetch expiry, account isolation, retries, resume behavior and EN/AR loading states. Run focused tests, full Flutter regression and analysis.
- [x] Obtain independent review and record limitations. Device/TestFlight timing must be measured in a new app build; do not promise instant responses from Apple or Google.

## Verification

- Focused checkout tests: 25 passed after reproducing the original shared-query and serial-preparation failures.
- Full Flutter regression: 719 passed; Flutter analysis: no issues.
- Independent review found no actionable issues with account isolation, retries, expiry, resume refresh or purchase verification boundaries.
- Android release version: 1.0.0+27. Native bundle verification recorded separately with the release artifact.
- Physical-device latency, completed sandbox purchase verification, restore and renewal remain unverified. Opening the Apple purchase sheet does not prove an entitlement grant.
