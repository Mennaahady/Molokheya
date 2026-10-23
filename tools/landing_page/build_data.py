#!/usr/bin/env python3
"""Write landing/assets/planner-data.js from the seed catalog.

    python tools/landing_page/build_data.py

The landing page's weekly board and profile demo show cost, calories and
allergen tags for the dishes that have anime art. Those numbers are generated
here from the same meals the recipe pages use, never typed, so the homepage
cannot drift from the catalog. An art file with no complete meal behind it
stops the build rather than shipping a dish with a missing price.
"""

import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
ANIME_DIR = os.path.join(ROOT, "social", "art", "anime")
OUT = os.path.join(ROOT, "landing", "assets", "planner-data.js")

# Seed tag flag -> the short name calc.js and the page use.
TAGS = {
    "contains_gluten": "gluten",
    "contains_wheat": "wheat",
    "contains_lactose": "lactose",
    "contains_milk": "milk",
    "contains_tree_nuts": "tree_nuts",
    "contains_egg": "egg",
    "contains_peanuts": "peanuts",
    "contains_sesame": "sesame",
    "contains_soy": "soy",
    "contains_fish": "fish",
    "contains_shellfish": "shellfish",
    "contains_red_meat": "red_meat",
    "contains_poultry": "poultry",
    "is_vegan": "vegan",
    "is_vegetarian": "vegetarian",
}


def load_meals():
    """The recipe pages' own meal list: only meals with complete cost and nutrition."""
    sys.path.insert(0, os.path.join(ROOT, "tools", "recipe_pages"))
    import generate
    return generate.MEALS


def art_ids(anime_dir):
    return sorted(os.path.splitext(f)[0] for f in os.listdir(anime_dir)
                  if f.lower().endswith(".jpg"))


def planner_rows(meals, ids):
    by_id = {m["id"]: m for m in meals}
    rows = []
    for dish_id in sorted(ids):
        m = by_id.get(dish_id)
        if m is None:
            raise ValueError("no complete meal for art id %r" % dish_id)
        n = m["nutrition_per_serving"]
        rows.append({
            "id": dish_id,
            "en": m["name_en"],
            "ar": m["name_ar"],
            "cost": round(m["cost_per_serving"]["egp"]),
            "kcal": round(n["calories"]),
            "protein": round(n["protein_g"]),
            "carbs": round(n["carbs_g"]),
            "fat": round(n["fat_g"]),
            "tags": sorted(name for flag, name in TAGS.items() if m["tags"].get(flag)),
        })
    return rows


def write_data_js(rows, path):
    body = json.dumps(rows, ensure_ascii=False, sort_keys=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("window.PLANNER_DATA = %s;\n" % body)


def main():
    rows = planner_rows(load_meals(), art_ids(ANIME_DIR))
    write_data_js(rows, OUT)
    print("%d dishes -> %s" % (len(rows), os.path.relpath(OUT, ROOT)))


if __name__ == "__main__":
    main()
