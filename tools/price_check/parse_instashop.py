"""Read a saved InstaShop shop page and list its products with pack and price.

InstaShop blocks scripts and headless browsers (Cloudflare), so the page is
saved by hand: open the shop in a browser, scroll to the bottom so every
section has loaded, then save the page as HTML (Ctrl+S). This script reads
that file; it does not touch the network.

    python3 tools/price_check/parse_instashop.py shop.html "InstaShop (Yehia Fruits)"
    python3 tools/price_check/parse_instashop.py shop.html "InstaShop (Yehia Fruits)" --apply

Without --apply it prints what it found: matched rows, then the products it
could not match to an ingredient. With --apply the matched rows are appended
to observations.csv. Out-of-stock products are skipped, and the regular price
is used when there is a discount (the discounted price goes in `note`).
"""
import argparse
import csv
import html
import json
import re
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
INGREDIENTS = ROOT / "seed" / "seed_data" / "ingredients.json"
OBSERVATIONS = Path(__file__).resolve().parent / "observations.csv"
COLUMNS = ["ingredient_id", "store", "product", "pack_amount", "pack_unit",
           "price_egp", "date_checked", "note"]

# (words that must all appear in the lowercase title, ingredient id, words that rule it out)
RULES = [
    (("beef", "cubes"), "beef_cubes", ("shawarma", "strips")),
    (("beef", "chuck", "cubes"), "beef_cubes", ()),
    (("minced", "beef"), "ground_beef", ()),
    (("beef", "liver"), "beef_liver", ("heart",)),
    (("chicken", "breast"), "chicken_breast", ("bone-in", "cubes", "shawarma")),
    (("whole", "chicken"), "chicken_whole", ("marinated", "boneless", "liver")),
    (("pigeon",), "pigeon", ()),
    (("rabbit",), "rabbit_meat", ()),
    (("tomato",), "tomato", ("paste", "sauce", "cherry")),
    (("potato",), "potato", ("sweet", "chips")),
    (("onion",), "onion", ("spring", "green")),
    (("garlic",), "garlic", ()),
    (("carrot",), "carrot", ()),
    (("cucumber",), "cucumber", ()),
    (("eggplant",), "eggplant", ()),
    (("zucchini",), "zucchini", ()),
    (("lemon",), "lemon", ()),
    (("parsley",), "parsley", ()),
    (("dill",), "dill", ()),
    (("coriander",), "coriander_fresh", ()),
    (("okra",), "okra", ()),
    (("cabbage",), "cabbage", ()),
    (("lettuce",), "lettuce", ()),
    (("turnip",), "turnip", ()),
    (("spinach",), "spinach", ()),
    (("molokhia",), "molokhia_leaves", ()),
    (("green", "pepper"), "green_pepper", ()),
    (("capsicums", "green"), "green_pepper", ()),
    (("marrows",), "zucchini", ()),
    (("bell", "pepper"), "green_pepper", ()),
    (("green", "beans"), "green_beans", ()),
    (("peas",), "green_peas", ()),
    (("colocasia",), "taro", ()),
    (("taro",), "taro", ()),
]


def pack(text):
    """'500 gr' -> (500.0, 'g'); '2 pcs' -> (2.0, 'piece'); None if not a weight/count."""
    m = re.match(r"\s*([\d.]+)\s*(kg|gr|g|l|ml|pcs|pc|piece|pieces)\b", text.lower())
    if not m:
        return None
    amount, unit = float(m.group(1)), m.group(2)
    unit = {"gr": "g", "pcs": "piece", "pc": "piece", "pieces": "piece"}.get(unit, unit)
    return amount, unit


def products(page):
    """Yield one dict per product card, once per product id, in page order."""
    seen = set()
    for card in page.split('<div _ngcontent-ng-c3102476179="" class="product mb-4')[1:]:
        pid = re.search(r'href="/product/([^"]+)"', card)
        title = re.search(r'class="product-title">\s*(.*?)\s*</div>', card, re.S)
        size = re.search(r'class="product-packaging-string">\s*(.*?)\s*</div>', card, re.S)
        if not (pid and title) or pid.group(1) in seen:
            continue
        seen.add(pid.group(1))
        nums = re.findall(r'<span _ngcontent-ng-c3102476179=""[^>]*>\s*([\d.]+)\s*</span>', card)
        discounted = "discount-container" in card
        regular = re.search(r'class="price-txt[^"]*">.*?(?:<span[^>]*>\s*([\d.]+)\s*</span>)', card, re.S)
        sale = re.search(r'class="discount-price">.*?([\d.]+)\s*<', card.split("discount-container")[-1], re.S) if discounted else None
        yield {
            "id": pid.group(1),
            "title": html.unescape(re.sub(r"\s+", " ", title.group(1))),
            "size": html.unescape(size.group(1)) if size else "",
            "price": float(regular.group(1)) if regular else (float(nums[0]) if nums else None),
            "sale": float(sale.group(1)) if sale else None,
            "out_of_stock": 'class="oos"' in card,
        }


HERBS = ("parsley", "dill", "coriander_fresh")


def ingredient_for(title):
    low = title.lower()
    for need, ing_id, rule_out in RULES:
        if all(w in low for w in need) and not any(w in low for w in rule_out):
            return ing_id
    return None


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("page", type=Path)
    parser.add_argument("store")
    parser.add_argument("--apply", action="store_true")
    parser.add_argument("--date", default=date.today().isoformat())
    args = parser.parse_args()

    by_id = {i["id"]: i for i in json.loads(INGREDIENTS.read_text(encoding="utf-8"))}
    valid = set(by_id)
    rows, skipped = [], []
    for p in products(args.page.read_text(encoding="utf-8")):
        ing_id, size = ingredient_for(p["title"]), pack(p["size"])
        note = ""
        grams_per_unit = by_id.get(ing_id, {}).get("grams_per_unit", {})
        if ing_id in HERBS and re.match(r"\s*1 pack\b", p["size"].lower()) and "bunch" in grams_per_unit:
            size, note = (1.0, "bunch"), "pack weight not stated, counted as 1 bunch"
        elif size and size[1] == "piece" and "piece" not in grams_per_unit:
            size = None  # a count with no known piece weight cannot be turned into grams
        if p["out_of_stock"]:
            skipped.append((p, "out of stock"))
        elif ing_id is None:
            skipped.append((p, "no matching ingredient"))
        elif ing_id not in valid:
            skipped.append((p, f"{ing_id} not in ingredients.json"))
        elif size is None or p["price"] is None:
            skipped.append((p, f"no usable pack {p['size']!r}"))
        else:
            if p["sale"]:
                note = "; ".join(filter(None, [note, f"promo {p['sale']:g}"]))
            for word in ("peeled", "low fat", "frozen"):
                if word in p["title"].lower():
                    note = "; ".join(filter(None, [note, word]))
            if size[1] == "g" and size[0] >= 3000:
                note = "; ".join(filter(None, [note, "bulk pack"]))
            rows.append({"ingredient_id": ing_id, "store": args.store, "product": p["title"],
                         "pack_amount": f"{size[0]:g}", "pack_unit": size[1],
                         "price_egp": f"{p['price']:g}", "date_checked": args.date, "note": note})

    for r in rows:
        print(f"{r['ingredient_id']:<16} {r['pack_amount']:>6} {r['pack_unit']:<5} {r['price_egp']:>8}  {r['product']}  {r['note']}")
    print(f"\n{len(rows)} row(s) matched, {len(skipped)} skipped")
    for p, why in skipped:
        print(f"  skipped ({why}): {p['title']} | {p['size']} | {p['price']}")

    if args.apply and rows:
        with OBSERVATIONS.open("a", encoding="utf-8", newline="") as f:
            csv.DictWriter(f, fieldnames=COLUMNS, lineterminator="\n").writerows(rows)
        print(f"appended {len(rows)} row(s) to {OBSERVATIONS.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
