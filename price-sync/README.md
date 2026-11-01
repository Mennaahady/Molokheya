# Molokheya price refresh service

The Flutter **Refresh prices / تحديث الأسعار** action fetches the newest published catalog. It does not launch a scrape for each shopper. Dates, delivery context, revisions and diagnostics stay internal. Cards retain the simplified bilingual layout.

## Local preview

From `price-sync/`:

```powershell
npm ci
npx playwright install chromium
npm test
npm run refresh -- --limit=10 # optional bounded source check
$env:REFRESH_INTERVAL_HOURS='6'
npm start
```

From `app/`, build with `--dart-define=PRICE_SYNC_URL=http://localhost:8770`. Serve the web build at `http://localhost:8766`. Local JSON/cache and reports are ignored in `price-sync/data/`. Do not commit them. A new installation returns unavailable until a source check succeeds. The local timer only runs while this process/computer remains running; it is not the production schedule. CLI and server share an expiring on-disk lease. Do not run different data directories against the same local publication.

`node src/smoke.js` checks one curated product per retailer, saves internal evidence under ignored `data/`, and reports accepted versus retained observations. A blocked store is not bypassed. This is a bounded diagnostic, not a full catalog refresh.

## Collection and validation

The curated `catalog.seed.json` contains the 586 app observations for all 109 ingredient IDs. URLs come exclusively from that file. Update it deliberately alongside `app/assets/data/brand_prices.json` when adding products. One URL is fetched once per pass, and aliases are updated together only after identity, brand, selected pack, EGP price, enabled buy action and change-bound checks succeed. The six source adapters inspect public rendered pages using isolated contexts. They never import shopper cookies, login, location or addresses.

The parser deliberately holds ambiguous variants, multipacks, sale/regular-price conflicts, changed weights and price changes beyond 0.55–1.8 times the accepted price for manual review. A missing price, zero, denial, anti-bot page or unavailable product retains its old observation and timestamp. Scalable Spinneys goods use the visible price denominator. Pigeons and variable-weight rabbits remain per-piece prices. Store availability is only a visible listing signal, not delivery or checkout confirmation. Some sources block headless requests; use an authorized feed or manually reviewed evidence for those products rather than weakening validation.

A pass has an 18-minute work budget, a 25-minute lease and a persisted cursor so later passes continue through the catalog. Reports contain source errors and counts; previous accepted catalog is retained for rollback. Regular observations still age out in the app after seven days; promotions require an explicit expiry. A successful check can refresh a timestamp without changing the price.

## Production activation (not deployed)

Use a **private Cloud Run service** for the browser collector. Cloud Scheduler invokes `POST /refresh` with OIDC. The app reads `price_catalogs/current` directly from Firestore, requiring no collector secret in Flutter. Keep the assistant Worker separate.

1. Review project billing, source access, service identities and the Firestore rule diff before activation. Do not upload personal credentials or use the seed service-account file. Cloud Run uses Application Default Credentials from its own service account.
2. Create dedicated `price-collector` and `price-scheduler` service accounts in the selected Firebase/GCP project. Grant collector Firestore access (`roles/datastore.user`); grant scheduler only `roles/run.invoker` on this service. Build/deploy operators need the documented Cloud Build/Run/Artifact Registry permissions. Do not reuse the app's user identity.
3. Build from **this directory** using the Dockerfile and committed lockfile. Its Playwright image and package versions must match. The `.gcloudignore` excludes local dependencies, reports and environment files.
4. Deploy `molokheya-price-sync` with authenticated invocation only, `STORE=firestore`, timeout 1200 seconds, concurrency 1, max instances 1, 2 GiB memory, 2 CPUs and the collector service account. Never use `--allow-unauthenticated`. Do not attach a public hosting rewrite to the collector.
5. Deploy the reviewed **Firestore rules only**: `price_catalogs/current` is get-only, no client writes or enumeration; `price_sync_private/*` is denied to all clients. Existing user-data rules are unchanged.
6. Create a Scheduler HTTP job: cron **`0 */6 * * *`**, timezone **Africa/Cairo**, URI `<service-url>/refresh`, method POST, OIDC service account `price-scheduler`, OIDC audience exactly `<service-url>`, attempt deadline 1200s. The schedule is configurable; six hours is the initial interval, not a real-time guarantee. Scheduler retries should be bounded (max 2), as the persisted lease already rejects overlap.
7. Invoke one authorized run and inspect `price_sync_private/latest_run`. Confirm accepted observations, cursor, unchanged-price checks and rejected-source handling before shipping the app. Publish no freshness claim if all source checks fail.
8. Production Flutter builds omit `PRICE_SYNC_URL`; they read the dedicated Firestore snapshot. Android, iOS and web share the same button/cache code. Native binaries have not been rebuilt as part of this change.

Cloud publication is a single atomic batch with SHA-256 revision and a JSON payload below 900KB. The previous snapshot and latest run are private. No user information is included. Growing beyond this bound requires sharding before changing the cap. No unbounded history is stored.

Client refresh always requests server data, validates every row, refuses older publications, and saves a last-known-good local copy. A failed/offline refresh leaves existing prices available. No publication and no-change are distinct localized results.

References: [Playwright Docker](https://playwright.dev/docs/docker), [Cloud Run with Scheduler and OIDC](https://docs.cloud.google.com/run/docs/triggering/using-scheduler).
