# Price refresh: implemented locally

The bilingual **Refresh prices / تحديث الأسعار** button is inside each meal's ingredient-price section and open comparison sheet. Results remain visible inline above the sheet rather than behind it. Dates and locations remain internal; no pills, dropdown or comparison introduction have been restored.

`price-sync/` is a separate Node/Playwright collector. It checks curated public URLs, exact brand/product/pack identity, visible EGP prices and enabled buy actions. Changed packs, ambiguous prices, anomalous changes, blocked pages and unavailable listings retain the old price and timestamp. Reports and previous accepted publication are internal. Isolated contexts never use shopper cookies, login or addresses.

Each pass has an 18-minute budget, expiring overlap lease and persisted cursor. The local preview process is configured for six-hour intervals while the computer/process runs. Flutter fetches the latest accepted publication on refresh and validates/caches it, with a bundled offline fallback and protection against older publications. The button does not launch a scrape per shopper.

Production design: private Cloud Run service invoked by Cloud Scheduler with OIDC; Admin SDK publishes `price_catalogs/current`. Client rules permit only get on that document and deny all client writes/private diagnostics. Dockerfile, lockfile, rules and activation instructions are prepared in `price-sync/README.md`. **No cloud deployment, live Firestore write, push or publication has occurred.** Hosted scheduling still requires explicit deployment authorization.

Verification: 18 focused Flutter tests and 11 Node collector tests passed. Targeted Flutter analysis clean; release web preview built with `--dart-define=PRICE_SYNC_URL=http://localhost:8770`. First local batch rechecked eight listings successfully, with no changed prices. Six-store smoke check accepted BaladyFarms, Zadna, Spinneys and Talabat. Gourmet returned HTTP 405 and Carrefour a transport error; their saved prices/timestamps remain unchanged. Do not claim all 586 rows were rechecked. No anti-bot bypass is implemented.

Native device builds, actual reset-email receipt, cloud IAM/Scheduler and live Firestore rules remain unexercised. Previous bilingual recovery, splash and comparison scroll fixes are preserved.
