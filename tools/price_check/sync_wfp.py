"""Bring staple prices in line with the WFP Egypt retail food price series.

The series is the World Food Programme's monthly national average of retail
prices, published on the Humanitarian Data Exchange under CC BY-IGO
(https://data.humdata.org/dataset/wfp-food-prices-for-egypt). It is neutral:
no retailer is behind it. It covers staples only, so every ingredient not in
WFP_MAP below keeps its current price.

    python3 tools/price_check/sync_wfp.py            # dry run, prints a diff
    python3 tools/price_check/sync_wfp.py --apply    # writes the seed file
    python3 tools/price_check/sync_wfp.py --apply --skip sugar rice   # leave these alone

A price already taken from shop shelves (price_source "shelf_median_...") is
left alone: WFP is a market average and runs 20-30% below supermarket prices,
so it only fills ingredients the shelf data does not cover. WFP_SKIP lists
ingredients where WFP is known to disagree with the shops.

Rows become price_status "calculated" (derived from a source, not read off a
shelf by a person) with price_source "wfp_egypt_<YYYY-MM>". A row is skipped
when the newest WFP entry is older than MAX_AGE_DAYS, and a move of more than
40% is flagged. WFP prices are per kg as bought; for produce that is a few
percent above the price of the part that is eaten.
"""
import argparse
import csv
import io
import json
import urllib.request
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
INGREDIENTS = ROOT / "seed" / "seed_data" / "ingredients.json"
PACKAGE = "https://data.humdata.org/api/3/action/package_show?id=wfp-food-prices-for-egypt"
MARKETS = ("Cairo (national average)", "National Average")
MAX_AGE_DAYS = 400
BIG_MOVE = 0.40

# WFP is known to sit well below what shops charge for these (checked 2026-10)
WFP_SKIP = {"green_beans"}

# app ingredient id -> WFP commodity. Only close matches; oil, chicken and
# spinach are left out because the WFP commodity is a different product.
WFP_MAP = {
    "tomato": "Tomatoes",
    "onion": "Onions",
    "eggplant": "Eggplants",
    "green_beans": "Beans (green)",
    "cucumber": "Cucumbers (medium sized)",
    "rice": "Rice",
    "brown_lentils": "Lentils",
    "fava_beans_dried": "Beans (fava, dry)",
    "sugar": "Sugar",
    "flour": "Wheat flour (unpacked, 72%)",
    "pasta_macaroni": "Pasta",
    "milk": "Milk (fresh)",
    "eggs": "Eggs (medium size)",
}


def fetch_rows():
    with urllib.request.urlopen(PACKAGE, timeout=30) as r:
        resources = json.load(r)["result"]["resources"]
    url = next(x["url"] for x in resources if x["name"] == "Egypt - Food Prices")
    with urllib.request.urlopen(url, timeout=60) as r:
        text = r.read().decode("utf-8-sig")
    rows = list(csv.DictReader(io.StringIO(text)))
    return [r for r in rows if r["date"][:1].isdigit()]  # drops the HXL tag row


def latest(rows, commodity):
    for market in MARKETS:
        found = [r for r in rows if r["commodity"] == commodity and r["market"] == market
                 and r["currency"] == "EGP"]
        if found:
            return max(found, key=lambda r: r["date"])
    return None


def per_100g(row, ingredient):
    price, unit = float(row["price"]), row["unit"].strip().upper()
    if unit == "KG":
        return price / 10
    if unit == "1 PIECE":
        grams = ingredient["grams_per_unit"]["piece"]
        return price / grams * 100
    raise ValueError(f"{ingredient['id']}: unit {unit!r} not handled")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--apply", action="store_true")
    parser.add_argument("--skip", nargs="*", default=[], metavar="ID", help="ingredient ids to leave alone")
    args = parser.parse_args()

    ingredients = json.loads(INGREDIENTS.read_text(encoding="utf-8"))
    by_id = {i["id"]: i for i in ingredients}
    rows = fetch_rows()
    today = date.today()

    changed = 0
    for ing_id, commodity in WFP_MAP.items():
        if ing_id in args.skip or ing_id in WFP_SKIP:
            print(f"{ing_id:<18} skipped")
            continue
        if by_id[ing_id].get("price_source", "").startswith("shelf_median"):
            print(f"{ing_id:<18} has a shelf price, kept")
            continue
        ing, row = by_id[ing_id], latest(rows, commodity)
        if row is None:
            print(f"{ing_id:<18} no WFP series for {commodity!r}, kept")
            continue
        age = (today - date.fromisoformat(row["date"])).days
        if age > MAX_AGE_DAYS:
            print(f"{ing_id:<18} newest WFP entry is {row['date']} ({age} days), kept")
            continue
        old, new = ing["price_egp_per_100g"], round(per_100g(row, ing), 2)
        if old == new and ing.get("price_source") == f"wfp_egypt_{row['date'][:7]}":
            print(f"{ing_id:<18} unchanged ({new:.2f}, {row['date'][:7]})")
            continue
        move = (new - old) / old
        flag = "  BIG MOVE" if abs(move) > BIG_MOVE else ""
        print(f"{ing_id:<18} {old:>6.2f} -> {new:>6.2f} per 100 g ({move:+.0%})  "
              f"{row['date'][:7]}{flag}")
        ing["price_egp_per_100g"] = new
        ing["price_source"] = f"wfp_egypt_{row['date'][:7]}"
        ing["price_status"] = "calculated"
        ing["price_reviewed_date"] = today.isoformat()
        changed += 1

    print(f"{changed} price(s) {'written' if args.apply else 'found (dry run)'}")
    if args.apply and changed:
        INGREDIENTS.write_text(
            json.dumps(ingredients, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
        )


if __name__ == "__main__":
    main()
