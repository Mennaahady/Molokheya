"""Parse every page saved by live/scrape.js and add today's prices to observations.csv.

    python3 tools/price_check/refresh.py            # dry run: counts per shop
    python3 tools/price_check/refresh.py --apply    # append rows, then print the range summary

The pages (tools/price_check/pages/*.html) and the list of shops
(live/shops.local.json) are the ones scrape.js uses. A shop whose page is missing is
reported and skipped. Rows already recorded for the same store and date are not
added twice; the summary counts each product once, at its latest date.
"""
import argparse
import csv
import json
import re
import subprocess
import sys
from datetime import date
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import parse_page  # noqa: E402


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--apply", action="store_true")
    parser.add_argument("--date", default=date.today().isoformat())
    args = parser.parse_args()

    ingredients = {i["id"]: i for i in json.loads(parse_page.INGREDIENTS.read_text(encoding="utf-8"))}
    with parse_page.OBSERVATIONS.open(encoding="utf-8-sig", newline="") as f:
        known = {(r["store"], r["product"], r["date_checked"]) for r in csv.DictReader(f)}

    new_rows = []
    config = HERE / "live" / "shops.local.json"
    if not config.exists():
        raise SystemExit("live/shops.local.json is missing: copy live/shops.example.json and fill in your own shops")
    for shop in json.loads(config.read_text(encoding="utf-8")):
        page_file = HERE / "pages" / shop["file"]
        if not page_file.exists():
            print(f"{shop['store']:<36} {shop['file']}: not saved yet, skipped")
            continue
        text = page_file.read_text(encoding="utf-8")
        site = shop.get("layout") or parse_page.detect_site(text)
        matched = unmatched = 0
        for row in parse_page.rows_from_page(text, site, shop["store"], args.date, ingredients):
            if row is not None:
                for word in shop.get("scrub", []):  # a shop's own brand name is not kept in the data
                    row["product"] = re.sub(rf"(?i)\b{re.escape(word)}\b\s*", "", row["product"]).strip()
            if row is None:
                unmatched += 1
            elif (row["store"], row["product"], row["date_checked"]) not in known:
                new_rows.append(row)
                known.add((row["store"], row["product"], row["date_checked"]))
                matched += 1
        print(f"{shop['store']:<36} {shop['file']}: {matched} new row(s), {unmatched} product(s) not matched")

    print(f"\n{len(new_rows)} new row(s) {'written' if args.apply else 'found (dry run)'}")
    if args.apply and new_rows:
        with parse_page.OBSERVATIONS.open("a", encoding="utf-8", newline="") as f:
            csv.DictWriter(f, fieldnames=parse_page.COLUMNS, lineterminator="\n").writerows(new_rows)
        subprocess.run([sys.executable, str(HERE / "summarize_prices.py")], check=True)


if __name__ == "__main__":
    main()
