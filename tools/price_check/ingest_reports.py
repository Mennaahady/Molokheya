"""Turn prices reported by app users into observation rows.

    node seed/export_price_reports.js            # writes tools/price_check/price_reports.json
    python3 tools/price_check/ingest_reports.py            # dry run
    python3 tools/price_check/ingest_reports.py --apply    # append to observations.csv

Each report is {uid, ingredient_id, store_type, pack_amount, pack_unit,
price_egp, reported_at}. Reports older than MAX_AGE_DAYS are ignored. For each
ingredient, a report further than OUTLIER from the median per 100 g is dropped,
and the ingredient needs MIN_REPORTERS different people left, so one person
cannot move a price. The people together are recorded as ONE source,
"Community", at the median of what they reported: propose_prices.py counts it
as a single shop, so reports can add to the shop data but never replace it.
"""
import argparse
import csv
import json
import statistics
from collections import defaultdict
from datetime import date, timedelta
from pathlib import Path

from parse_page import COLUMNS, OBSERVATIONS
from summarize_prices import COUNT_UNITS, INGREDIENTS, grams

REPORTS = Path(__file__).resolve().parent / "price_reports.json"
STORE = "Community"
MAX_AGE_DAYS = 35
MIN_REPORTERS = 3
OUTLIER = 2.0  # a report more than 2x above or below the median is dropped


def per_100g(report, unit_grams):
    try:
        row = {"ingredient_id": report["ingredient_id"], "pack_amount": report["pack_amount"],
               "pack_unit": report["pack_unit"]}
        return float(report["price_egp"]) / grams(row, unit_grams) * 100
    except (KeyError, ValueError, ZeroDivisionError, TypeError):
        return None


def community_rows(reports, ingredients, today):
    unit_grams = {u: {i["id"]: i["grams_per_unit"][u] for i in ingredients if u in i.get("grams_per_unit", {})}
                  for u in set(COUNT_UNITS.values())}
    known = {i["id"] for i in ingredients}
    oldest = (today - timedelta(days=MAX_AGE_DAYS)).isoformat()
    by_ing = defaultdict(list)
    for r in reports:
        if r.get("ingredient_id") not in known or str(r.get("reported_at", ""))[:10] < oldest:
            continue
        value = per_100g(r, unit_grams)
        if value and r.get("uid"):
            by_ing[r["ingredient_id"]].append((r["uid"], value))
    rows, skipped = [], []
    for ing_id, found in sorted(by_ing.items()):
        centre = statistics.median(v for _, v in found)
        kept = [(u, v) for u, v in found if centre / OUTLIER <= v <= centre * OUTLIER]
        people = {u for u, _ in kept}
        if len(people) < MIN_REPORTERS:
            skipped.append((ing_id, len(people)))
            continue
        # one vote per person: each person's median, then the median of people
        per_person = [statistics.median(v for u, v in kept if u == p) for p in people]
        rows.append({"ingredient_id": ing_id, "store": STORE, "product": f"community reports ({ing_id})",
                     "pack_amount": "100", "pack_unit": "g",
                     "price_egp": f"{statistics.median(per_person):.2f}",
                     "date_checked": today.isoformat(), "note": f"{len(people)} people"})
    return rows, skipped


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--apply", action="store_true")
    parser.add_argument("--file", type=Path, default=REPORTS)
    args = parser.parse_args()
    reports = json.loads(args.file.read_text(encoding="utf-8"))
    ingredients = json.loads(INGREDIENTS.read_text(encoding="utf-8"))
    rows, skipped = community_rows(reports, ingredients, date.today())

    for r in rows:
        print(f"{r['ingredient_id']:<18} {float(r['price_egp']):>8.2f} per 100 g   {r['note']}")
    print(f"\n{len(rows)} ingredient(s) with {MIN_REPORTERS}+ people")
    if skipped:
        print("too few people: " + ", ".join(f"{i} ({n})" for i, n in skipped))

    if args.apply and rows:
        with OBSERVATIONS.open(encoding="utf-8-sig", newline="") as f:
            have = {(r["store"], r["product"], r["date_checked"]) for r in csv.DictReader(f)}
        rows = [r for r in rows if (r["store"], r["product"], r["date_checked"]) not in have]
        with OBSERVATIONS.open("a", encoding="utf-8", newline="") as f:
            csv.DictWriter(f, fieldnames=COLUMNS, lineterminator="\n").writerows(rows)
        print(f"appended {len(rows)} row(s)")


if __name__ == "__main__":
    main()
