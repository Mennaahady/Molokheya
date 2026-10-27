"""Read a saved online-shop page and list its products with pack and price.

The pages are saved to disk first (by hand with Ctrl+S, or by live/scrape.js),
so this script never touches the network.

    python3 tools/price_check/parse_page.py shop.html "Greengrocer C"
    python3 tools/price_check/parse_page.py shop.html "Greengrocer C" --apply

Without --apply it prints what it found: matched rows, then the products it
could not match to an ingredient. With --apply the matched rows are appended
to observations.csv (a product already recorded for that store on that date is
not added twice). Out-of-stock products are skipped, and the regular price is
used when there is a discount (the discounted price goes in `note`). The page layout
(tiles, links or cards) is detected from its markup.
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
    (("beef", "cubes"), "beef_cubes", ("shawarma", "strips", "stock", "bouillon", "knorr", "maggi")),
    (("beef", "chuck", "cubes"), "beef_cubes", ()),
    (("minced", "beef"), "ground_beef", ()),
    (("beef", "liver"), "beef_liver", ("heart",)),
    (("chicken", "breast"), "chicken_breast", ("bone-in", "cubes", "shawarma")),
    (("whole", "chicken"), "chicken_whole", ("marinated", "boneless", "liver")),
    (("pigeon",), "pigeon", ()),
    (("tilapia",), "white_fish", ()),
    (("rabbit",), "rabbit_meat", ()),
    (("tomato",), "tomato", ("paste", "sauce", "cherry")),
    (("potato",), "potato", ("sweet", "chips", "seasoning", "wedges", "fries", "mashed", "snack", "spices")),
    (("onion",), "onion", ("spring", "green")),
    (("garlic",), "garlic", ("minced", "paste", "powder", "granules", "sauce", "pickle")),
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
    (("green", "pepper"), "green_pepper", ("chili", "chilli")),
    (("capsicums", "green"), "green_pepper", ()),
    (("green", "capsicum"), "green_pepper", ("chili", "chilli", "red", "yellow")),
    (("marrows",), "zucchini", ()),
    (("bell", "pepper"), "green_pepper", ("red", "yellow", "orange")),
    (("green", "beans"), "green_beans", ()),
    (("peas",), "green_peas", ()),
    (("colocasia",), "taro", ()),
    (("taro",), "taro", ()),
    # pantry and dairy
    (("rice",), "rice", ("basmati", "parboiled", "brown", "wild", "sushi", "noodle", "cake", "flour", "pudding", "milk", "cracker", "crispy", "krispies", "jasmine", "sauce", "spread", "biscuit", "choco")),
    (("macaroni",), "pasta_macaroni", ("cheese",)),
    (("spaghetti",), "pasta_macaroni", ("sauce",)),
    (("pasta",), "pasta_macaroni", ("sauce", "fresh", "instant", "tomato")),
    (("vermicelli",), "vermicelli", ("rice", "glass", "soup")),
    (("flour",), "flour", ("corn", "rice", "chickpea", "almond", "coconut", "self", "oat", "gluten", "pancake")),
    (("sugar",), "sugar", ("icing", "brown", "free", "vanilla", "cane", "cookie", "biscuit", "syrup", "candy", "cereal", "coffee", "powder", "cube", "sweet", "spread", "peanut", "no added", "sachet")),
    (("salt",), "salt", ("unsalted", "himalayan", "scrub", "bath", "garlic", "celery", "sea", "pepper", "vinegar", "biscuit", "crackers", "peanut", "nuts", "chips", "dishwasher", "corn", "flavor", "seeds", "roasted")),
    (("vinegar",), "vinegar", ("sauce", "chips", "apple", "cider")),
    (("honey",), "honey", ("cereal", "mustard", "bar", "biscuit", "cake", "flakes", "wheat", "sauce", "stroopwafel", "ginseng", "black")),
    (("baking", "powder"), "baking_powder", ()),
    (("yeast",), "yeast", ("extract", "nutritional")),
    (("tomato", "paste"), "tomato_paste", ()),
    (("sunflower", "oil"), "vegetable_oil", ()),
    (("corn", "oil"), "vegetable_oil", ()),
    (("vegetable", "oil"), "vegetable_oil", ()),
    (("ghee",), "ghee_samna", ("vegetable",)),
    (("tahini",), "tahini", ("halawa", "halva", "sauce")),
    (("full", "fat", "milk"), "milk", ("powder", "flavou", "condensed", "evaporated", "coconut", "chocolate", "strawberry", "banana", "cream cheese")),
    (("full", "cream", "milk"), "milk", ("powder", "flavou", "condensed", "evaporated", "coconut", "chocolate", "strawberry", "banana", "cream cheese")),
    (("eggs",), "eggs", ("quail", "chocolate", "egg noodle")),
    (("butter",), "butter", ("peanut", "cocoa", "almond", "shea", "body", "nut", "biscuit", "cookie", "popcorn", "milk", "chicken")),
    (("natural", "yogurt"), "yogurt", ("drink",)),
    (("natural", "yoghurt"), "yogurt", ("drink",)),
    (("baramily",), "white_cheese", ()),
    (("istamboly",), "white_cheese", ()),
    (("feta",), "white_cheese", ("pasta", "salad")),
    (("romy",), "cheese_roumy", ("batarekh",)),
    (("roumy",), "cheese_roumy", ("batarekh",)),
]


UNITS = {"kg": "kg", "kilo": "kg", "kilos": "kg", "kilogram": "kg", "g": "g", "gm": "g", "gr": "g", "gram": "g", "grams": "g", "l": "l", "litre": "l", "liter": "l",
         "ml": "ml", "pcs": "piece", "pc": "piece", "piece": "piece", "pieces": "piece"}
UNIT_RE = "|".join(sorted(UNITS, key=len, reverse=True))


def pack(text, anywhere=False):
    """'500 gr' -> (500.0, 'g'); '2 pcs' -> (2.0, 'piece'); '105 gram x 12' -> (1260.0, 'g'); None if no weight or count.

    With anywhere=True the pack may sit anywhere in the text (a product title); the last one wins."""
    low = text.lower().replace("×", "x")
    m = re.search(rf"(\d+(?:\.\d+)?)\s*({UNIT_RE})\b\s*(?:x|-\s*(?=\d+\s*count))\s*(\d+)\b", low)
    if m:
        return float(m.group(1)) * int(m.group(3)), UNITS[m.group(2)]
    m = re.search(rf"\b(\d+)\s*x\s*(\d+(?:\.\d+)?)\s*({UNIT_RE})\b", low)
    if m:
        return float(m.group(2)) * int(m.group(1)), UNITS[m.group(3)]
    found = list(re.finditer(rf"(?<![\d.])(?<!\d-)(\d+(?:\.\d+)?)\s*({UNIT_RE})\b", low)) if anywhere else \
        [m for m in [re.match(rf"\s*(\d+(?:\.\d+)?)\s*({UNIT_RE})\b", low)] if m]
    return (float(found[-1].group(1)), UNITS[found[-1].group(2)]) if found else None


def tiles_products(page):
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


def links_products(page):
    """Link layout: a /p/<id> link around the title, then the price, an optional struck-through
    regular price, then the pack size."""
    links = list(re.finditer(r'<a [^>]*href="[^"]*/p/(\d+)[^"]*"[^>]*><span [^>]*>([^<]+)</span></a>', page))
    seen = set()
    for n, m in enumerate(links):
        if m.group(1) in seen:
            continue
        seen.add(m.group(1))
        end = links[n + 1].start() if n + 1 < len(links) else m.end() + 4000
        seg = page[m.end():min(end, m.end() + 4000)]
        prices = re.search(r">EGP</span><span [^>]*>\s*([\d,.]+)\s*</span>(?:<div [^>]*line-through[^>]*>\s*([\d,.]+)\s*</div>)?", seg)
        size = re.search(r'<span class="font-medium"><span class="">([^<]*)</span>', seg)
        if not prices:
            continue
        now = float(prices.group(1).replace(",", ""))
        was = float(prices.group(2).replace(",", "")) if prices.group(2) else None
        yield {
            "id": m.group(1),
            "title": html.unescape(re.sub(r"\s+", " ", m.group(2))).strip(),
            "size": html.unescape(size.group(1)).strip() if size else "",
            "price": was or now,
            "sale": now if was else None,
            "out_of_stock": bool(re.search(r"(?i)out of stock", seg)),
        }


def cards_products(page):
    """Card layout (article.ProductCard): the name, then the price. A weighed item shows its price "/ 0.5 Kg"; others are priced
    per the pack named in the title ("Coriander - 100G"). A "By Weight" item with no unit is skipped."""
    seen = set()
    for card in page.split("<article")[1:]:
        name = re.search(r'productCard_name"[^>]*>\s*(.*?)\s*</p>', card, re.S)
        href = re.search(r'<a [^>]*href="(/en/[^"]+)"', card)
        now = re.search(r'<span [^>]*class="font-bold">\s*([\d.,]+)\s*EGP</span>\s*(?:/\s*([\d.]+)\s*Kg)?', card)
        if not (name and now) or (href and href.group(1) in seen):
            continue
        seen.add(href.group(1) if href else name.group(1))
        was = re.search(r'PriceBefore[^>]*>\s*([\d.,]+)\s*EGP', card)
        title = html.unescape(re.sub(r"\s+", " ", name.group(1)))
        per = float(now.group(2)) if now.group(2) else None
        yield {
            "id": href.group(1) if href else title,
            "title": title,
            "size": f"{per:g} kg" if per else "",
            "price": float((was or now).group(1).replace(",", "")) if was else float(now.group(1).replace(",", "")),
            "sale": float(now.group(1).replace(",", "")) if was else None,
            "out_of_stock": bool(re.search(r"(?i)out of stock", card)),
        }


def amazon_products(page):
    """Marketplace search results (div[data-asin] cards): the h2 title, then the current price. Amazon's
    "List:" price is often inflated, so the current price is used. A "6 Pack" or "Pack of 6" multiplies a single
    pack in the title. A card with no price (unavailable) is marked out of stock."""
    seen = set()
    for card in re.split(r'(?=<div role="listitem" data-asin=)', page)[1:]:
        asin = re.search(r'data-asin="(\w+)"', card)
        head = re.search(r"<h2[^>]*>(.*?)</h2>", card, re.S)
        if not (asin and head) or asin.group(1) in seen:
            continue
        seen.add(asin.group(1))
        title = html.unescape(re.sub(r"\s+", " ", re.sub(r"<[^>]+>", "", head.group(1)))).strip()
        now = re.search(r'<span class="a-price"[^>]*><span class="a-offscreen">EGP(?:\xa0|&nbsp;|\s)+([\d.,]+)<', card)
        times = re.search(r"(\d+)\s*-?\s*pack\b|pack of (\d+)", title.lower())
        count = int(times.group(1) or times.group(2)) if times else 1
        size = pack(title, anywhere=True)
        yield {
            "id": asin.group(1),
            "title": title,
            "size": f"{size[0] * count:g} {size[1]}" if size and count > 1 and size[1] != "piece" else "",
            "price": float(now.group(1).replace(",", "")) if now else None,
            "sale": None,
            "out_of_stock": now is None,
        }


def noon_products(page):
    """Marketplace grid (div[data-qa=plp-product-box]): the title attribute, then the selling price. The struck-through
    old price is ignored; the pack is read from the title."""
    seen = set()
    for card in page.split('data-qa="plp-product-box"')[1:]:
        href = re.search(r'href="(/egypt-en/[^"?]+)', card)
        name = re.search(r'data-qa="plp-product-box-name"[^>]*title="([^"]*)"', card)
        now = re.search(r'_amount_\w+">([\d.,]+)<', card)
        if not (href and name) or href.group(1) in seen:
            continue
        seen.add(href.group(1))
        yield {
            "id": href.group(1),
            "title": html.unescape(re.sub(r"\s+", " ", name.group(1))).strip(),
            "size": "",
            "price": float(now.group(1).replace(",", "")) if now else None,
            "sale": None,
            "out_of_stock": now is None,
        }


def products(page, site):
    return {"links": links_products, "cards": cards_products, "amazon": amazon_products,
            "noon": noon_products}.get(site, tiles_products)(page)


def detect_site(page):
    """Which page layout this is: "amazon", "noon", "cards", "links" or "tiles"."""
    if 'data-component-type="s-search-result"' in page:
        return "amazon"
    if 'data-qa="plp-product-box"' in page:
        return "noon"
    if "productCard_name" in page:
        return "cards"
    if 'class="product-title' in page or "<app-product" in page:
        return "tiles"
    return "links" if re.search(r'href="[^"]*/p/[^"]+"', page) else "tiles"


# pre-cut or ready-to-cook packs cost far more per gram than the raw ingredient
NOT_RAW = ("organic", "prepared", "ready ", "ready-", "ready to")


def ingredient_for(title):
    low = title.lower()
    if any(w in low for w in NOT_RAW):
        return None
    for need, ing_id, rule_out in RULES:
        if all(w in low for w in need) and not any(w in low for w in rule_out):
            return ing_id
    return None


def classify(p, store, day, by_id):
    """Turn a parsed product into an observation row. Returns (row, None) or (None, reason it was skipped)."""
    ing_id, size = ingredient_for(p["title"]), pack(p["size"]) or pack(p["title"], anywhere=True)
    note = ""
    grams_per_unit = by_id.get(ing_id, {}).get("grams_per_unit", {})
    if ing_id in HERBS and re.match(r"\s*1 pack\b", p["size"].lower()) and "bunch" in grams_per_unit:
        size, note = (1.0, "bunch"), "pack weight not stated, counted as 1 bunch"
    elif size and size[1] == "piece" and "piece" not in grams_per_unit:
        size = None  # a count with no known piece weight cannot be turned into grams
    if p["out_of_stock"]:
        return None, "out of stock"
    if ing_id is None:
        return None, "no matching ingredient"
    if ing_id not in by_id:
        return None, f"{ing_id} not in ingredients.json"
    if size is None or p["price"] is None:
        return None, f"no usable pack {p['size']!r}"
    if p["sale"]:
        note = "; ".join(filter(None, [note, f"promo {p['sale']:g}"]))
    for word in ("peeled", "low fat", "frozen"):
        if word in p["title"].lower():
            note = "; ".join(filter(None, [note, word]))
    if size[1] == "g" and size[0] >= 3000:
        note = "; ".join(filter(None, [note, "bulk pack"]))
    return {"ingredient_id": ing_id, "store": store, "product": p["title"],
            "pack_amount": f"{size[0]:g}", "pack_unit": size[1],
            "price_egp": f"{p['price']:g}", "date_checked": day, "note": note}, None


def rows_from_page(text, site, store, day, by_id):
    """Yield an observation row for each matched product and None for each product that was skipped."""
    for p in products(text, site):
        row, _ = classify(p, store, day, by_id)
        yield row


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("page", type=Path)
    parser.add_argument("store")
    parser.add_argument("--apply", action="store_true")
    parser.add_argument("--date", default=date.today().isoformat())
    args = parser.parse_args()

    by_id = {i["id"]: i for i in json.loads(INGREDIENTS.read_text(encoding="utf-8"))}
    text = args.page.read_text(encoding="utf-8")
    site = detect_site(text)
    print(f"layout: {site}")
    rows, skipped = [], []
    for p in products(text, site):
        row, why = classify(p, args.store, args.date, by_id)
        if row:
            rows.append(row)
        else:
            skipped.append((p, why))

    for r in rows:
        print(f"{r['ingredient_id']:<16} {r['pack_amount']:>6} {r['pack_unit']:<5} {r['price_egp']:>8}  {r['product']}  {r['note']}")
    print(f"\n{len(rows)} row(s) matched, {len(skipped)} skipped")
    for p, why in skipped:
        print(f"  skipped ({why}): {p['title']} | {p['size']} | {p['price']}")

    if args.apply and rows:
        with OBSERVATIONS.open(encoding="utf-8-sig", newline="") as f:
            known = {(r["store"], r["product"], r["date_checked"]) for r in csv.DictReader(f)}
        rows = [r for r in rows if (r["store"], r["product"], r["date_checked"]) not in known]
        with OBSERVATIONS.open("a", encoding="utf-8", newline="") as f:
            csv.DictWriter(f, fieldnames=COLUMNS, lineterminator="\n").writerows(rows)
        print(f"appended {len(rows)} new row(s) to {OBSERVATIONS.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
