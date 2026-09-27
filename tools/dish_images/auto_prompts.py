#!/usr/bin/env python3
"""Build image prompts for every dish in the seed, without hand-writing 95.

    python tools/dish_images/auto_prompts.py --show koshari
    python tools/dish_images/auto_prompts.py --count

The four dishes in generate.py were briefed by hand with the
egyptian-dish-imagery skill, researched and corrected against photographs.
That is the right way and it does not scale to 95.

This is the honest second-best: the skill says an ingredient list is the
strongest signal available about how a dish looks, and the seed has one for
every dish. So a prompt is assembled from the real ingredients, the category's
staging convention, and a small table of ingredient appearances lifted from
the skill's own references/ingredient-visuals.md.

**These are weaker than a hand-written brief and should be treated as such.**
A hand-written brief knows that ta'meya must say "not chickpea falafel" twice
or it comes out beige. Assembly cannot know that. Anything generated here is
a draft to look at, not something to publish unseen, and the dishes that
matter most deserve the hand-written treatment.

`generate.py` owns the four hand-written ones and always wins for those ids.
"""

import argparse
import json
import os
import subprocess

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

# Staging per category, condensed from the skill's references/dish-styling.md.
STAGING = {
    "breakfast": ("served in a small round bowl or on a flat plate with torn baladi "
                  "bread always in frame, because these are scooped with bread rather "
                  "than eaten with a fork, on a home kitchen table in morning light"),
    "mainDish": ("served generously on a simple ceramic plate or a metal serving tray, "
                 "home-style rather than architecturally plated, no sauce swooshes and "
                 "no microgreens, with bread or a small mound of plain rice alongside"),
    "soupStew": ("in a deep bowl with the cooking pot visible behind it, gentle steam "
                 "rising, bread on the side, a ladle or spoon resting nearby"),
    "side": ("in a wide shallow bowl or small plate with the ingredients visibly "
             "distinct rather than blended to a paste, a sheen of oil, bread for "
             "scooping if it is a dip"),
    "dessert": ("cut or portioned onto a small plate, any syrup glossy and pooling "
                "slightly at the base, nuts or garnish scattered on top rather than "
                "hidden, on a simple home table"),
}

# Appearance notes for ingredients whose cooked look is not obvious from the
# name, taken from the skill's ingredient-visuals reference. Only ingredients
# that actually change a dish's colour or texture are worth a line.
LOOKS = {
    "okra": "the okra stays as small whole green pods, firm and never mushy",
    "tomato_paste": "the tomato paste deepens the sauce to a rust-red",
    "fava_beans_dried": "the fava beans are brown-skinned and oval, never white cannellini",
    "lentils_brown": "the brown lentils are small and dark, softened into the dish",
    "eggplant": "the eggplant keeps its dark purple-black skin with flesh gone translucent",
    "vermicelli": "the vermicelli strands are toasted visibly browner than the rice",
    "tahini": "the tahini is a pale ivory drizzle, clearly lighter than what it sits on",
    "freekeh": "the freekeh is green-brown cracked wheat with a smoky look",
    "phyllo": "the phyllo is in thin crisp golden layers, visibly separate",
    "semolina": "the semolina crumb is an even pale gold",
    "rice_egyptian": "the rice is short white grains, distinct rather than sticky",
    "chickpeas": "the chickpeas are pale beige-gold and round, holding their shape",
    "parsley": "chopped parsley is scattered raw on top, bright green",
    "coriander_fresh": "chopped fresh coriander is scattered raw on top, bright green",
    "dill": "fine feathery dill is scattered raw on top",
}

NEVER = ("No text, no labels, no watermarks, no plaques, no hands, no people. "
         "No restaurant plating, no marble, no sauce swooshes, no microgreens.")

STYLE = ("Photorealistic food photography on a worn wooden kitchen table, warm "
         "natural light, 45 degree angle, a real Egyptian home kitchen rather "
         "than a studio. Slightly imperfect and a little messy. " + NEVER)


def seed(name):
    out = subprocess.run(["git", "show", "HEAD:seed/seed_data/%s" % name],
                         cwd=ROOT, capture_output=True, check=True)
    return json.loads(out.stdout.decode("utf-8"))


MEALS = [m for m in seed("meals.json")
         if m.get("cost_data_complete") and m.get("nutrition_data_complete")]
ING = {i["id"]: i for i in seed("ingredients.json")}


def build(meal):
    """Assemble one prompt from the dish's own ingredients and category."""
    rows = meal["ingredients"]
    # Salt, oil and water describe nothing visually; drop them so the prompt
    # spends its words on what is actually visible in the bowl.
    skip = {"salt", "water", "black_pepper", "vegetable_oil", "olive_oil"}
    named = [r for r in rows if r["ingredient_id"] not in skip]
    main = named[:8]

    parts = ", ".join(ING[r["ingredient_id"]]["name_en"].lower() for r in main)
    notes = [LOOKS[r["ingredient_id"]] for r in main if r["ingredient_id"] in LOOKS]

    p = ("Egyptian %s. Made with %s." % (meal["name_en"], parts))
    if notes:
        # Each note is already a full clause naming its own ingredient, so
        # they join with semicolons rather than being prefixed. An earlier
        # version glued "The " onto predicates and produced sentences like
        # "The softened and translucent when cooked into a base".
        p += " " + "; ".join(notes) + "."
    p += " " + STAGING.get(meal["category"], STAGING["mainDish"]) + "."
    p += " " + STYLE
    return p


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--show", help="print the prompt for one meal id")
    ap.add_argument("--count", action="store_true")
    a = ap.parse_args()
    if a.count:
        print("%d dishes have complete data" % len(MEALS))
        return
    if a.show:
        m = [x for x in MEALS if x["id"] == a.show]
        if not m:
            raise SystemExit("no meal %r" % a.show)
        print(build(m[0]))
        return
    for m in MEALS:
        print("%-28s %s" % (m["id"], build(m)[:110]))


if __name__ == "__main__":
    main()
