"""Summarise shelf-price observations into a price range per ingredient.

Reads tools/price_check/observations.csv, one row per product seen on a shelf
(ingredient_id, store, product, pack_amount, pack_unit, price_egp,
date_checked, note), and prints for each ingredient the lowest, median and
highest price per 100 g next to the one the app uses today. Nothing is
written to the seed file: the app does not show ranges yet.

    python3 tools/price_check/summarize_prices.py

Enter the regular price, not a promotion (put the promotion in `note`). A pack
counted in pieces (eggs) or bunches (herbs) uses the ingredient's grams_per_unit weight. The
"stores" column is how many different shops the range rests on: with fewer
than three it is a first look, not a range to publish.
"""
import csv
import json
import statistics
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
INGREDIENTS = ROOT / "seed" / "seed_data" / "ingredients.json"
OBSERVATIONS = Path(__file__).resolve().parent / "observations.csv"

TO_GRAMS = {"g": 1.0, "kg": 1000.0}
# grams per ml, for the ingredients that are bought by volume
DENSITY = {"vegetable_oil": 0.92, "milk": 1.03, "vinegar": 1.01, "honey": 1.42, "rose_water": 1.0}
# pack units counted in whole items, weighed with the ingredient's grams_per_unit
COUNT_UNITS = {"piece": "piece", "pieces": "piece", "bunch": "bunch"}
MIN_STORES = 3


def grams(row, unit_grams):
    amount, unit = float(row["pack_amount"]), row["pack_unit"].strip().lower()
    if unit in TO_GRAMS:
        return amount * TO_GRAMS[unit]
    if unit in COUNT_UNITS and row["ingredient_id"] in unit_grams.get(COUNT_UNITS[unit], {}):
        return amount * unit_grams[COUNT_UNITS[unit]][row["ingredient_id"]]
    if unit in ("ml", "l") and row["ingredient_id"] in DENSITY:
        return amount * (1000.0 if unit == "l" else 1.0) * DENSITY[row["ingredient_id"]]
    raise ValueError(f"{row['ingredient_id']}: cannot turn {row['pack_amount']} {unit} into grams")


def load_observations():
    """Every observation as (row, EGP per 100 g), the latest one per (store, product)."""
    ingredients = json.loads(INGREDIENTS.read_text(encoding="utf-8"))
    app = {i["id"]: i["price_egp_per_100g"] for i in ingredients}
    unit_grams = {u: {i["id"]: i["grams_per_unit"][u] for i in ingredients if u in i.get("grams_per_unit", {})}
                  for u in set(COUNT_UNITS.values())}
    with OBSERVATIONS.open(encoding="utf-8-sig", newline="") as f:
        rows = list(csv.DictReader(f))
    # a product seen on several dates counts once, at its latest price
    latest = {}
    for row in rows:
        key = (row["store"].strip(), row["product"].strip())
        if key not in latest or row["date_checked"] >= latest[key]["date_checked"]:
            latest[key] = row
    for row in latest.values():
        if row["ingredient_id"] not in app:
            raise SystemExit(f"unknown ingredient_id {row['ingredient_id']!r}")
    return app, [(row, float(row["price_egp"]) / grams(row, unit_grams) * 100) for row in latest.values()]


def main():
    app, observed = load_observations()
    per100, stores = defaultdict(list), defaultdict(set)
    for row, value in observed:
        per100[row["ingredient_id"]].append(value)
        stores[row["ingredient_id"]].add(row["store"].strip())

    print(f"{'ingredient':<16} {'n':>3} {'stores':>6} {'low':>7} {'median':>7} {'high':>7} {'app':>7}  EGP per 100 g")
    for ing_id in sorted(per100):
        v = per100[ing_id]
        flag = "" if len(stores[ing_id]) >= MIN_STORES else "  needs more shops"
        print(f"{ing_id:<16} {len(v):>3} {len(stores[ing_id]):>6} {min(v):>7.2f} "
              f"{statistics.median(v):>7.2f} {max(v):>7.2f} {app[ing_id]:>7.2f}{flag}")


if __name__ == "__main__":
    main()
