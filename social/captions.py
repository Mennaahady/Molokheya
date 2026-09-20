#!/usr/bin/env python3
"""Build the post text that ships with each carousel.

Deterministic and offline: captions are assembled from the recipe's own bilingual
description in seed/seed_data/meals.json, which is already written in the house
voice, so nothing here invents claims about a dish. The hook is chosen by hashing
the meal id, which means re-running produces the same caption and a diff shows
only what actually changed.

    python social/captions.py --meal ful_medames --lang ar
    python social/captions.py --week --lang both

render_cards.py calls build() so every rendered carousel gets a caption.txt and
alt text beside its slides.

House rules, inherited from the landing page: no em dashes, "free to start" rather
than "free", and never claim there is nothing to install.
"""

import argparse
import json
import os
import re
import sys

SEED = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                    "seed", "seed_data")

# Hooks are the only invented copy here. Kept verb-free where possible: the recipe
# steps address a female cook, which is fine inside the app but needlessly narrows
# a public caption, so the hooks avoid taking a side.
HOOKS = {
    "en": {
        "breakfast": ["Breakfast today: {name}.",
                      "{name}, with every number already counted.",
                      "Real breakfast, no guesswork."],
        "mainDish": ["Dinner tonight: {name}.",
                     "{name}, priced before you reach the market.",
                     "The main dish to build a week around."],
        "soupStew": ["Soup weather.",
                     "{name}: warmth on the table.",
                     "One pot, the whole table fed."],
        "side": ["The side that finishes the table.",
                 "{name}, next to almost anything.",
                 "Small dish, does the heavy lifting."],
        "dessert": ["Homemade, no fuss.",
                    "{name}, with the numbers written down.",
                    "Dessert you can actually plan for."],
        "_value": ["{cost} EGP a serving. Counted, not guessed.",
                   "Calories, cost and time, all in front of you."],
    },
    "ar": {
        "breakfast": ["فطار النهاردة: {name}.",
                      "{name} على الفطار، "
                      "وكل حاجة متحسبة.",
                      "فطار بيتي بجد."],
        "mainDish": ["غدا النهاردة: {name}.",
                     "{name}، والتكلفة "
                     "متحسبة قبل السوق.",
                     "الطبق اللي تبني "
                     "عليه أسبوعك."],
        "soupStew": ["شوربة سخنة، "
                     "وقت ما تحتاجها.",
                     "{name}: دفا على السفرة.",
                     "حلة واحدة تكفي "
                     "البيت كله."],
        "side": ["الطبق الجنبي اللي "
                 "بيكمل السفرة.",
                 "{name} جنب أي أكل.",
                 "طبق صغير بيفرق كتير."],
        "dessert": ["حلو بيتي، من غير "
                    "تعقيد.",
                    "{name}، والسعرات مكتوبة.",
                    "حلو تقدر تخطط له."],
        "_value": ["{cost} جنيه للفرد. "
                   "متحسبة، مش تخمين.",
                   "السعرات والتكلفة "
                   "والوقت، كلهم قدامك."],
    },
}

STATS = {
    "en": ["Time: {min} min", "Serves: {serves}",
           "Calories: {kcal} per serving", "Cost: {cost} EGP per serving"],
    "ar": ["الوقت: {min} دقيقة",
           "يكفي: {serves} أفراد",
           "السعرات: {kcal} للفرد",
           "التكلفة: {cost} جنيه للفرد"],
}

CTA = {
    "en": "Full method, step by step, in the app. Free to start, link in bio.",
    "ar": "الطريقة كاملة خطوة "
          "بخطوة في التطبيق. "
          "ابدأ مجانًا، اللينك "
          "في البايو.",
}

TAGS = {
    "en": {
        "base": ["#Molokheya", "#EgyptianFood", "#EgyptianRecipes", "#HomeCooking", "#Egypt"],
        "category": {"breakfast": "#Breakfast", "mainDish": "#DinnerIdeas",
                     "soupStew": "#SoupSeason", "side": "#SideDish", "dessert": "#Dessert"},
        "utility": ["#MealPlanning", "#MealPrep", "#CalorieCounting"],
        "diet": {"is_vegan": "#Vegan", "is_vegetarian": "#Vegetarian", "gluten_free": "#GlutenFree"},
    },
    "ar": {
        "base": ["#ملوخية", "#أكل_مصري",
                 "#وصفات_مصرية",
                 "#اكل_بيتي",
                 "#مطبخ_مصري"],
        "category": {"breakfast": "#فطار_مصري",
                     "mainDish": "#غدا",
                     "soupStew": "#شوربة",
                     "side": "#أطباق_جانبية",
                     "dessert": "#حلويات"},
        "utility": ["#تخطيط_وجبات",
                    "#سعرات_حرارية",
                    "#أكل_صحي"],
        "diet": {"is_vegan": "#نباتي_كامل",
                 "is_vegetarian": "#نباتي",
                 "gluten_free": "#خالي_من_الجلوتين"},
    },
}

MAX_TAGS = 13


def _pick(pool, meal_id, salt=0):
    """Stable choice, so a caption only changes when its inputs change."""
    return pool[(sum(ord(c) for c in meal_id) + salt) % len(pool)]


def dish_tag(meal, lang):
    """A hashtag for the dish itself. '#Tameya', '#كشري'."""
    if lang == "ar":
        return "#" + re.sub(r"\s+", "_", meal["name_ar"].strip())
    name = meal["name_en"].split("(")[0]
    return "#" + re.sub(r"[^A-Za-z0-9]", "", name)


def hashtags(meal, lang):
    t = TAGS[lang]
    tags = list(t["base"])
    tags.append(dish_tag(meal, lang))
    tags.append(t["category"][meal["category"]])
    flags = meal["tags"]
    if flags.get("is_vegan"):
        tags.append(t["diet"]["is_vegan"])
    elif flags.get("is_vegetarian"):
        tags.append(t["diet"]["is_vegetarian"])
    if not flags.get("contains_gluten"):
        tags.append(t["diet"]["gluten_free"])
    tags.extend(t["utility"])

    seen, out = set(), []
    for tag in tags:
        if tag not in seen:
            seen.add(tag)
            out.append(tag)
    return out[:MAX_TAGS]


def facts(meal):
    n = meal["nutrition_per_serving"]
    return {
        "name": meal["name_en"],
        "min": meal["prep_time_min"] + meal["cook_time_min"],
        "serves": meal["servings_default"],
        "kcal": round(n["calories"]),
        "cost": round(meal["cost_per_serving"]["egp"]),
        "protein": round(n["protein_g"]),
        "carbs": round(n["carbs_g"]),
        "fat": round(n["fat_g"]),
    }


def build(meal, lang):
    """Return {'caption': str, 'alt': [str x4]} for one recipe."""
    f = facts(meal)
    f["name"] = meal["name_ar"] if lang == "ar" else meal["name_en"]

    pools = HOOKS[lang]
    # Every fourth recipe leads on the numbers instead of the dish, so a feed of
    # these does not read as one template repeated ninety-five times.
    use_value = (sum(ord(c) for c in meal["id"]) % 4) == 0
    pool = pools["_value"] if use_value else pools[meal["category"]]
    hook = _pick(pool, meal["id"]).format(**f)

    description = meal["description_ar"] if lang == "ar" else meal["description_en"]
    stats = "\n".join(line.format(**f) for line in STATS[lang])

    caption = "\n\n".join([hook, description, stats, CTA[lang], " ".join(hashtags(meal, lang))])
    return {"caption": caption, "alt": alt_texts(meal, lang, f)}


def alt_texts(meal, lang, f):
    """Per-slide alt text. Instagram takes custom alt text and most accounts skip it."""
    name = f["name"]
    if lang == "ar":
        return [
            "كارت وصفة {n}: {m} دقيقة، "
            "يكفي {s} أفراد، {k} سعرة "
            "و{c} جنيه للفرد."
            .format(n=name, m=f["min"], s=f["serves"], k=f["kcal"], c=f["cost"]),
            "قائمة مكونات {n} بالكميات "
            "لـ {s} أفراد.".format(n=name, s=f["serves"]),
            "القيم الغذائية لـ{n} للفرد: "
            "{k} سعرة، {p} جم بروتين، "
            "{cb} جم كربوهيدرات، "
            "{ft} جم دهون."
            .format(n=name, k=f["kcal"], p=f["protein"], cb=f["carbs"], ft=f["fat"]),
            "شعار تطبيق ملوخية "
            "مع دعوة لتحميل التطبيق.",
        ]
    return [
        "Recipe card for %s: %d minutes, serves %d, %d calories and %d EGP per serving."
        % (name, f["min"], f["serves"], f["kcal"], f["cost"]),
        "Ingredient list for %s with quantities for %d servings." % (name, f["serves"]),
        "Nutrition for %s per serving: %d calories, %d g protein, %d g carbs, %d g fat."
        % (name, f["kcal"], f["protein"], f["carbs"], f["fat"]),
        "Molokheya app logo with an invitation to get the full method in the app.",
    ]


def write(meal, lang, directory):
    out = build(meal, lang)
    body = out["caption"] + "\n\n" + "-" * 40 + "\nALT TEXT\n"
    for i, alt in enumerate(out["alt"], 1):
        body += "slide %d: %s\n" % (i, alt)
    path = os.path.join(directory, "caption.txt")
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(body)
    return path


def main():
    ap = argparse.ArgumentParser(description="Preview Molokheya post captions.")
    ap.add_argument("--meal", help="a single meal id")
    ap.add_argument("--week", action="store_true", help="preview seven")
    ap.add_argument("--lang", choices=["ar", "en", "both"], default="both")
    args = ap.parse_args()

    with open(os.path.join(SEED, "meals.json"), encoding="utf-8") as fh:
        meals = json.load(fh)
    by_id = {m["id"]: m for m in meals}

    if args.meal:
        if args.meal not in by_id:
            sys.exit("no such meal: %s" % args.meal)
        chosen = [args.meal]
    elif args.week:
        chosen = [m["id"] for m in meals[:7]]
    else:
        sys.exit("pass --meal <id> or --week")

    for mid in chosen:
        for lang in (["ar", "en"] if args.lang == "both" else [args.lang]):
            print("=" * 58)
            print("%s / %s" % (mid, lang))
            print("=" * 58)
            print(build(by_id[mid], lang)["caption"])
            print()


if __name__ == "__main__":
    main()
