#!/usr/bin/env python3
"""Write seed/world_seed_data/{world_ingredients,world_meals}.json from the
hand-written sources in this folder.

    python tools/world_kitchen/build.py

Cost, nutrition and allergen tags are filled in afterwards by the app's own
calculators, from app/:

    flutter test test/tool_compute_world.dart

then check_world_data.py gates the result. Nothing here touches Firestore.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from ingredients import INGREDIENTS  # noqa: E402
import italian, mexican, asian, lebanese  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "seed", "world_seed_data")


def main():
    meals = italian.MEALS + mexican.MEALS + asian.MEALS + lebanese.MEALS
    ids = [m["id"] for m in meals]
    assert len(ids) == len(set(ids)), "duplicate meal id"

    os.makedirs(OUT, exist_ok=True)
    for name, data in (("world_ingredients.json", INGREDIENTS), ("world_meals.json", meals)):
        with open(os.path.join(OUT, name), "w", encoding="utf-8", newline="\n") as f:
            json.dump(data, f, ensure_ascii=False, indent=2)
            f.write("\n")
    per = {}
    for m in meals:
        per[m["cuisine"]] = per.get(m["cuisine"], 0) + 1
    print(f"{len(INGREDIENTS)} ingredients, {len(meals)} meals {per}")


if __name__ == "__main__":
    main()
