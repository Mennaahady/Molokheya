# Shelf price check

`prices_to_check.csv` lists the 88 Egyptian ingredients, the ones used by the
most dishes first, with the price the app uses today (`app_egp_per_kg`). Every
one is still `draft`: the numbers are estimates, none has been read off a shelf.

1. Open the CSV in Excel or Google Sheets (UTF-8, the Arabic names are in it).
2. From row 1 down, find the cheapest ordinary pack at Carrefour Egypt (Talabat
   as a second source). No promotional prices.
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
shop: Carrefour is in it, send more from Talabat/InstaShop, Spinneys, Kazyon, a
souk. `python3 tools/price_check/summarize_prices.py` prints the low, median
and high per 100 g for each ingredient next to the app's price, and says
"needs more shops" below three shops. Nothing is written to the seed file; the
app does not show ranges yet.

### Loading a whole InstaShop page

InstaShop (Cloudflare) and Carrefour block scripts and headless browsers, so
nothing here fetches them. Save the shop page in a browser (scroll to the
bottom first so every section is loaded, then Ctrl+S, "Webpage, HTML only"),
then:

    python3 tools/price_check/parse_instashop.py shop.html "InstaShop (Shop name)"          # dry run
    python3 tools/price_check/parse_instashop.py shop.html "InstaShop (Shop name)" --apply  # append rows

It lists the rows it matched and every product it skipped (out of stock, no
matching ingredient, or a pack with no weight such as "1 pack"). Matching is
by the keyword rules at the top of the script; add a rule to catch more.
Herbs sold as "1 pack" are counted as one bunch (`grams_per_unit.bunch`).
