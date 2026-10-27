"""Build the shelf-price worksheet for the Egyptian ingredient catalogue.

Writes tools/price_check/prices_to_check.csv: one row per ingredient, the ones
used by the most dishes first, with the price the app uses today and empty
columns to fill in from a supermarket shelf. import_prices.py reads the filled
file back.

    python3 tools/price_check/make_sheet.py
"""
import csv
import json
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
INGREDIENTS = ROOT / "seed" / "seed_data" / "ingredients.json"
MEALS = ROOT / "seed" / "seed_data" / "meals.json"
OUT = Path(__file__).resolve().parent / "prices_to_check.csv"

COLUMNS = [
    "priority", "id", "name_ar", "name_en", "category", "used_in_dishes",
    "app_egp_per_kg", "pack_amount", "pack_unit", "pack_price_egp", "store",
    "date_checked", "note",
]


def main():
    ingredients = json.loads(INGREDIENTS.read_text(encoding="utf-8"))
    meals = json.loads(MEALS.read_text(encoding="utf-8"))

    uses = Counter()
    for meal in meals:
        for ingredient_id in {i["ingredient_id"] for i in meal["ingredients"]}:
            uses[ingredient_id] += 1

    ordered = sorted(ingredients, key=lambda i: (-uses[i["id"]], i["id"]))
    with OUT.open("w", encoding="utf-8-sig", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=COLUMNS)
        writer.writeheader()
        for rank, ing in enumerate(ordered, start=1):
            writer.writerow({
                "priority": rank,
                "id": ing["id"],
                "name_ar": ing["name_ar"],
                "name_en": ing["name_en"],
                "category": ing["category"],
                "used_in_dishes": uses[ing["id"]],
                "app_egp_per_kg": round(ing["price_egp_per_100g"] * 10, 2),
            })
    print(f"wrote {len(ordered)} rows to {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
