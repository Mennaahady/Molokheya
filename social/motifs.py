#!/usr/bin/env python3
"""Generate a distinct visual mark for every dish, from its own ingredients.

The app has no food photography, so every screen is type on cream and one dish
looks exactly like the next. Food Roulette is five identical pale discs carrying
the same dice glyph. This fills that gap honestly: a motif is an abstract
top-down bowl whose blobs are the dish's actual main ingredients, sized by their
real share of the dish's weight.

So it is not decoration bolted on. Koshari reads as grain-heavy because it is,
and a stew reads as produce over meat because that is what is in the pot. Nothing
here claims to be a photograph, which matters: the landing page promises no
AI-generated shortcuts, and a generated abstract mark keeps that promise in a way
a synthesised photo would not.

Staying on brand: one green stepped through lightness, exactly as the app's five
meal categories are built, plus gold. Gold is reserved for spices, which are
always the smallest quantity in a recipe, so the rule that gold is a small accent
and never a large fill enforces itself.

    python social/motifs.py --sheet          # all 95, to judge as a set
    python social/motifs.py --meal koshari

Designed to be ported to Dart. See PORTING at the bottom.
"""

import argparse
import colorsys
import json
import math
import os
import random
import sys

from PIL import Image, ImageChops, ImageDraw

SEED_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                        "seed", "seed_data")

# The app's five category tones share hue 145 and saturation 0.63 and differ only
# in lightness. The eight ingredient tints extend that same ramp, so a motif can
# never introduce a colour the brand does not already own.
HUE, SAT = 145 / 360, 0.63
GOLD = (244, 197, 66)
BOWL = (226, 236, 227)
RIM = (205, 222, 208)

# A wide lightness spread on purpose. A narrow one made every dish a single green
# smudge at thumbnail size, which is the size that actually matters in a list.
CATEGORY_LIGHTNESS = {
    "dairy": 0.74,
    "breadGrain": 0.63,
    "pantry": 0.52,
    "produce": 0.43,
    "legume": 0.35,
    "fish": 0.28,
    "meatPoultry": 0.21,
}
SPICE = "spice"  # gold, always

# Mirrors the nutrition gate in render_cards.py. Kept as literals rather than
# imported, because that module is a CLI and this one must stay importable.
FRYING_FATS = {"vegetable_oil", "ghee_samna"}
FRYING_BATH_GRAMS = 200


def tint(category):
    if category == SPICE:
        return GOLD
    lightness = CATEGORY_LIGHTNESS.get(category, 0.44)
    r, g, b = colorsys.hls_to_rgb(HUE, lightness, SAT)
    return (int(r * 255), int(g * 255), int(b * 255))


def load():
    with open(os.path.join(SEED_DIR, "meals.json"), encoding="utf-8") as f:
        meals = json.load(f)
    with open(os.path.join(SEED_DIR, "ingredients.json"), encoding="utf-8") as f:
        ingredients = {i["id"]: i for i in json.load(f)}
    return meals, ingredients


def composition(meal, ing_index, limit=4):
    """The dish as (category, share of total weight), heaviest first.

    Spices are pulled out of the weight race and given a fixed small share: by
    grams they round to nothing, but they are what makes Egyptian food taste
    Egyptian, so the motif should show one.
    """
    weights, spice = [], False
    for item in meal["ingredients"]:
        ing = ing_index[item["ingredient_id"]]
        per_unit = ing.get("grams_per_unit", {}).get(item["unit"],
                                                     1 if item["unit"] == "g" else 0)
        grams = item["quantity"] * per_unit
        if ing["category"] == SPICE:
            spice = True
        elif item["ingredient_id"] in FRYING_FATS and grams >= FRYING_BATH_GRAMS:
            # A frying bath is equipment, not an ingredient. Counting it made
            # Ta'meya read as 46 percent pantry, which is the same mistake that
            # made it read as 1304 calories a serving before commit 856510d.
            continue
        elif grams > 0:
            weights.append((grams, ing["category"]))

    weights.sort(reverse=True)
    weights = weights[:limit]
    total = sum(w for w, _ in weights) or 1
    parts = [(cat, w / total) for w, cat in weights]
    if spice:
        parts.append((SPICE, 0.08))
    return parts


def blob(draw, cx, cy, radius, color, rnd, wobble=0.16):
    """A circle with two low-frequency perturbations, so it reads organic.

    A plain circle makes the whole set look like a chart; too much wobble makes it
    look like clipart. Two harmonics at this amplitude is the band that reads as
    food without reading as a cartoon.
    """
    k1, k2 = rnd.choice([(2, 3), (3, 4), (2, 5), (3, 5)])
    p1, p2 = rnd.uniform(0, math.tau), rnd.uniform(0, math.tau)
    a = wobble * rnd.uniform(0.7, 1.2)
    b = wobble * rnd.uniform(0.25, 0.5)

    points = []
    for i in range(96):
        t = i / 96 * math.tau
        r = radius * (1 + a * math.sin(k1 * t + p1) + b * math.sin(k2 * t + p2))
        points.append((cx + r * math.cos(t), cy + r * math.sin(t)))
    draw.polygon(points, fill=color)


def motif(meal, ing_index, size=256, supersample=4):
    """Return an RGBA motif for one dish. Deterministic: same dish, same mark."""
    s = size * supersample
    pad = s * 0.03
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    ImageDraw.Draw(img).ellipse([pad, pad, s - pad, s - pad], fill=BOWL + (255,))

    # Seeded on the meal id, so two dishes with the same category signature still
    # get different compositions. 55 of the 95 signatures are distinct; the seed
    # covers the rest.
    rnd = random.Random(meal["id"])
    parts = composition(meal, ing_index)

    # Blobs go on their own layer and are then clipped to the bowl. Letting them
    # spill produced a splat with no silhouette; clipping is what turns the set
    # into marks that read as one system.
    layer = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    golden = math.pi * (3 - math.sqrt(5))
    start = rnd.uniform(0, math.tau)

    # Largest first so a heavy ingredient cannot bury a light one, and so the
    # proportions stay legible rather than being overpainted.
    order = sorted(range(len(parts)), key=lambda i: -parts[i][1])
    for rank, i in enumerate(order):
        category, share = parts[i]
        t = (rank + 0.35) / max(len(parts), 1)
        dist = s * 0.21 * math.sqrt(t) * rnd.uniform(0.8, 1.15)
        angle = start + rank * golden
        cx = s / 2 + dist * math.cos(angle)
        cy = s / 2 + dist * math.sin(angle)
        # Small constant, large proportional term: share drives the size, which is
        # the honest part of the mark.
        radius = s * 0.055 + s * 0.30 * math.sqrt(share)
        blob(d, cx, cy, radius, tint(category) + (255,), rnd)

    mask = Image.new("L", (s, s), 0)
    inset = pad + s * 0.018
    ImageDraw.Draw(mask).ellipse([inset, inset, s - inset, s - inset], fill=255)
    img.paste(layer, (0, 0), ImageChops.multiply(layer.split()[3], mask))

    ImageDraw.Draw(img).ellipse([pad, pad, s - pad, s - pad], outline=RIM + (255,),
                                width=int(s * 0.016))
    return img.resize((size, size), Image.LANCZOS)


def sheet(meals, ing_index, path, cols=10, cell=150):
    grid = Image.new("RGB", (cols * cell, ((len(meals) + cols - 1) // cols) * cell),
                     (255, 248, 238))
    for i, meal in enumerate(meals):
        m = motif(meal, ing_index, size=cell - 12)
        grid.paste(m, ((i % cols) * cell + 6, (i // cols) * cell + 6), m)
    grid.save(path)
    return path


def main():
    ap = argparse.ArgumentParser(description="Generate dish motifs.")
    ap.add_argument("--meal", help="a single meal id")
    ap.add_argument("--sheet", action="store_true", help="contact sheet of all 95")
    ap.add_argument("--size", type=int, default=256)
    ap.add_argument("--out", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "out"))
    args = ap.parse_args()

    meals, ing_index = load()
    os.makedirs(args.out, exist_ok=True)

    if args.sheet:
        print(sheet(meals, ing_index, os.path.join(args.out, "_motifs.png")))
        return

    by_id = {m["id"]: m for m in meals}
    if args.meal not in by_id:
        sys.exit("pass --sheet, or --meal with one of: %s" % ", ".join(sorted(by_id)[:6]))
    p = os.path.join(args.out, "motif-%s.png" % args.meal)
    motif(by_id[args.meal], ing_index, args.size).save(p)
    print(p)


# PORTING
#
# In Dart this is a CustomPainter and needs no assets and no network. The pieces:
#
#   tint()         -> HSLColor.fromAHSL(1, 145, 0.63, lightness).toColor()
#   composition()  -> the same weight sort; Meal already carries its ingredients
#   blob()         -> Path()..addPolygon(points, true), same two harmonics
#   Random(id)     -> Random(mealId.hashCode) gives the same stability guarantee
#
# Sizes are all fractions of the canvas, so one painter serves the Food Roulette
# disc, the meal card thumbnail and the meal detail header without retuning.
# Paint it behind the existing type rather than beside it: at low opacity it also
# solves the empty-state problem on the planner and the shopping list.

if __name__ == "__main__":
    main()
