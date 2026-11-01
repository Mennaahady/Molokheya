# Ingredient brand prices

## Current implementation

The build 24 worktree at `C:/Users/menna.adel/.codex/worktrees/latest-app-preview/Molokheya` is the active source. Each recipe has ingredient price comparisons, including substitutions and World Kitchens. All tiers can use them.

The bundled `app/assets/data/brand_prices.json` contains **586 observations for all 109 ingredient IDs**, collected on 31 October 2026. **140 brand names** and all six source names have Arabic presentation. Sources are Carrefour Egypt, Spinneys Egypt, BaladyFarms, Gourmet Egypt, Zadna, and El Horya through Talabat. Original source observations and excluded records are retained in `docs/research/2026-10-31-brand-prices/`.

## Latest user-approved presentation

- English and Arabic/RTL. Brand and price are separate lines; no English brand names mixed into Arabic price sentences.
- Full-width cards with 16px separation and 18px padding.
- Priced quantities use grams or millilitres below one kg/litre. Unit prices preserve cents and use localized wording instead of a bidirectional slash expression.
- Product types are plain headings. No dropdown.
- No ranking, recommendation, promotion or status pills. No recommendation explanation or introductory comparison paragraph.
- No visible observation date, delivery location, or retailer attribution on the brand card. These remain internal provenance.
- View stores opens sources for the selected brand, product type and priced quantity. Actual store names appear in this sheet and link to the observed product/menu.
- An outdated reference price can have a plain-text recheck caption. No made-up freshness, brand, stock or quality claims.

## Data and calculation

Keep product types separate: pasta shapes, oil types, egg colors, frozen/fresh forms, okra grades, and dairy/vegetable fats. Unit price is pack price divided by total priced quantity. A variable-weight listing uses its displayed price increment, not a kg mentioned elsewhere in the title. Canned quantities are labeled as can weight, not assumed drained yield. Whole rabbit is priced per animal with its approximate range; pigeon is priced per two birds, with per-piece arithmetic.

One representative observation is shown per brand and product type. Eligible observations precede stale/uncertain offers, then sort by unit price and brand. Regular observations age out after seven days. Promotions require an explicit recorded countdown. The open sheet re-evaluates freshness every minute. Original ingredient estimates are an explicitly labeled fallback for future missing items; none of the current 109 ingredients requires it.

Retail pack observations do not overwrite nutrition or recipe cost estimates. Delivery, final weighed quantity, checkout discounts and current stock can differ. View stores asks users to confirm the final price and availability. No affiliate relationships or paid ordering are introduced.

## Import and refresh

The bundled snapshot is the offline fallback. A local scheduled collector and remote refresh button are implemented; production activation remains pending. Rebuild from saved evidence:

```powershell
python docs/research/2026-10-31-brand-prices/expand_catalog.py C:/Users/menna.adel/.codex/worktrees/latest-app-preview/Molokheya
```

`completion_observations.json` supplies the six final ingredients. The importer preserves Arabic brand/source maps. Do not change observation dates without revisiting the listings. Keep ambiguous weights and incompatible products out of comparisons. Retain excluded records for review.

Links must be HTTPS on the explicit source-host allowlist, without credentials or fragments. Query strings are rejected except Talabat's one numeric `aid` delivery-menu selector. This is a functional location parameter, not an affiliate code.

Refresh prices / تحديث الأسعار is implemented in the meal section and open comparison. It fetches a real published catalog and preserves saved prices on failure. Local scheduling is implemented; production activation is not deployed. See PRICE_REFRESH_DESIGN.md and price-sync/README.md.

## Verification

The four Flutter suites contain 18 checks, with 11 additional Node collector checks, covering full ingredient coverage, bilingual labels, arithmetic, URL validation, expiry, recovery feedback and the requested card layout. They use a fake recovery backend and do not send email. Native device builds and real email receipt have not been exercised. No live seed, push, deployment or store publication has occurred.
