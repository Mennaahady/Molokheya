#!/usr/bin/env python3
"""Gate for the International Kitchens data. Run it after

    python tools/world_kitchen/build.py
    flutter test test/tool_compute_world.dart      (from app/, in PowerShell)

and do not seed anything until it exits 0.

    python tools/world_kitchen/check_world_data.py [--meals PATH] [--ingredients PATH]

Every check prints its count, even when it is zero, so an empty line reads as
"checked, found nothing" rather than "not run". Two groups:

  FAILURES   stop the seed. Exit code 1.
  DECISIONS  need a human call (fat-heavy recipes). Reported, exit code stays 0.

Nothing here touches Firestore.
"""
import argparse
import json
import os
import re
import statistics
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))

EGYPT_INGREDIENTS = os.path.join(ROOT, "seed", "seed_data", "ingredients.json")
EGYPT_MEALS = os.path.join(ROOT, "seed", "seed_data", "meals.json")
WORLD_INGREDIENTS = os.path.join(ROOT, "seed", "world_seed_data", "world_ingredients.json")
WORLD_MEALS = os.path.join(ROOT, "seed", "world_seed_data", "world_meals.json")
PRICE_DOC = os.path.join(ROOT, "docs", "superpowers", "specs", "2026-10-21-world-kitchen-prices.md")

# Files scanned for em dashes besides the two data files.
TEXT_FILES = [
    os.path.join(ROOT, "docs", "superpowers", "specs", "2026-10-21-world-kitchen-design.md"),
    PRICE_DOC,
    os.path.join(ROOT, "app", "test", "tool_compute_world.dart"),
] + [
    os.path.join(HERE, name) for name in sorted(os.listdir(HERE)) if name.endswith(".py")
]

TAG_KEYS = [
    "contains_milk", "contains_lactose", "contains_gluten", "contains_wheat",
    "contains_egg", "contains_sesame", "contains_peanuts", "contains_tree_nuts",
    "contains_soy", "contains_fish", "contains_shellfish", "contains_red_meat",
    "contains_poultry", "contains_alcohol", "contains_pork",
    "is_vegan", "is_vegetarian", "is_halal",
]
NUTRITION_KEYS = [
    "calories", "protein_g", "carbs_g", "fat_g", "sat_fat_g", "fiber_g", "sugar_g", "sodium_mg",
]
CUISINES = {"italian", "mexican", "asian", "lebanese"}
CATEGORIES = {"mainDish", "side", "dessert", "breakfast", "soupStew"}
UNIVERSAL_UNIT_GRAMS = {"g": 1, "gram": 1, "grams": 1, "kg": 1000, "kilogram": 1000}

# Prices that are guesses, not shop listings. They must say so in the data.
ESTIMATED_PRICE_IDS = {"mint_fresh", "zaatar"}
ESTIMATED_PRICE_SOURCE = "estimated_2026_egypt_retail"

# Content targets from the design: cheap, cupboard-friendly.
MEDIAN_COST_LIMIT = 35.0
MAX_COST_LIMIT = 60.0
IMPLAUSIBLE_SERVING_CALORIES = 1500
# Same constants as app/test/tool_nutrition_data_quality.dart.
PURE_FAT_CALORIE_SHARE = 0.85
SUSPICIOUS_FAT_CALORIE_SHARE = 0.35
# Healthy-eating limits per serving, used for the decisions list. Sodium is a
# little under half the 2000 mg daily limit, so one dish does not use up the day.
SODIUM_LIMIT_MG = 900
SUGAR_LIMIT_G = 15
SERVING_KCAL_LIMIT = 650
SAT_FAT_LIMIT_G = 10
# A frying bath is at least this heavy in one pot; a spoon of oil is not.
FRYING_BATH_GRAMS = 150

EM_DASH = chr(0x2014)  # built from the code point so this file stays clean itself

PORK_WORDS_EN = {
    "pork", "bacon", "ham", "lard", "pancetta", "prosciutto", "gammon", "chorizo",
    "pepperoni", "hog", "guanciale",
}
ALCOHOL_WORDS_EN = {
    "wine", "beer", "rum", "vodka", "whisky", "whiskey", "brandy", "sake", "mirin",
    "liqueur", "bourbon", "sherry", "champagne", "tequila", "cognac", "amaretto",
    "vermouth", "alcohol", "ale", "lager", "gin",
}
# "هام" is also "important" in Arabic, so ham is caught by its English spelling and by
# "خنزير" (pork) instead.
PORK_WORDS_AR = {"خنزير", "بيكون", "لاردو", "بانسيتا"}
ALCOHOL_WORDS_AR = {"نبيذ", "خمر", "بيرة", "كحول", "ويسكي", "فودكا", "روم", "تكيلا", "شراب"}
# "شراب" is syrup in Egyptian Arabic ("sugar syrup"), so it is checked only as
# the two-word phrase below, never alone.
ALCOHOL_WORDS_AR.discard("شراب")
ALCOHOL_PHRASES_AR = ["شراب كحولي"]

# Only the prefixes that glue onto a noun without changing it. Stripping ك, ل or ف
# would turn كبيرة (large) into بيرة (beer).
AR_PREFIXES = ("وبال", "بال", "وال", "ال", "و", "ب")


def load_json(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def english_tokens(text):
    return re.findall(r"[a-z]+", text.lower())


def arabic_tokens(text):
    tokens = set()
    for raw in re.findall(r"[؀-ۿ]+", text):
        tokens.add(raw)
        for prefix in AR_PREFIXES:
            if raw.startswith(prefix) and len(raw) > len(prefix) + 1:
                tokens.add(raw[len(prefix):])
    return tokens


def banned_words_in(text):
    hits = []
    for word in english_tokens(text):
        if word in PORK_WORDS_EN:
            hits.append(f"pork:{word}")
        if word in ALCOHOL_WORDS_EN:
            hits.append(f"alcohol:{word}")
    ar = arabic_tokens(text)
    hits += [f"pork:{w}" for w in sorted(ar & PORK_WORDS_AR)]
    hits += [f"alcohol:{w}" for w in sorted(ar & ALCOHOL_WORDS_AR)]
    hits += [f"alcohol:{p}" for p in ALCOHOL_PHRASES_AR if p in text]
    return hits


# A number touching Latin letters, a degree sign or a percent sign, in either
# order: "230 C", "20min", "10 cm", "500g", "180°". In Arabic text the
# bidi algorithm renders these reversed, so the units are spelled in Arabic.
LATIN_UNIT_NEAR_NUMBER = re.compile(r"[0-9٠-٩][  ]*[A-Za-z°%]|[A-Za-z°%][  ]*[0-9٠-٩]")


def arabic_fields(meal):
    yield "name_ar", meal.get("name_ar", "")
    yield "description_ar", meal.get("description_ar", "")
    for step in meal.get("steps", []):
        yield f"step {step.get('order')}", step.get("text_ar", "")


def grams_for(ingredient, quantity, unit):
    if unit in UNIVERSAL_UNIT_GRAMS:
        return quantity * UNIVERSAL_UNIT_GRAMS[unit]
    per_unit = ingredient.get("grams_per_unit", {}).get(unit)
    return None if per_unit is None else quantity * per_unit


def is_pure_fat(ingredient):
    n = ingredient.get("nutrition_per_100g")
    return bool(n) and n["calories"] > 0 and (n["fat_g"] * 9) / n["calories"] >= PURE_FAT_CALORIE_SHARE


class Report:
    def __init__(self):
        self.failures = {}
        self.decisions = {}

    def check(self, name, problems):
        self.failures[name] = list(problems)

    def decision(self, name, items):
        self.decisions[name] = list(items)

    def print(self):
        failed = sum(len(v) for v in self.failures.values())
        print("=== World kitchen data gate ===\n")
        print("FAILURES (must be zero before seeding)")
        for name, items in self.failures.items():
            mark = "ok  " if not items else "FAIL"
            print(f"  [{mark}] {name}: {len(items)}")
            for item in items:
                print(f"           {item}")
        print("\nDECISIONS (reported, need a human call)")
        for name, items in self.decisions.items():
            print(f"  [{len(items):>3}] {name}")
            for item in items:
                print(f"           {item}")
        print(f"\nTotal failures: {failed}")
        return failed


def price_doc_prices():
    """{id: price} read from the markdown table in the price doc."""
    prices = {}
    if not os.path.exists(PRICE_DOC):
        return prices
    with open(PRICE_DOC, encoding="utf-8") as f:
        for line in f:
            cells = [c.strip() for c in line.strip().strip("|").split("|")]
            if len(cells) >= 3 and re.fullmatch(r"[a-z_]+", cells[0]) and cells[0] != "id":
                try:
                    prices[cells[0]] = float(cells[2])
                except ValueError:
                    pass
    return prices


def price_doc_unit_weights():
    """{id: (unit, grams)} from the 'Unit for recipes' column, e.g. 'tin 140 g drained'."""
    weights = {}
    if not os.path.exists(PRICE_DOC):
        return weights
    with open(PRICE_DOC, encoding="utf-8") as f:
        for line in f:
            cells = [c.strip() for c in line.strip().strip("|").split("|")]
            if len(cells) >= 5 and re.fullmatch(r"[a-z_]+", cells[0]):
                m = re.match(r"(tin|can|tbsp|tsp|piece|bunch)\b.*?([\d.]+) g", cells[4])
                if m:
                    weights[cells[0]] = ("can" if m.group(1) == "tin" else m.group(1), float(m.group(2)))
    return weights


def run(meals_path, ingredients_path):
    egypt_ingredients = {i["id"]: i for i in load_json(EGYPT_INGREDIENTS)}
    egypt_meal_ids = {m["id"] for m in load_json(EGYPT_MEALS)}
    world_ingredients_list = load_json(ingredients_path)
    world_ingredients = {i["id"]: i for i in world_ingredients_list}
    meals = load_json(meals_path)
    pool = {**egypt_ingredients, **world_ingredients}

    r = Report()

    # Identity -------------------------------------------------------------
    ids = [m["id"] for m in meals]
    r.check("Duplicate or Egyptian-colliding meal ids",
            [i for i in sorted(set(ids)) if ids.count(i) > 1] +
            [f"{i} (already an Egyptian dish)" for i in ids if i in egypt_meal_ids])
    r.check("World ingredient ids that collide with an Egyptian ingredient",
            [i for i in world_ingredients if i in egypt_ingredients])
    r.check("Meals with a bad cuisine, category or servings count",
            [m["id"] for m in meals
             if m.get("cuisine") not in CUISINES or m.get("category") not in CATEGORIES
             or not isinstance(m.get("servings_default"), int) or m["servings_default"] <= 0])
    per_cuisine = {c: sum(1 for m in meals if m.get("cuisine") == c) for c in CUISINES}
    r.check("Cuisines without exactly 10 dishes",
            [f"{c}: {n}" for c, n in sorted(per_cuisine.items()) if n != 10])

    # Pork and alcohol anywhere ----------------------------------------------
    pork_alcohol = []
    for ing in world_ingredients_list:
        for tag in ("contains_pork", "contains_alcohol"):
            if ing.get("tags", {}).get(tag):
                pork_alcohol.append(f"ingredient {ing['id']}: {tag}")
        text = " ".join([ing["id"].replace("_", " "), ing.get("name_en", ""), ing.get("name_ar", "")])
        pork_alcohol += [f"ingredient {ing['id']}: {h}" for h in banned_words_in(text)]
    for m in meals:
        for tag in ("contains_pork", "contains_alcohol"):
            if m.get("tags", {}).get(tag):
                pork_alcohol.append(f"meal {m['id']}: {tag}")
        parts = [m.get("name_en", ""), m.get("name_ar", ""), m.get("description_en", ""),
                 m.get("description_ar", "")]
        for s in m.get("steps", []):
            parts += [s.get("text_en", ""), s.get("text_ar", "")]
        for ref in m.get("ingredients", []):
            parts.append(ref["ingredient_id"].replace("_", " "))
            used = pool.get(ref["ingredient_id"])
            for tag in ("contains_pork", "contains_alcohol"):
                if used and used.get("tags", {}).get(tag):
                    pork_alcohol.append(f"meal {m['id']}: ingredient {ref['ingredient_id']} has {tag}")
        pork_alcohol += [f"meal {m['id']}: {h}" for h in banned_words_in(" ".join(parts))]
    r.check("Pork or alcohol anywhere", pork_alcohol)

    # Ingredients ------------------------------------------------------------
    r.check("Ingredients with a missing or non-positive price",
            [i["id"] for i in world_ingredients_list
             if not isinstance(i.get("price_egp_per_100g"), (int, float)) or i["price_egp_per_100g"] <= 0])
    r.check("Ingredients with missing allergen tags",
            [f"{i['id']} ({', '.join(k for k in TAG_KEYS if not isinstance(i.get('tags', {}).get(k), bool))})"
             for i in world_ingredients_list
             if any(not isinstance(i.get("tags", {}).get(k), bool) for k in TAG_KEYS)])
    r.check("Ingredients with missing or negative nutrition",
            [i["id"] for i in world_ingredients_list
             if any(not isinstance(i.get("nutrition_per_100g", {}).get(k), (int, float))
                    or i["nutrition_per_100g"][k] < 0 for k in NUTRITION_KEYS)])
    r.check("Price estimates not labelled as estimates, or prices claiming more than draft",
            [f"{i['id']}: price_source {i.get('price_source')}" for i in world_ingredients_list
             if i["id"] in ESTIMATED_PRICE_IDS and i.get("price_source") != ESTIMATED_PRICE_SOURCE] +
            [f"{i['id']}: price_status {i.get('price_status')}" for i in world_ingredients_list
             if i.get("price_status") != "draft"])
    doc = price_doc_prices()
    r.check("Price doc disagrees with the data",
            [f"{i['id']}: doc {doc.get(i['id'])}, data {i.get('price_egp_per_100g')}"
             for i in world_ingredients_list if doc.get(i["id"]) != i.get("price_egp_per_100g")] +
            [f"{k}: in the doc but not in the data" for k in doc if k not in world_ingredients])

    # Recipes ----------------------------------------------------------------
    unknown, no_units, dup, fry, fraction_range, orders = [], [], [], [], [], []
    for m in meals:
        seen = set()
        for ref in m.get("ingredients", []):
            iid = ref["ingredient_id"]
            if iid in seen:
                dup.append(f"{m['id']} ({iid})")
            seen.add(iid)
            ing = pool.get(iid)
            if ing is None:
                unknown.append(f"{m['id']} ({iid})")
                continue
            if grams_for(ing, ref["quantity"], ref["unit"]) is None:
                no_units.append(f"{m['id']} ({iid} / {ref['unit']})")
            cf = ref.get("consumed_fraction")
            if cf is not None and not (0 < cf <= 1):
                fraction_range.append(f"{m['id']} ({iid} {cf})")

        # Deep frying: a pure-fat ingredient that is a whole bath, or the
        # steps say so, needs consumed_fraction or nutrition counts the oil
        # that is poured away (Ta'meya hit 1304 kcal that way).
        steps_en = " ".join(s.get("text_en", "") for s in m.get("steps", [])).lower()
        says_deep = bool(re.search(r"deep[- ]fr|\bin batches\b|\bfry the (sticks|rolls|chicken)\b|\bdrop spoonfuls\b", steps_en))
        fats = []
        for ref in m.get("ingredients", []):
            ing = pool.get(ref["ingredient_id"])
            if ing and is_pure_fat(ing):
                fats.append((grams_for(ing, ref["quantity"], ref["unit"]) or 0, ref))
        for g, ref in fats:
            if g >= FRYING_BATH_GRAMS and "consumed_fraction" not in ref:
                fry.append(f"{m['id']} ({ref['ingredient_id']} {g:.0f} g is a bath, no consumed_fraction)")
        # Steps that deep-fry need the frying fat tagged. Butter in the dough does
        # not count, so ask for at least one tagged fat, not every fat.
        if says_deep and fats and not any("consumed_fraction" in ref for _, ref in fats):
            g, ref = max(fats, key=lambda f: f[0])
            fry.append(f"{m['id']} (steps deep-fry, no fat has consumed_fraction; largest is "
                       f"{ref['ingredient_id']} {g:.0f} g)")

        if [s.get("order") for s in m.get("steps", [])] != list(range(1, len(m.get("steps", [])) + 1)):
            orders.append(m["id"])

    r.check("Meals referencing an unknown ingredient id", unknown)
    r.check("Meals using a unit the ingredient has no grams_per_unit for", no_units)
    r.check("Meals with a duplicate ingredient id inside one recipe", dup)
    r.check("Deep-fried oil without consumed_fraction", fry)
    r.check("consumed_fraction outside 0 < f <= 1", fraction_range)
    r.check("Meals whose steps are not numbered 1..n", orders)

    # Computed fields --------------------------------------------------------
    def bad_cost(m):
        c = m.get("cost_per_serving")
        return not (m.get("cost_data_complete") is True and isinstance(c, dict)
                    and isinstance(c.get("egp"), (int, float)) and c["egp"] > 0)

    def bad_nutrition(m):
        n = m.get("nutrition_per_serving")
        return not (m.get("nutrition_data_complete") is True and isinstance(n, dict)
                    and all(isinstance(n.get(k), (int, float)) for k in NUTRITION_KEYS))

    r.check("Meals with a missing price or cost marked incomplete",
            [f"{m['id']} (missing {m.get('cost_missing_ingredient_ids')})" for m in meals if bad_cost(m)])
    r.check("Meals with nutrition missing or marked incomplete",
            [f"{m['id']} (missing {m.get('nutrition_missing_ingredient_ids')})" for m in meals if bad_nutrition(m)])
    r.check("Meals with missing allergen tags",
            [m["id"] for m in meals if any(not isinstance(m.get("tags", {}).get(k), bool) for k in TAG_KEYS)])

    stale = []
    for m in meals:
        used = [pool[x["ingredient_id"]] for x in m.get("ingredients", []) if x["ingredient_id"] in pool]
        if not used or any(not isinstance(m.get("tags", {}).get(k), bool) for k in TAG_KEYS):
            continue
        for k in TAG_KEYS:
            # A missing ingredient tag is reported by its own check above.
            expected = (all(u["tags"].get(k, True) for u in used) if k.startswith("is_")
                        else any(u["tags"].get(k, False) for u in used))
            if m["tags"][k] != expected:
                stale.append(f"{m['id']} ({k}: has {m['tags'][k]}, ingredients say {expected})")
    r.check("Recipe allergen tags that differ from their ingredients (stale compute run)", stale)

    r.check("Meals with negative nutrition or over "
            f"{IMPLAUSIBLE_SERVING_CALORIES} kcal per serving",
            [m["id"] for m in meals
             if not bad_nutrition(m) and (any(m["nutrition_per_serving"][k] < 0 for k in NUTRITION_KEYS)
                                          or m["nutrition_per_serving"]["calories"] > IMPLAUSIBLE_SERVING_CALORIES)])

    # Text rules -------------------------------------------------------------
    latin = []
    for m in meals:
        for where, text in arabic_fields(m):
            if LATIN_UNIT_NEAR_NUMBER.search(text):
                latin.append(f"{m['id']} {where}: {text[:60]}")
    r.check("Latin units next to numbers in Arabic text", latin)

    dashes = []
    for path in [meals_path, ingredients_path] + TEXT_FILES:
        if not os.path.exists(path):
            continue
        with open(path, encoding="utf-8") as f:
            for n, line in enumerate(f, start=1):
                if EM_DASH in line:
                    dashes.append(f"{os.path.relpath(path, ROOT)}:{n}")
    r.check("Em dashes anywhere", dashes)

    # Content targets ----------------------------------------------------------
    costs = {m["id"]: m["cost_per_serving"]["egp"] for m in meals if not bad_cost(m)}
    median = statistics.median(costs.values()) if costs else None
    r.check(f"Median cost per serving not under {MEDIAN_COST_LIMIT:.0f} EGP",
            [f"median {median:.1f}"] if median is not None and median >= MEDIAN_COST_LIMIT else [])
    r.check(f"Dishes above {MAX_COST_LIMIT:.0f} EGP per serving",
            [f"{k} {v:.1f}" for k, v in sorted(costs.items(), key=lambda kv: -kv[1]) if v > MAX_COST_LIMIT])

    # Decisions ----------------------------------------------------------------
    fat = []
    for m in meals:
        total = fat_cal = 0.0
        fat_ids = []
        for ref in m.get("ingredients", []):
            ing = pool.get(ref["ingredient_id"])
            g = grams_for(ing, ref["quantity"], ref["unit"]) if ing else None
            if g is None or not ing.get("nutrition_per_100g"):
                continue
            eaten = ing["nutrition_per_100g"]["calories"] * g * ref.get("consumed_fraction", 1.0) / 100
            total += eaten
            if is_pure_fat(ing):
                fat_cal += eaten
                fat_ids.append(ref["ingredient_id"])
        if total > 0 and fat_cal / total > SUSPICIOUS_FAT_CALORIE_SHARE:
            fat.append(f"{m['id']} ({' + '.join(fat_ids)} {round(fat_cal / total * 100)}%)")
    r.decision(f"Added fat above {round(SUSPICIOUS_FAT_CALORIE_SHARE * 100)}% of calories: "
               "is the fat eaten, or a frying medium?", fat)

    # Healthy-eating limits per serving. Reported, not failed: a dessert may
    # reasonably carry sugar and a feast dish more calories, but it should be a
    # choice someone made.
    def over(key, limit):
        return [f"{m['id']} ({m['nutrition_per_serving'][key]:.0f})" for m in meals
                if not bad_nutrition(m) and m["nutrition_per_serving"][key] > limit]

    r.decision(f"Sodium above {SODIUM_LIMIT_MG} mg per serving", over("sodium_mg", SODIUM_LIMIT_MG))
    r.decision(f"Sugars above {SUGAR_LIMIT_G} g per serving (fruit counts)", over("sugar_g", SUGAR_LIMIT_G))
    r.decision(f"Calories above {SERVING_KCAL_LIMIT} per serving", over("calories", SERVING_KCAL_LIMIT))
    r.decision(f"Saturated fat above {SAT_FAT_LIMIT_G} g per serving", over("sat_fat_g", SAT_FAT_LIMIT_G))

    weight_diffs = []
    for iid, (unit, grams) in sorted(price_doc_unit_weights().items()):
        have = world_ingredients.get(iid, {}).get("grams_per_unit", {}).get(unit)
        if have != grams:
            weight_diffs.append(f"{iid}: doc says {unit} = {grams:g} g, data says {have} g")
    r.decision("Unit weights in the price doc that differ from the data (pick one)", weight_diffs)

    if costs:
        s = sorted(costs.items(), key=lambda kv: -kv[1])
        r.decision("Cost summary (EGP per serving)",
                   [f"median {median:.1f}, min {s[-1][1]:.1f} ({s[-1][0]}), max {s[0][1]:.1f} ({s[0][0]})"])
    return r


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--meals", default=WORLD_MEALS)
    parser.add_argument("--ingredients", default=WORLD_INGREDIENTS)
    args = parser.parse_args()
    failed = run(args.meals, args.ingredients).print()
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
