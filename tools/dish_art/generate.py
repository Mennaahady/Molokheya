#!/usr/bin/env python3
"""Draw every dish as a flat SVG illustration, from its own ingredients.

    python tools/dish_art/generate.py --dish koshari
    python tools/dish_art/generate.py --all
    python tools/dish_art/generate.py --sheet        # one contact sheet

Writes 900x900 SVGs to landing/assets/dishes/.

WHY VECTOR AND NOT PHOTOGRAPHY
------------------------------
A generated photograph fails by being a plausible picture of the WRONG dish,
and this project spent a day proving it: ta'meya came out as Levantine
chickpea falafel, ful came out with koshari's fried onions, koshari came out
with no fried onions at all, and molokheya came out as chicken stew.

Here the mapping is deterministic. Rice draws as rice grains because the code
says so. There is no model to be confidently wrong, no per-image cost, no
quota, and the result is a few KB that scales to any size. It also sidesteps
the landing page's own claim about shortcuts, because nothing here pretends
to be a photograph of food.

HOW A DISH IS COMPOSED
----------------------
Every illustration is the same four layers, which is what makes ninety-five of
them read as one set rather than ninety-five drawings:

    shadow  ->  vessel  ->  base fill  ->  components  ->  garnish

The vessel comes from the dish's category, and the components come from its
real ingredient list in the seed. An ingredient with no painter is simply not
drawn, which is better than drawing it wrong.

Scatter is random but SEEDED ON THE DISH ID, so a dish looks the same every
run. Regenerating must not churn ninety-five files in git for no reason.

Colours are parsed out of app/lib/core/theme/app_theme.dart, so the artwork
cannot drift from the app the way social/brand.py's category ramp did.
"""

import argparse
import json
import math
import os
import random
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from style import (TAU, Shapes, e, shade, closed, blob, piece, gloss, lump,
                   scatter, grid)

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "landing", "assets", "dishes")
W = H = 900
CX = CY = 450


def palette():
    """Read the brand colours from the app rather than restating them."""
    src = open(os.path.join(ROOT, "app/lib/core/theme/app_theme.dart"),
               encoding="utf-8").read()
    want = ("primaryGreen", "greenText", "secondaryGreen", "accentGold",
            "cream", "surfaceLight", "darkColor")
    out = {}
    for name in want:
        m = re.search(r"static const Color %s = Color\(0x[fF]{2}([0-9a-fA-F]{6})\)" % name, src)
        if not m:
            raise SystemExit("could not read %s from app_theme.dart" % name)
        out[name] = "#" + m.group(1).upper()
    return out


P = palette()

# Food colours. These are not brand tokens and have no business in the app
# theme: they are what the food looks like. Kept together so the whole set
# can be tuned at once.
FOOD = {
    "rice": "#FBF5E6", "rice_dark": "#CDB88C",
    "lentil": "#6E5A33", "chickpea": "#E3C88A", "pasta": "#EFD79E",
    "sauce": "#C1432A", "sauce_light": "#D9603F", "tomato": "#CE3B24",
    "fava": "#7E6435", "bean_white": "#EFE6CE",
    "greens": "#3E7A42", "greens_dark": "#2E5C31", "herb": "#4E9A4E",
    "meat": "#7A4A2C", "meat_dark": "#5E3720", "chicken": "#D9B877",
    "onion_fried": "#C98A3C", "egg_white": "#FDF8EC", "yolk": "#E9A72C",
    "bread": "#E4C48E", "nut": "#C8A46B", "milk": "#F6EFE1",
    "syrup": "#B9772C", "aubergine": "#4A3352", "okra": "#5E8C3A",
    "potato": "#E0C288", "cheese": "#F3ECD8", "fish": "#E2D5BC",
    "pastry": "#E3D0A8", "rice_brown": "#B0763A",
}

# Which painter runs for which seed ingredient. Anything not listed is not
# drawn: an ingredient nobody can see in the bowl should not invent a shape.
# Which painter runs for which seed ingredient. Anything not listed is not
# drawn: an ingredient nobody can SEE in the bowl should not invent a shape,
# which is why salt, cumin, oil, vinegar and the spices are absent on purpose.
#
# **Every id here is copied from the seed, not guessed.** The first version
# guessed 24 of them wrong, including rice_egyptian for rice, lentils_brown
# for brown_lentils and macaroni for pasta_macaroni, so koshari drew an empty
# bowl. assert_ids_exist() below fails the build if that happens again.
PAINTERS = {
    "rice": "grains", "vermicelli": "strands", "bulgur": "crumb",
    "wheat_berries": "rounds", "freekeh": "crumb", "orzo_pasta": "grains",
    "brown_lentils": "dots", "pasta_macaroni": "tubes",
    "chickpeas_canned": "rounds",
    "fava_beans_dried": "beans", "white_beans_dried": "beans_pale",
    "black_eyed_peas_dried": "beans_pale", "green_beans": "pods",
    "okra": "pods", "eggplant": "cubes_dark", "potato": "cubes_pale",
    "zucchini": "cubes_green", "carrot": "cubes_orange", "turnip": "cubes_pale",
    "cucumber": "cubes_green", "green_pepper": "cubes_green",
    "tomato": "sauce_pool", "tomato_paste": "sauce_pool",
    "onion": "slivers", "garlic": "flecks", "olives": "dots_dark",
    "parsley": "herbs", "coriander_fresh": "herbs", "dill": "herbs",
    "molokhia_leaves": "puree_green",
    "ground_beef": "mince", "beef_cubes": "chunks", "beef_liver": "mince",
    "rabbit_meat": "chunks", "sausage_sujuk": "chunks", "basturma": "mince",
    "chicken_whole": "poultry", "pigeon": "poultry",
    "white_fish": "fillet", "shrimp": "shrimp",
    "eggs": "egg", "milk": "milk_base", "tahini": "milk_base",
    "nuts_mixed": "nuts", "pine_nuts": "nuts", "desiccated_coconut": "crumb",
    "raisins": "dots_dark", "date_paste": "dots_dark",
    "semolina": "crumb", "cornstarch": "milk_base",
    "kunafa_dough": "strands_gold", "bread_baladi": "bread_pieces",
    "white_cheese": "cheese_crumbs",
    "cabbage": "rolls", "grape_leaves": "rolls_green",
    "sesame_seeds": "flecks",
}


def assert_ids_exist():
    """Fail loudly if a painter is keyed on an ingredient that is not there.

    A wrong id is silent: the painter simply never runs and the dish comes out
    an empty bowl, which looks like a styling problem rather than a typo. That
    happened to 24 ids on the first pass.
    """
    ghosts = sorted(set(PAINTERS) - set(ING))
    if ghosts:
        raise SystemExit("painter ids not present in the seed: %s" % ", ".join(ghosts))
    # A DISH_ART key nobody can match is the same silent failure one level up:
    # the override never fires and the dish quietly falls back to assembly.
    absent = sorted(set(DISH_ART) - {m["id"] for m in MEALS})
    if absent:
        raise SystemExit("DISH_ART ids not present in the seed: %s" % ", ".join(absent))
    buried = ["%s: %s hides what is listed before it" % (k, c)
              for k, v in sorted(DISH_ART.items())
              for i, c in enumerate(v) if c in COVERS and i > 0]
    if buried:
        raise SystemExit("DISH_ART draws in order, so: " + "; ".join(buried))

# Dishes whose FORM is not their ingredient list, exactly as with the photo
# prompts. Ta'meya's ingredients are fava beans and herbs, so assembly drew
# scattered raw beans; the dish is fried patties. Molokheya's list includes a
# whole chicken, so assembly put a chicken in the middle of the puree, when
# the chicken is served on a separate plate and never in the green.
#
# An override replaces the derived painters entirely. Keep the list short:
# every entry is a dish assembly could not reason its way to, not a dish
# somebody fancied redrawing.
DISH_ART = {
    "taameya":           ["patties"],
    "taameya_bil_furn":  ["patties"],
    "molokhia_chicken":  ["puree_green", "flecks"],
    "molokhia_bil_zeit": ["puree_green", "flecks"],
    "koshari":           ["grains", "dots", "tubes", "rounds", "sauce_small", "onion_pile"],
    "ful_medames":       ["beans", "oil_pool", "tomato_dice", "herbs"],
    "bessara":           ["puree_green", "slivers"],
    "hawawshi":          ["bread_stuffed"],
    "fiteer_meshaltet":  ["bread_round"],
    "kunafa_bel_ashta":  ["strands_gold", "nuts"],
    "kunafa_bil_mikassarat": ["strands_gold", "nuts"],
    "om_ali":            ["milk_base", "bread_pieces", "nuts", "dots_dark"],
    "basbousa":          ["crumb", "nuts"],
    "basbousa_bil_asal": ["crumb", "nuts"],
    "mehalabiya":        ["milk_base", "nuts"],
    "mehalabiya_bel_asal": ["milk_base", "nuts"],
    "balouza":           ["milk_base", "nuts"],
    "roz_bel_laban":     ["milk_base", "grains", "nuts"],
    "macarona_bechamel": ["milk_base", "tubes", "mince"],
    "kofta_meshwiya":    ["grains", "skewers", "herbs"],
    "sayadeya":          ["grains_brown", "fillet", "slivers"],
    "shorbet_ads":       ["puree_gold", "flecks"],
}

# Painters that fill the whole dish. Anything drawn before one of these is
# invisible, so they belong first in a DISH_ART list or not at all.
COVERS = {"milk_base", "puree_green", "puree_gold", "crumb", "sauce_pool",
          "bread_round", "bread_stuffed"}

# What shows between the pieces, keyed by whatever is laid down first.
BASE = {"grains_brown": "#8E5F2E"}

DEEP_BOWL = {"soupStew"}
FLAT_PLATE = {"side", "dessert"}


def xml_text(s):
    """Escape a dish name for an attribute. "Sayadeya (Fish & Rice)" made
    the whole file invalid XML and the browser just showed a broken-image
    icon, with no error anywhere - so validate_all() now parses every one."""
    return (s.replace("&", "&amp;").replace("<", "&lt;")
             .replace(">", "&gt;").replace('"', "&quot;"))


def seed_file(name):
    out = subprocess.run(["git", "show", "HEAD:seed/seed_data/%s" % name],
                         cwd=ROOT, capture_output=True, check=True)
    return json.loads(out.stdout.decode("utf-8"))


MEALS = [m for m in seed_file("meals.json")
         if m.get("cost_data_complete") and m.get("nutrition_data_complete")]
ING = {i["id"]: i for i in seed_file("ingredients.json")}


# ------------------------------------------------------------------ staging
# The tabletop the reference style got right: cream cloth, a napkin corner, a
# rimmed plate with a shadow under it, one small side bowl and one accent.
# Keeping that composition is deliberate - it is the part of the reference
# that worked. What changes is what goes ON the plate.
#
# Savoury dishes get the brand green rim, desserts get the gold one. That is
# the whole Molokheya personalisation and it costs nothing: the set reads as
# one family, and the sweet half is visibly its own thing.

TABLE = "#EDE6D8"
ACCENTS = {"breakfast": "bread", "mainDish": "lemon", "soupStew": "spoon",
           "side": "chilli", "dessert": "sprig"}

SOFT = ('<filter id="soft" x="-20%" y="-20%" width="140%" height="140%">'
        '<feGaussianBlur stdDeviation="9"/></filter>')


def napkin(col):
    col = shade(col, 1.14)   # softened: at 72px a saturated corner shouts
    """Folded cloth in the top-left corner, with a dashed stitch inset."""
    d = closed([(-40, -40), (206, -40), (150, 150), (-40, 198)])
    return ('<g opacity="0.88"><path d="%s" fill="%s"/>'
            '<path d="%s" fill="none" stroke="#FFFFFF" stroke-width="3" '
            'stroke-dasharray="12 10" opacity="0.55" '
            'transform="translate(22 22) scale(0.84)"/></g>' % (d, col, d))


def side_bowl(x, y, r, fill, rim):
    """A small dish off to the side, so the plate is not alone on the cloth."""
    return ('<g><ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="#1B1B1B" opacity="0.10"/>'
            '<circle cx="%s" cy="%s" r="%s" fill="#FFFFFF"/>'
            '<circle cx="%s" cy="%s" r="%s" fill="none" stroke="%s" stroke-width="3.4"/>'
            '<circle cx="%s" cy="%s" r="%s" fill="%s"/>%s</g>'
            % (e(x + 5), e(y + 8), e(r), e(r * 0.94),
               e(x), e(y), e(r),
               e(x), e(y), e(r * 0.8), rim,
               e(x), e(y), e(r * 0.68), fill,
               gloss(x - r * 0.3, y - r * 0.34, r * 0.28, r * 0.15, -35, 0.34)))


def accent(kind, rng, x, y, sh):
    """One small drawn thing beside the plate."""
    if kind == "lemon":
        g = [piece(blob(rng, x, y, 46, 0.04, 11, 0.6), "#EFCB46", 3)]
        g.append('<path d="M%s %s a46 27 0 0 0 92 0Z" fill="#FBEFA8"/>'
                 % (e(x - 46), e(y)))
        for i in range(4):
            a = math.pi + (i + 1) * math.pi / 5
            g.append('<path d="M%s %s L%s %s" stroke="#FFFFFF" stroke-width="2.6" '
                     'opacity="0.85"/>'
                     % (e(x), e(y), e(x + math.cos(a) * 42), e(y + math.sin(a) * 25)))
        return "".join(g)
    if kind == "sprig":
        g = ['<path d="M%s %s q32 26 66 36" fill="none" stroke="%s" stroke-width="4" '
             'stroke-linecap="round"/>' % (e(x - 36), e(y - 24), FOOD["greens_dark"])]
        for i in range(6):
            t = i / 5.0
            g.append(sh.place(leaf(15, FOOD["herb"]),
                              x - 36 + 66 * t, y - 24 + 36 * (t ** 1.4),
                              -34 + i * 23))
        return "".join(g)
    if kind == "chilli":
        g = [piece("M%s %s q46 -8 70 28 q-28 21 -70 -4Z" % (e(x - 36), e(y + 4)),
                   "#C8341F", 3)]
        g.append('<path d="M%s %s q-13 -15 -24 -15" fill="none" stroke="%s" '
                 'stroke-width="5" stroke-linecap="round"/>'
                 % (e(x - 36), e(y + 4), FOOD["greens_dark"]))
        return "".join(g)
    if kind == "spoon":
        return ('<g transform="rotate(26 %s %s)">'
                '<ellipse cx="%s" cy="%s" rx="27" ry="35" fill="#DEE2E7" stroke="#B4BBC3" '
                'stroke-width="2.6"/>'
                '<rect x="%s" y="%s" width="12" height="98" rx="6" fill="#DEE2E7" '
                'stroke="#B4BBC3" stroke-width="2.6"/>%s</g>'
                % (e(x), e(y), e(x), e(y), e(x - 6), e(y + 28),
                   gloss(x - 8, y - 11, 9, 16, -18, 0.6)))
    g = [piece(blob(rng, x, y, 58, 0.06, 13), FOOD["bread"], 3)]
    for bx, by in scatter(rng, 10, x, y, 0, 42):
        g.append('<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="%s" opacity="0.35"/>'
                 % (e(bx), e(by), e(rng.uniform(4, 8)), e(rng.uniform(3, 6)),
                    FOOD["syrup"]))
    g.append(gloss(x - 18, y - 20, 18, 10, -35, 0.3))
    return "".join(g)


def stage(meal, rng):
    """Table, napkin and plate. Returns the svg, the food radius and the rim."""
    cat = meal["category"]
    rim = P["accentGold"] if cat == "dessert" else P["primaryGreen"]
    deep = cat in DEEP_BOWL
    r_out = 400 if deep else (418 if cat in FLAT_PLATE else 412)
    r_food = 330 if deep else (352 if cat in FLAT_PLATE else 344)

    g = ['<rect width="%d" height="%d" fill="%s"/>' % (W, H, TABLE),
         napkin(rim),
         # the cloth is not perfectly flat; one soft fold stops it reading as
         # a swatch, without reaching for the noise filter that ruined the
         # reference's food
         '<path d="M0 %d Q%d %d %d %d L%d %d L0 %d Z" fill="#000000" opacity="0.03"/>'
         % (H - 160, W // 2, H - 220, W, H - 130, W, H, H),
         '<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="#1B1B1B" opacity="0.14" '
         'filter="url(#soft)"/>' % (e(CX + 10), e(CY + 20), e(r_out + 6), e(r_out - 2)),
         '<circle cx="%s" cy="%s" r="%s" fill="#FFFFFF"/>' % (e(CX), e(CY), e(r_out)),
         '<circle cx="%s" cy="%s" r="%s" fill="none" stroke="%s" stroke-width="7"/>'
         % (e(CX), e(CY), e(r_out - 17), rim),
         '<circle cx="%s" cy="%s" r="%s" fill="none" stroke="%s" stroke-width="3" '
         'opacity="0.5"/>' % (e(CX), e(CY), e(r_out - 32), rim)]
    if deep:                       # a bowl reads as depth: one inner wall ring
        g.append('<circle cx="%s" cy="%s" r="%s" fill="#F1F1EE"/>'
                 % (e(CX), e(CY), e(r_food + 20)))
    g.append(gloss(CX - r_out * 0.5, CY - r_out * 0.56, r_out * 0.3, r_out * 0.12,
                   -38, 0.55))
    return "".join(g), r_food, rim


def garnish(meal, rng, rim, sh):
    """Side bowl and accent, drawn last so they sit over the plate's shadow."""
    cat = meal["category"]
    fill = {"breakfast": FOOD["milk"], "mainDish": FOOD["rice"],
            "soupStew": FOOD["bread"], "side": FOOD["sauce"],
            "dessert": FOOD["milk"]}.get(cat, FOOD["rice"])
    return side_bowl(W - 64, 66, 56, fill, rim) + accent(
        ACCENTS.get(cat, "lemon"), rng, 84, H - 80, sh)


# ------------------------------------------------------------------ painters
# One branch per ingredient appearance. The rule for every one of them: a
# drawn object with its own outline and one highlight, never a fill with a
# texture laid over it. That is the whole difference from the reference,
# whose rice read as chocolate sprinkles because it was noise rather than
# ninety drawn grains.
#
# Each painter builds a few VARIANTS at the origin and places them with
# sh.place(). Variants keep the repetition from showing; instancing keeps
# the file small. Anything drawn once - a puree, a round of bread - is
# written out in full, because a <use> would cost more than it saves.


def variants(rng, n, fn):
    """n distinct versions of one small object, all drawn at the origin."""
    return [fn() for _ in range(n)]


def paint(kind, rng, r, sh):
    g = []
    cx, cy = CX, CY

    if kind in ("grains", "grains_brown"):     # rice
        col = FOOD["rice"] if kind == "grains" else FOOD["rice_brown"]
        vs = ['<ellipse rx="%s" ry="%s" fill="%s" stroke="%s" stroke-width="1.2"/>'
              '<ellipse cx="-1.6" cy="-1.2" rx="4.6" ry="1.4" fill="#FFFFFF" opacity="0.5"/>'
              % (e(rng.uniform(9.5, 11.5)), e(rng.uniform(4, 4.9)), col, shade(col, 0.78))
              for _ in range(7)]
        for x, y in scatter(rng, 340, cx, cy, 0, r * 0.95):
            g.append(sh.place(rng.choice(vs), x, y, rng.randint(0, 179)))

    elif kind == "strands":                    # toasted vermicelli
        col = FOOD["onion_fried"]
        vs = ['<path d="M-17 0 q16 %s 34 0" fill="none" stroke="%s" stroke-width="5.4" '
              'stroke-linecap="round"/>' % (d, c)
              for d in (-9, 9) for c in (col, shade(col, 0.82), shade(col, 1.14))]
        for x, y in scatter(rng, 54, cx, cy, 0, r * 0.88):
            g.append(sh.place(rng.choice(vs), x, y, rng.randint(0, 179)))

    elif kind == "dots":                       # brown lentils
        col = FOOD["lentil"]
        vs = [piece(blob(rng, 0, 0, 7.6, 0.16, 7), col, 1.3)
              + gloss(-2.2, -2.4, 2.6, 1.6, -35, 0.42) for _ in range(6)]
        for x, y in scatter(rng, 88, cx, cy, 0, r * 0.9):
            g.append(sh.place(rng.choice(vs), x, y, rng.randint(0, 179)))

    elif kind == "dots_dark":                  # raisins, dates, olives
        col = FOOD["syrup"]
        vs = [piece(blob(rng, 0, 0, 10, 0.2, 8, 0.82), col, 1.6)
              + gloss(-3, -3.4, 3.4, 2, -35, 0.4) for _ in range(5)]
        for x, y in scatter(rng, 20, cx, cy, 0, r * 0.82):
            g.append(sh.place(rng.choice(vs), x, y, rng.randint(0, 179)))

    elif kind == "rounds":                     # chickpeas
        col = FOOD["chickpea"]
        vs = [lump(rng, 0, 0, 15, col, 0.07, 11, 0.93, 2, 0.4)
              + '<path d="M4 -5 q5 5 0 10" fill="none" stroke="%s" stroke-width="1.5" '
                'opacity="0.5"/>' % shade(col, 0.7) for _ in range(5)]
        for x, y in scatter(rng, 22, cx, cy, 0, r * 0.86):
            g.append(sh.place(rng.choice(vs), x, y, rng.randint(0, 179)))

    elif kind == "tubes":                      # elbow macaroni, visibly hollow
        col = FOOD["pasta"]
        v = ('<rect x="-18" y="-9.5" width="36" height="19" rx="9.5" fill="%s" '
             'stroke="%s" stroke-width="2"/>'
             '<ellipse cx="15" cy="0" rx="4.4" ry="8" fill="%s"/>'
             '<rect x="-13" y="-6" width="22" height="3.6" rx="1.8" fill="#FFFFFF" '
             'opacity="0.45"/>' % (col, shade(col, 0.68), shade(col, 0.58)))
        for x, y in scatter(rng, 24, cx, cy, 0, r * 0.84):
            g.append(sh.place(v, x, y, rng.randint(0, 179)))

    elif kind in ("beans", "beans_pale"):      # fava / white beans, kidney-shaped
        col = FOOD["fava"] if kind == "beans" else FOOD["bean_white"]
        vs = [piece(kidney(0, 0, 15, 10), col, 1.8)
              + '<path d="M-9 6 q9 4 18 0" fill="none" stroke="%s" stroke-width="1.6" '
                'opacity="0.75"/>' % shade(col, 0.66)
              + gloss(-4, -4, 5.4, 2.6, -30, 0.4) for _ in range(4)]
        for x, y in scatter(rng, 66 if kind == "beans" else 52, cx, cy, 0, r * 0.92):
            g.append(sh.place(rng.choice(vs), x, y, rng.randint(0, 179)))

    elif kind == "pods":                       # okra, green beans: tapered
        vs = [pod(46, 13, FOOD["okra"])]
        for x, y in grid(rng, 26, cx, cy, r * 0.84, 62):
            g.append(sh.place(vs[0], x, y, rng.randint(0, 359)))

    elif kind.startswith("cubes"):
        col = {"cubes_dark": FOOD["aubergine"], "cubes_pale": FOOD["potato"],
               "cubes_green": FOOD["okra"], "cubes_orange": "#D98B3A"}[kind]
        vs = [piece(blob(rng, 0, 0, 25, 0.14, 6, 0.9, rng.uniform(0, 1)), col, 2.6)
              + gloss(-7, -8, 8, 5, -35, 0.34) for _ in range(5)]
        for x, y in scatter(rng, 17, cx, cy, 0, r * 0.82):
            g.append(sh.place(rng.choice(vs), x, y, rng.randint(0, 89)))

    elif kind == "slivers":                    # crispy fried onion
        col = FOOD["onion_fried"]
        vs = ['<path d="M-15 0 q13 -11 30 -2" fill="none" stroke="%s" stroke-width="%s" '
              'stroke-linecap="round"/>' % (c, e(w))
              for c in (col, shade(col, 0.74), shade(col, 1.18)) for w in (4.2, 5.4, 6.4)]
        for x, y in scatter(rng, 42, cx, cy, r * 0.05, r * 0.72):
            g.append(sh.place(rng.choice(vs), x, y, rng.randint(0, 359)))

    elif kind == "onion_pile":                 # koshari's signature
        # Scattered evenly it is texture; koshari's fried onion is a PILE
        # heaped on the sauce, and that heap is how the dish is recognised.
        col = FOOD["onion_fried"]
        vs = ['<path d="M-15 0 q13 -11 30 -2" fill="none" stroke="%s" stroke-width="%s" '
              'stroke-linecap="round"/>' % (c, e(w))
              for c in (col, shade(col, 0.66), shade(col, 0.82), shade(col, 1.16))
              for w in (4.6, 6, 7.4)]
        for x, y in scatter(rng, 74, cx + 4, cy - 6, 0, r * 0.34):
            g.append(sh.place(rng.choice(vs), x, y, rng.randint(0, 359)))

    elif kind == "oil_pool":                   # ful: olive oil, not tomato sauce
        # Ful is dressed with a well of olive oil and a scatter of diced
        # tomato. A pool of red sauce over it is a different dish.
        g.append(piece(blob(rng, cx + 6, cy - 4, r * 0.3, 0.1, 13), "#C7A63A", 0, 1, op="0.55"))
        g.append(gloss(cx - r * 0.06, cy - r * 0.12, r * 0.11, r * 0.05, -35, 0.4))
        for x, y in scatter(rng, 16, cx, cy, 0, r * 0.68):
            g.append('<circle cx="%s" cy="%s" r="%s" fill="#E8C84A" opacity="0.4"/>'
                     % (e(x), e(y), e(rng.uniform(3, 6.5))))

    elif kind == "tomato_dice":
        col = FOOD["tomato"]
        vs = [piece(blob(rng, 0, 0, 12, 0.14, 6, 0.92, rng.uniform(0, 1)), col, 1.8)
              + gloss(-3.5, -4, 4, 2.4, -35, 0.36) for _ in range(5)]
        for x, y in scatter(rng, 20, cx, cy, 0, r * 0.72):
            g.append(sh.place(rng.choice(vs), x, y, rng.randint(0, 89)))

    elif kind == "mince":
        vs = [piece(blob(rng, 0, 0, 8, 0.24, 7), c, 1.2)
              for c in (FOOD["meat"], FOOD["meat_dark"], shade(FOOD["meat"], 1.15))
              for _ in range(2)]
        for x, y in scatter(rng, 72, cx, cy, 0, r * 0.84):
            g.append(sh.place(rng.choice(vs), x, y, rng.randint(0, 179)))

    elif kind == "chunks":
        col = FOOD["meat"]
        vs = [piece(blob(rng, 0, 0, 32, 0.13, 9, 0.88), col, 3)
              + gloss(-9, -11, 11, 6, -35, 0.3)
              + "".join('<path d="M-11 %s l22 8" stroke="%s" stroke-width="3" '
                        'opacity="0.45" stroke-linecap="round"/>'
                        % (-6 + i * 13, shade(col, 0.55)) for i in range(2))
              for _ in range(4)]
        for x, y in scatter(rng, 12, cx, cy, 0, r * 0.74):
            g.append(sh.place(rng.choice(vs), x, y, rng.randint(0, 89)))

    elif kind == "skewers":                    # grilled kofta
        col = FOOD["meat_dark"]
        rod = ('<rect x="%s" y="-4" width="%s" height="8" rx="4" fill="#CBD0D6" '
               'stroke="#A4ABB3" stroke-width="1.6"/>' % (e(-r * 0.92), e(r * 1.84)))
        log = (piece("M%s -18 h%s a18 18 0 0 1 0 36 h%s a18 18 0 0 1 0 -36 Z"
                     % (e(-r * 0.74), e(r * 1.48), e(-r * 1.48)), col, 3)
               + "".join('<path d="M%s -13 l-7 26" stroke="%s" stroke-width="3.4" '
                         'opacity="0.45" stroke-linecap="round"/>'
                         % (e(-r * 0.66 + i * r * 0.16), shade(col, 0.6))
                         for i in range(9))
               + gloss(-r * 0.2, -9, r * 0.3, 4, 0, 0.2))
        cube = piece(blob(rng, 0, 0, 19, 0.12, 6, 0.95), FOOD["meat"], 2.4)
        for i in range(4):
            y = cy - 96 + i * 64
            g.append(sh.place(rod, cx, y))
            if i < 3:
                g.append(sh.place(log, cx, y))
            else:                              # one skewer of onion and pepper
                for k in range(7):
                    g.append(sh.place(cube, cx - r * 0.6 + k * r * 0.2, y,
                                      rng.randint(0, 89)))

    elif kind == "puree_gold":                 # lentil soup, smooth and golden
        col = "#D99A2B"
        g.append(piece(blob(rng, cx, cy, r * 0.96, 0.04, 17), col, 3, 0.66))
        for i in range(3):
            g.append('<path d="M%s %s q%s %s %s 0" fill="none" stroke="%s" '
                     'stroke-width="%s" opacity="0.28" stroke-linecap="round"/>'
                     % (e(cx - r * 0.58), e(cy - 50 + i * 52), e(r * 0.29),
                        rng.choice([-28, 28]), e(r * 1.16), shade(col, 1.3),
                        e(rng.uniform(7, 13))))

    elif kind == "poultry":
        col = FOOD["chicken"]
        for i, (x, y) in enumerate([(cx - 62, cy + 16), (cx + 58, cy - 28)]):
            g.append(piece(blob(rng, x, y, 76, 0.1, 11, 0.76, i * 1.1), col, 3.2))
            g.append(gloss(x - 23, y - 25, 27, 13, -35, 0.32))
            g.append('<path d="M%s %s q27 -17 54 0" fill="none" stroke="%s" '
                     'stroke-width="3" opacity="0.4"/>'
                     % (e(x - 27), e(y + 6), shade(col, 0.62)))

    elif kind == "fillet":                     # fried fish, and no cartoon eye
        v = fish(120, 41, FOOD["fish"])
        for i, (x, y) in enumerate([(cx - 26, cy - 58), (cx + 18, cy + 62)]):
            g.append(sh.place(v, x, y, -14 + i * 26))

    elif kind == "shrimp":
        col = "#E08A5E"
        v = ('<path d="M0 -20 a22 22 0 1 1 -1 0" fill="none" stroke="%s" '
             'stroke-width="13" stroke-linecap="round"/>'
             '<path d="M0 -20 a22 22 0 1 1 -1 0" fill="none" stroke="%s" stroke-width="4" '
             'stroke-linecap="round" stroke-dasharray="3 9" opacity="0.55"/>'
             % (col, shade(col, 0.68)))
        for x, y in scatter(rng, 11, cx, cy, 0, r * 0.7):
            g.append(sh.place(v, x, y, rng.randint(0, 359)))

    elif kind == "egg":
        for x, y in scatter(rng, 3, cx, cy, 0, r * 0.5):
            g.append(piece(blob(rng, x, y, 52, 0.11, 13), FOOD["egg_white"], 2.4))
            g.append(lump(rng, x + 4, y - 3, 22, FOOD["yolk"], 0.05, 11, 1, 2.2, 0.38))

    elif kind == "patties":                    # ta'meya: craggy, green inside
        col = shade(FOOD["onion_fried"], 0.82)
        for i, (x, y) in enumerate(grid(rng, 11, cx, cy, r * 0.7, 88)):
            g.append(piece(blob(rng, x, y, 50, 0.07, 21, 0.95), col, 3.4, 0.5))
            for sx, sy in scatter(rng, 7, x, y, 0, 38):
                g.append('<circle cx="%s" cy="%s" r="%s" fill="%s" opacity="0.38"/>'
                         % (e(sx), e(sy), e(rng.uniform(1.6, 3.4)), shade(col, 0.55)))
            if i < 4:                          # four broken open, green showing
                g.append(piece(blob(rng, x + 3, y + 2, 33, 0.06, 17), "#5FA83F", 2.6, 0.55))
                for hx, hy in scatter(rng, 10, x + 4, y + 2, 0, 24):
                    g.append(sh.place(leaf(5, FOOD["greens_dark"]), hx, hy,
                                      rng.randint(0, 179)))
            else:
                g.append(gloss(x - 16, y - 18, 16, 9, -35, 0.24))

    elif kind == "bread_stuffed":             # hawawshi: filling shows in the cuts
        col, meat = FOOD["bread"], FOOD["meat_dark"]
        g.append(piece(blob(rng, cx, cy, r * 0.91, 0.04, 19), meat, 0))
        for i in range(6):
            a0, a1 = TAU * i / 6 + 0.045, TAU * (i + 1) / 6 - 0.045
            rr = r * 0.9
            pts = [(cx + math.cos(a0) * 14, cy + math.sin(a0) * 14)]
            for k in range(5):
                a = a0 + (a1 - a0) * k / 4.0
                pts.append((cx + math.cos(a) * rr * (1 + rng.uniform(-0.03, 0.03)),
                            cy + math.sin(a) * rr * (1 + rng.uniform(-0.03, 0.03))))
            pts.append((cx + math.cos(a1) * 14, cy + math.sin(a1) * 14))
            g.append(piece(closed(pts), col, 3, 0.62))
            am = (a0 + a1) / 2
            for bx, by in scatter(rng, 4, cx + math.cos(am) * rr * 0.55,
                                  cy + math.sin(am) * rr * 0.55, 0, rr * 0.3):
                g.append('<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="%s" '
                         'opacity="0.32" transform="rotate(%d %s %s)"/>'
                         % (e(bx), e(by), e(rng.uniform(8, 16)), e(rng.uniform(5, 10)),
                            shade(col, 0.46), rng.randint(0, 179), e(bx), e(by)))
        g.append(gloss(cx - r * 0.34, cy - r * 0.4, r * 0.3, r * 0.15, -35, 0.26))

    elif kind == "bread_round":                # hawawshi, feteer: cut in wedges
        col = FOOD["bread"]
        g.append(piece(blob(rng, cx, cy, r * 0.9, 0.05, 19), col, 4, 0.6))
        for x, y in scatter(rng, 24, cx, cy, 0, r * 0.74):
            g.append('<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="%s" opacity="0.35" '
                     'transform="rotate(%d %s %s)"/>'
                     % (e(x), e(y), e(rng.uniform(7, 16)), e(rng.uniform(5, 10)),
                        shade(col, 0.48), rng.randint(0, 179), e(x), e(y)))
        for i in range(6):
            a = TAU * i / 6
            g.append('<path d="M%s %s L%s %s" stroke="%s" stroke-width="5" '
                     'opacity="0.45" stroke-linecap="round"/>'
                     % (e(cx), e(cy), e(cx + math.cos(a) * r * 0.88),
                        e(cy + math.sin(a) * r * 0.88), shade(col, 0.55)))
        g.append(gloss(cx - r * 0.34, cy - r * 0.4, r * 0.3, r * 0.15, -35, 0.3))

    elif kind in ("sauce_small", "sauce_pool"):
        col = FOOD["sauce"]
        rad = r * (0.4 if kind == "sauce_small" else 0.96)
        # poured across, not dropped in the middle: a centred disc of sauce is
        # what made koshari read as rice with a full stop on it
        off = 0.2 if kind == "sauce_small" else 0.02
        g.append(piece(blob(rng, cx - rad * off, cy - rad * off * 1.4, rad,
                            0.18 if kind == "sauce_small" else 0.06, 15), col, 3, 0.7))
        g.append(piece(blob(rng, cx - rad * 0.2, cy - rad * 0.22, rad * 0.5, 0.14, 11),
                       FOOD["sauce_light"], 0, 1, op="0.5"))
        for x, y in scatter(rng, 12, cx, cy, 0, rad * 0.8):   # beads of oil
            g.append('<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="#FFE9A8" '
                     'opacity="0.42"/>'
                     % (e(x), e(y), e(rng.uniform(3, 7)), e(rng.uniform(2, 5))))

    elif kind == "puree_green":                # molokheya
        col = FOOD["greens"]
        g.append(piece(blob(rng, cx, cy, r * 0.96, 0.04, 17), col, 3, 0.62))
        for i in range(3):
            g.append('<path d="M%s %s q%s %s %s 0" fill="none" stroke="%s" '
                     'stroke-width="%s" opacity="0.3" stroke-linecap="round"/>'
                     % (e(cx - r * 0.6), e(cy - 52 + i * 54), e(r * 0.3),
                        rng.choice([-30, 30]), e(r * 1.2), shade(col, 1.28),
                        e(rng.uniform(7, 13))))

    elif kind == "herbs":
        vs = [leaf(L, c) for L in (7.5, 9.5, 11)
              for c in (FOOD["herb"], FOOD["greens_dark"])]
        for x, y in scatter(rng, 44, cx, cy, 0, r * 0.92):
            g.append(sh.place(rng.choice(vs), x, y, rng.randint(0, 179)))

    elif kind == "flecks":                     # fried garlic, coriander, sesame
        for x, y in scatter(rng, 34, cx, cy, 0, r * 0.88):
            g.append('<circle cx="%s" cy="%s" r="%s" fill="%s" opacity="0.85"/>'
                     % (e(x), e(y), e(rng.uniform(2.2, 4.2)),
                        rng.choice([FOOD["meat_dark"], FOOD["onion_fried"]])))

    elif kind == "nuts":
        vs = [piece(almond(13, 8), c, 1.6) + gloss(-3, -3, 4, 2.2, -30, 0.4)
              for c in (FOOD["nut"], "#7FA05A", shade(FOOD["nut"], 0.82))]
        for x, y in scatter(rng, 20, cx, cy, 0, r * 0.78):
            g.append(sh.place(rng.choice(vs), x, y, rng.randint(0, 179)))

    elif kind == "milk_base":
        col = FOOD["milk"]
        g.append(piece(blob(rng, cx, cy, r * 0.96, 0.03, 17), col, 3, 0.86))
        g.append(gloss(cx - r * 0.36, cy - r * 0.42, r * 0.28, r * 0.14, -35, 0.45))

    elif kind == "crumb":                      # basbousa, semolina
        col = FOOD["chickpea"]
        g.append(piece(blob(rng, cx, cy, r * 0.94, 0.04, 17), col, 3, 0.72))
        for x, y in scatter(rng, 80, cx, cy, 0, r * 0.88):
            g.append('<circle cx="%s" cy="%s" r="%s" fill="%s" opacity="0.35"/>'
                     % (e(x), e(y), e(rng.uniform(1.8, 4)),
                        rng.choice([shade(col, 0.76), shade(col, 1.2)])))
        for i in range(-2, 3):                 # scored into diamonds, as served
            for s in (1, -1):
                g.append('<path d="M%s %s L%s %s" stroke="%s" stroke-width="4" '
                         'opacity="0.32" stroke-linecap="round"/>'
                         % (e(cx - r + i * 96), e(cy - r * s),
                            e(cx + r + i * 96), e(cy + r * s), shade(col, 0.6)))

    elif kind == "strands_gold":               # kunafa
        col = FOOD["onion_fried"]
        for i in range(46):
            y = cy - r * 0.8 + i * (r * 1.6 / 45)
            g.append('<path d="M%s %s q%s %s %s 0" fill="none" stroke="%s" '
                     'stroke-width="5" stroke-linecap="round"/>'
                     % (e(cx - r * 0.86), e(y), e(r * 0.43), rng.choice([-12, 12]),
                        e(r * 1.72),
                        rng.choice([col, shade(col, 1.15), shade(col, 0.82)])))

    elif kind == "bread_pieces":
        col = FOOD["bread"]
        vs = [piece(blob(rng, 0, 0, 34, 0.18, 8, 0.8, rng.uniform(0, 2)), col, 2.6)
              + gloss(-10, -10, 11, 6, -35, 0.3) for _ in range(5)]
        for x, y in scatter(rng, 11, cx, cy, 0, r * 0.74):
            g.append(sh.place(rng.choice(vs), x, y, rng.randint(0, 89)))

    elif kind == "cheese_crumbs":
        col = FOOD["cheese"]
        vs = [piece(blob(rng, 0, 0, 19, 0.2, 6, 0.9, rng.uniform(0, 2)), col, 2)
              for _ in range(5)]
        for x, y in scatter(rng, 18, cx, cy, 0, r * 0.78):
            g.append(sh.place(rng.choice(vs), x, y, rng.randint(0, 89)))

    elif kind in ("rolls", "rolls_green"):     # mahshi: packed, never scattered
        col = FOOD["greens"] if kind == "rolls_green" else "#B7C97F"
        v = ('<rect x="-48" y="-17" width="96" height="34" rx="17" fill="%s" '
             'stroke="%s" stroke-width="2.6"/>'
             '<path d="M-26 -17 q9 17 0 34" fill="none" stroke="%s" stroke-width="2.4" '
             'opacity="0.7"/>'
             '<path d="M26 -17 q-9 17 0 34" fill="none" stroke="%s" stroke-width="2.4" '
             'opacity="0.5"/>'
             '<rect x="-30" y="-11" width="56" height="5" rx="2.5" fill="#FFFFFF" '
             'opacity="0.32"/>'
             % (col, shade(col, 0.62), shade(col, 0.66), shade(col, 0.66)))
        for i, (x, y) in enumerate(grid(rng, 21, cx, cy, r * 0.82, 78, 0.12)):
            g.append(sh.place(v, x, y, rng.randint(-24, 24) + (0 if i % 2 else 8)))

    elif kind == "layers":
        col = FOOD["bread"]
        for i in range(6):
            g.append('<path d="M%s %s q%s -34 %s 0" fill="none" stroke="%s" '
                     'stroke-width="9" stroke-linecap="round" opacity="0.9"/>'
                     % (e(cx - r * 0.76), e(cy - 76 + i * 34), e(r * 0.76), e(r * 1.52),
                        rng.choice([col, shade(col, 1.12)])))
    return "".join(g)


# --------------------------------------------------------- shape vocabulary
# The shapes worth naming, because getting them wrong is exactly what made
# the reference unreadable: its okra were capsules and its fish had eyes.
# All of these are drawn at the origin so they can be instanced.

def kidney(x, y, L, W_):
    """A bean: an oval with one side pushed in. That dent is what tells a
    fava bean apart from a pea at this size."""
    return closed([(x - L, y - W_ * 0.3), (x - L * 0.45, y - W_),
                   (x + L * 0.45, y - W_ * 0.92), (x + L, y - W_ * 0.2),
                   (x + L * 0.8, y + W_ * 0.72), (x, y + W_ * 0.42),
                   (x - L * 0.8, y + W_ * 0.8)])


def almond(L, W_):
    """Pointed at both ends: almonds, pistachios, pine nuts."""
    return ("M%s 0 Q0 %s %s 0 Q0 %s %s 0 Z"
            % (e(-L), e(-W_), e(L), e(W_), e(-L)))


def leaf(L, col):
    """A pointed leaf. An ellipse of green reads as a pill; this does not."""
    d = "M%s 0 Q0 %s %s 0 Q0 %s %s 0 Z" % (e(-L), e(-L * 0.52), e(L), e(L * 0.52), e(-L))
    return ('<path d="%s" fill="%s" stroke="%s" stroke-width="1.4"/>'
            '<path d="M%s 0 L%s 0" stroke="%s" stroke-width="1.2" opacity="0.65"/>'
            % (d, col, shade(col, 0.66), e(-L * 0.78), e(L * 0.78), shade(col, 0.7)))


def pod(L, W_, col):
    """Okra: tapering to a point at one end and a cut stem cone at the other,
    with ridges down the side. Drawn as a capsule it reads as a pill, which
    is exactly what happened in the reference."""
    left, right, steps = [], [], 9
    for i in range(steps + 1):
        t = i / float(steps)
        w = W_ * (math.sin(math.pi * (0.16 + t * 0.84)) ** 0.55) * (1 - t * 0.72)
        yy = -L * 0.5 + L * t
        left.append((-w, yy))
        right.append((w, yy))
    g = [piece(closed(left + list(reversed(right))), col, 2.4),
         piece("M%s %s L%s %s L0 %s Z"
               % (e(-W_ * 0.82), e(-L * 0.5), e(W_ * 0.82), e(-L * 0.5),
                  e(-L * 0.5 - 14)), shade(col, 0.74), 2.2)]
    for i in (-1, 0, 1):
        g.append('<path d="M%s %s q%s %s 0 %s" fill="none" stroke="%s" '
                 'stroke-width="1.6" opacity="0.5"/>'
                 % (e(i * W_ * 0.42), e(-L * 0.34), e(i * 2), e(L * 0.3),
                    e(L * 0.6), shade(col, 0.66)))
    g.append(gloss(-W_ * 0.3, -L * 0.16, W_ * 0.28, L * 0.2, -8, 0.28))
    return "".join(g)


def fish(L, W_, col):
    """A fried fish: tapered body, a tail, scored across the back. No eye -
    the eye is what made the reference's fish read as a toy."""
    g = [piece("M%s 0 l%s %s l0 %s Z"
               % (e(L * 0.42), e(L * 0.22), e(-W_ * 0.86), e(W_ * 1.72)),
               shade(col, 0.82), 2.4),
         piece(closed([(-L * 0.5, 0), (-L * 0.2, -W_), (L * 0.22, -W_ * 0.9),
                       (L * 0.5, -W_ * 0.3), (L * 0.5, W_ * 0.3),
                       (L * 0.22, W_ * 0.9), (-L * 0.2, W_)]), col, 3)]
    for i in range(5):
        g.append('<path d="M%s %s q4 %s 0 %s" fill="none" stroke="%s" '
                 'stroke-width="2.4" opacity="0.55"/>'
                 % (e(-L * 0.3 + i * L * 0.16), e(-W_ * 0.62), e(W_ * 0.6),
                    e(W_ * 1.24), shade(col, 0.6)))
    g.append(gloss(-L * 0.14, -W_ * 0.42, L * 0.2, W_ * 0.18, -10, 0.36))
    return "".join(g)


# ------------------------------------------------------------------- compose

# A sauce or a puree is the layer everything sits on; herbs and fried onion
# are scattered last so they read as garnish rather than as filling.
ORDER = {"sauce_pool": 0, "puree_green": 0, "milk_base": 0, "crumb": 0,
         "grains": 1, "grains_brown": 1, "strands": 1, "strands_gold": 1, "layers": 1,
         "bread_round": 1, "bread_stuffed": 1, "sauce_small": 3,
         "nuts": 8, "slivers": 8, "onion_pile": 8, "tomato_dice": 7,
         "oil_pool": 6, "herbs": 9, "flecks": 9}


def kinds_for(meal):
    if meal["id"] in DISH_ART:
        return DISH_ART[meal["id"]]
    jobs = []
    for row in meal["ingredients"]:
        kind = PAINTERS.get(row["ingredient_id"])
        if kind:
            jobs.append((ORDER.get(kind, 5), kind))
    seen, out = set(), []
    for _, kind in sorted(jobs, key=lambda j: j[0]):
        if kind not in seen:
            seen.add(kind)
            out.append(kind)
    return out or ["grains"]         # an honest bowl of rice beats an empty one


def draw(meal):
    rng = random.Random(meal["id"])            # stable per dish, run to run
    sh = Shapes()
    body, r_food, rim = stage(meal, rng)
    kinds = kinds_for(meal)
    base = BASE.get(kinds[0]) or (FOOD["pastry"] if meal["category"] == "dessert"
                                  else FOOD["rice_dark"])
    body += '<circle cx="%s" cy="%s" r="%s" fill="%s"/>' % (e(CX), e(CY), e(r_food), base)
    food = "".join(paint(k, rng, r_food, sh) for k in kinds)
    body += '<g clip-path="url(#food)">%s</g>' % food
    body += garnish(meal, rng, rim, sh)
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" width="%d" '
            'height="%d" role="img" aria-label="%s"><defs>%s'
            '<clipPath id="food"><circle cx="%s" cy="%s" r="%s"/></clipPath>%s</defs>%s</svg>'
            % (W, H, W, H, xml_text(meal["name_en"]), SOFT,
               e(CX), e(CY), e(r_food), sh.defs(), body))


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--dish")
    ap.add_argument("--only", help="comma-separated ids")
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--sheet", help="write a contact sheet HTML here")
    a = ap.parse_args()

    assert_ids_exist()
    os.makedirs(OUT, exist_ok=True)
    if a.only:
        want = {x.strip() for x in a.only.split(",")}
        meals = [m for m in MEALS if m["id"] in want]
        missing = want - {m["id"] for m in meals}
        if missing:
            raise SystemExit("unknown ids: %s" % ", ".join(sorted(missing)))
    elif a.all:
        meals = MEALS
    else:
        meals = [m for m in MEALS if m["id"] == a.dish]
    if not meals:
        raise SystemExit("no such dish; pass --all, --only <ids> or --dish <id>")

    import xml.etree.ElementTree as ET
    total, biggest = 0, ("", 0)
    for m in meals:
        svg = draw(m)
        try:
            ET.fromstring(svg)
        except ET.ParseError as ex:
            raise SystemExit("%s produced invalid SVG: %s" % (m["id"], ex))
        open(os.path.join(OUT, "%s.svg" % m["id"]), "w",
             encoding="utf-8", newline="\n").write(svg)
        total += len(svg)
        if len(svg) > biggest[1]:
            biggest = (m["id"], len(svg))
    print("  %d dishes -> %s" % (len(meals), OUT))
    print("  %.0f KB total, %.1f KB average, largest %s at %.1f KB"
          % (total / 1024, total / 1024 / len(meals), biggest[0], biggest[1] / 1024))

    if a.sheet:
        cells = "".join(
            '<figure><img src="%s/%s.svg" width="300" height="300" loading="lazy">'
            '<figcaption>%s</figcaption></figure>'
            % (OUT.replace("\\", "/"), m["id"], m["name_en"]) for m in meals)
        open(a.sheet, "w", encoding="utf-8", newline="\n").write(
            '<!doctype html><meta charset="utf-8"><style>'
            'body{background:#FAF9F5;margin:0;padding:24px;font:13px/1.4 system-ui}'
            'main{display:grid;grid-template-columns:repeat(%d,300px);gap:20px}'
            'figure{margin:0}figcaption{text-align:center;padding-top:6px;color:#3a3a3a}'
            'img{display:block;border-radius:12px}</style><main>%s</main>'
            % (min(4, len(meals)), cells))
        print("  sheet -> %s" % a.sheet)


if __name__ == "__main__":
    main()
