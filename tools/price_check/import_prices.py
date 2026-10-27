"""Import a filled-in prices_to_check.csv into seed/seed_data/ingredients.json.

For each row with a pack_price_egp, the price per 100 g is worked out from the
pack (amount and unit), and the ingredient becomes price_status "reviewed"
with the store and date in price_source. Rows left empty are not touched.

    python3 tools/price_check/import_prices.py            # dry run, prints a diff
    python3 tools/price_check/import_prices.py --apply    # writes the seed file

Fill in pack_amount, pack_unit (g, kg, ml or l) and pack_price_egp from the
shelf, the cheapest ordinary pack, no promotion. Price what is eaten, as the
catalogue does: peeled, drained, boneless. A row whose new price is more than
40% away from the app's is still imported, but is listed as a big move so it
can be checked once more.
"""
import argparse
import csv
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
INGREDIENTS = ROOT / "seed" / "seed_data" / "ingredients.json"
SHEET = Path(__file__).resolve().parent / "prices_to_check.csv"

GRAMS_PER = {"g": 1.0, "kg": 1000.0}
# grams per ml, for the ingredients that are bought by volume
DENSITY = {
    "vegetable_oil": 0.92,
    "milk": 1.03,
    "vinegar": 1.01,
    "honey": 1.42,
    "rose_water": 1.0,
}
BIG_MOVE = 0.40


def grams(row):
    amount = float(row["pack_amount"])
    unit = row["pack_unit"].strip().lower()
    if unit in GRAMS_PER:
        return amount * GRAMS_PER[unit]
    if unit in ("ml", "l"):
        if row["id"] not in DENSITY:
            raise ValueError(f"{row['id']}: give the pack in g or kg, no density known")
        return amount * (1000.0 if unit == "l" else 1.0) * DENSITY[row["id"]]
    raise ValueError(f"{row['id']}: pack_unit must be g, kg, ml or l, got {unit!r}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--apply", action="store_true")
    args = parser.parse_args()

    ingredients = json.loads(INGREDIENTS.read_text(encoding="utf-8"))
    by_id = {i["id"]: i for i in ingredients}

    errors, changes = [], []
    with SHEET.open(encoding="utf-8-sig", newline="") as f:
        for row in csv.DictReader(f):
            if not row["pack_price_egp"].strip():
                continue
            ing = by_id.get(row["id"])
            if ing is None:
                errors.append(f"{row['id']}: not in ingredients.json")
                continue
            try:
                pack_grams = grams(row)
                price = float(row["pack_price_egp"])
                if pack_grams <= 0 or price <= 0:
                    raise ValueError(f"{row['id']}: amount and price must be above 0")
                if not row["store"].strip() or not row["date_checked"].strip():
                    raise ValueError(f"{row['id']}: store and date_checked are required")
            except ValueError as e:
                errors.append(str(e))
                continue
            new = round(price / pack_grams * 100, 2)
            changes.append((ing, new, row))

    if errors:
        print("Fix these rows first, nothing was written:")
        for e in errors:
            print("  " + e)
        sys.exit(1)

    for ing, new, row in changes:
        old = ing["price_egp_per_100g"]
        move = (new - old) / old
        flag = "  BIG MOVE" if abs(move) > BIG_MOVE else ""
        print(f"{ing['id']:<24} {old:>7.2f} -> {new:>7.2f} per 100 g ({move:+.0%}){flag}")
        ing["price_egp_per_100g"] = new
        ing["price_source"] = (
            f"shelf_{row['store'].strip().lower().replace(' ', '_')}_{row['date_checked'].strip()}"
        )
        ing["price_status"] = "reviewed"
        ing["price_reviewed_date"] = row["date_checked"].strip()

    print(f"{len(changes)} price(s) {'written' if args.apply else 'found (dry run)'}")
    if args.apply and changes:
        INGREDIENTS.write_text(
            json.dumps(ingredients, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
        )


if __name__ == "__main__":
    main()
