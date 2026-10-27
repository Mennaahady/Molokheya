# Shelf price check

`prices_to_check.csv` lists the 88 Egyptian ingredients, the ones used by the
most dishes first, with the price the app uses today (`app_egp_per_kg`). Every
one is still `draft`: the numbers are estimates, none has been read off a shelf.

1. Open the CSV in Excel or Google Sheets (UTF-8, the Arabic names are in it).
2. From row 1 down, find the cheapest ordinary pack at a large retailer (a second
   retailer as a cross-check). No promotional prices.
3. Fill `pack_amount`, `pack_unit` (`g`, `kg`, `ml` or `l`), `pack_price_egp`,
   `store` and `date_checked` (`2026-10-27`). Leave a row empty if you did not
   find it; it stays `draft`.
4. Price what is eaten: peeled, drained, boneless. A 400 g can with 240 g
   drained is `240` `g`, not `400`.
5. `python3 tools/price_check/import_prices.py` shows what would change and flags
   moves over 40%. Add `--apply` to write `seed/seed_data/ingredients.json`.
   Rows become `reviewed`, with the store and date in `price_source`.
6. Re-seed Firestore with `seed/seed_firestore.js` afterwards.

`make_sheet.py` rebuilds the empty sheet; it overwrites the file, so do not
run it over a half-filled one.

## Price ranges from several shops

`observations.csv` holds one row per product seen on a shelf (ingredient, store,
product, pack, regular price, date; promotions go in `note`). Add rows from any
shop or market. Shops are recorded under neutral labels ("Hypermarket A",
"Butcher D"), never by name; the key stays with whoever collected the data. `python3 tools/price_check/summarize_prices.py` prints the low, median
and high per 100 g for each ingredient next to the app's price, and says
"needs more shops" below three shops. Nothing is written to the seed file; the
app does not show ranges yet.

### Loading whole shop pages

Online shop pages are read from saved pages, not fetched from here: many block
scripts and cloud machines. Two ways to get a page onto disk, both end in
`tools/price_check/pages/`:

- **By hand**: open the shop page, scroll to the bottom (click any "Load More"),
  Ctrl+S, "Webpage, HTML only". Name the file as in `live/shops.local.json`.
- **Script, on your own PC** (visible browser, slow and polite; if a human
  check appears, solve it in the window):

      cd tools/price_check/live
      cp shops.example.json shops.local.json     # then list your own pages
      npm install && npx playwright install chromium   # once
      node scrape.js            # every page in shops.local.json
      node scrape.js "shop a"   # only shops whose label/file/url contains "shop a"

  Each entry has a neutral `store` label, the page `layout` (`links`, `cards`,
  `tiles`, `amazon` or `noon`, see `parse_page.py`; leave it out and it is
  detected from the saved page), a `file`, the `url`, and optionally `scrub`:
  the shop's own brand words to drop from product titles. `shops.local.json`,
  `pages/*.html` and `node_modules` are git-ignored, so shop names, URLs and
  page copies never reach the repository.

Then, from the repo root:

    python3 tools/price_check/refresh.py            # dry run: rows found per page
    python3 tools/price_check/refresh.py --apply    # append to observations.csv and print the ranges

`refresh.py` skips pages that are missing and rows already in the CSV. One page
can be run on its own with `parse_page.py page.html "Store label" [--apply]`; it
lists the rows it matched and every product it skipped (out of stock, no
matching ingredient, ready-made or organic variant, or a pack with no weight).
Matching is by the keyword rules at the top of `parse_page.py`; add a rule to
catch more. The two marketplace layouts (`amazon`, `noon`) record the current
price, not the struck-through "List" price, and read the weight from the title
(a "6 Pack" multiplies a single pack); a listing with no price counts as out of
stock. Herbs sold as "1 pack" count as one bunch (`grams_per_unit.bunch`).

## Weekly refresh

About five minutes, on your own PC, once a week:

1. `cd tools/price_check/live && node scrape.js` saves every page in
   `shops.local.json` (solve a human check in the window if one appears).
2. `python3 tools/price_check/refresh.py --apply` adds the new prices to
   `observations.csv`. A product seen again keeps only its latest price.
3. `python3 tools/price_check/propose_prices.py` prints the proposal: per
   ingredient the median of the shops' medians, against the app's price. Look
   at every `BIG MOVE` and `WIDE SPREAD` line; a wrong match (a snack, a
   spread, a tiny pack) is fixed in the keyword rules of `parse_page.py`, and
   the bad row deleted from `observations.csv`.
4. `python3 tools/price_check/propose_prices.py --apply [--skip id ...]` writes
   `seed/seed_data/ingredients.json`. Only ingredients seen in 3+ shops within
   the last 35 days change; the rest keep their price. `--min-shops 2` also accepts
   ingredients seen in only two shops (the source then reads `..._2_shops`).
5. Commit, then `node seed/seed_firestore.js` to publish the new prices.

Nothing in steps 1-4 touches Firestore, and nothing changes a price without
step 4.

## Keeping prices current

Three sources, each covering a different part of the list.

1. **Staples, monthly, automatic.** `.github/workflows/wfp-prices.yml` runs
   `sync_wfp.py` on the 3rd of each month and opens a pull request if a staple
   moved. Review it, merge it, then `node seed/seed_firestore.js`. It leaves
   alone any price that came from shop shelves, and the ingredients listed in
   `WFP_SKIP`. Scheduled workflows run only from the default branch, and the
   repository setting "Allow GitHub Actions to create and approve pull requests"
   must be on. Run it by hand from the Actions tab (workflow_dispatch).
2. **Shelf prices, weekly, on your PC.** `weekly.ps1` saves the shop pages,
   adds the prices and writes `reports\proposal-<date>.txt`; it changes nothing
   in the app. It needs Node and Python installed, and a visible browser, so
   register it to run only while you are logged in (the schtasks line is in the
   script's header). A shop redesign breaks that shop's parser: its rows drop to
   zero in the `refresh.py` output.
3. **Prices reported in the app.** Reports go to the `price_reports`
   collection (create-only, see `firestore.rules`). `node seed/export_price_reports.js`
   downloads them and `ingest_reports.py` turns them into one "Community" source:
   outliers dropped, one vote per person, at least three people, and it counts
   as a single shop, so reports add to the shop data but cannot replace it.
   The app side (a "report a price" form writing these documents) is not built yet.

