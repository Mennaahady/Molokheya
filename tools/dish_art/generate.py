#!/usr/bin/env python3
"""Draw every dish as a flat SVG illustration, from its own ingredients.

    python tools/dish_art/generate.py --dish koshari
    python tools/dish_art/generate.py --all
    python tools/dish_art/generate.py --sheet        # one contact sheet

Writes 600x600 SVGs to landing/assets/dishes/, a few KB each.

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

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "landing", "assets", "dishes")
W = H = 600
CX = CY = 300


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
    "rice": "#F7EFD9", "rice_dark": "#E8DCBE",
    "lentil": "#6E5A33", "chickpea": "#E3C88A", "pasta": "#EFD79E",
    "sauce": "#C1432A", "sauce_light": "#D9603F", "tomato": "#CE3B24",
    "fava": "#8A7442", "bean_white": "#EFE6CE",
    "greens": "#3E7A42", "greens_dark": "#2E5C31", "herb": "#4E9A4E",
    "meat": "#7A4A2C", "meat_dark": "#5E3720", "chicken": "#D9B877",
    "onion_fried": "#C98A3C", "egg_white": "#FDF8EC", "yolk": "#E9A72C",
    "bread": "#E4C48E", "nut": "#C8A46B", "milk": "#F6EFE1",
    "syrup": "#B9772C", "aubergine": "#4A3352", "okra": "#5E8C3A",
    "potato": "#E0C288", "cheese": "#F3ECD8", "fish": "#E2D5BC",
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
    "koshari":           ["grains", "dots", "tubes", "rounds", "sauce_small", "slivers"],
    "ful_medames":       ["beans", "sauce_small", "herbs"],
    "bessara":           ["puree_green", "slivers"],
    "hawawshi":          ["bread_round"],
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
    "macarona_bechamel": ["tubes", "milk_base", "mince"],
}

DEEP_BOWL = {"soupStew"}
FLAT_PLATE = {"side", "dessert"}


def seed_file(name):
    out = subprocess.run(["git", "show", "HEAD:seed/seed_data/%s" % name],
                         cwd=ROOT, capture_output=True, check=True)
    return json.loads(out.stdout.decode("utf-8"))


MEALS = [m for m in seed_file("meals.json")
         if m.get("cost_data_complete") and m.get("nutrition_data_complete")]
ING = {i["id"]: i for i in seed_file("ingredients.json")}


# ---------------------------------------------------------------- helpers

def ring_points(rng, n, r_min, r_max):
    """Points scattered inside the food area, never on the rim."""
    pts = []
    for _ in range(n):
        a = rng.uniform(0, math.tau)
        r = math.sqrt(rng.uniform(0, 1)) * (r_max - r_min) + r_min
        pts.append((CX + math.cos(a) * r, CY + math.sin(a) * r))
    return pts


def e(x):
    return ("%.1f" % x).rstrip("0").rstrip(".")


# Each painter returns SVG for one ingredient's contribution. They take the
# seeded rng so a dish is stable across runs, and a radius budget so a small
# plate does not get a bowl's worth of rice.
def paint(kind, rng, r):
    g = []
    if kind == "grains":
        for x, y in ring_points(rng, 46, 0, r * 0.88):
            g.append('<ellipse cx="%s" cy="%s" rx="7" ry="3.2" fill="%s" transform="rotate(%d %s %s)"/>'
                     % (e(x), e(y), FOOD["rice"], rng.randint(0, 179), e(x), e(y)))
    elif kind == "dots":
        for x, y in ring_points(rng, 40, 0, r * 0.85):
            g.append('<circle cx="%s" cy="%s" r="4.6" fill="%s"/>' % (e(x), e(y), FOOD["lentil"]))
    elif kind == "dots_dark":
        for x, y in ring_points(rng, 16, 0, r * 0.8):
            g.append('<ellipse cx="%s" cy="%s" rx="6" ry="4.5" fill="%s"/>' % (e(x), e(y), FOOD["syrup"]))
    elif kind == "rounds":
        for x, y in ring_points(rng, 18, 0, r * 0.82):
            g.append('<circle cx="%s" cy="%s" r="9" fill="%s" stroke="%s" stroke-width="1.5"/>'
                     % (e(x), e(y), FOOD["chickpea"], FOOD["lentil"]))
    elif kind == "tubes":
        for x, y in ring_points(rng, 20, 0, r * 0.8):
            a = rng.randint(0, 179)
            g.append('<rect x="%s" y="%s" width="26" height="13" rx="6.5" fill="%s" stroke="%s" '
                     'stroke-width="1.6" transform="rotate(%d %s %s)"/>'
                     % (e(x - 13), e(y - 6.5), FOOD["pasta"], FOOD["onion_fried"], a, e(x), e(y)))
    elif kind == "beans":
        for x, y in ring_points(rng, 34, 0, r * 0.85):
            a = rng.randint(0, 179)
            g.append('<ellipse cx="%s" cy="%s" rx="11" ry="7.5" fill="%s" stroke="%s" stroke-width="1.4" '
                     'transform="rotate(%d %s %s)"/>' % (e(x), e(y), FOOD["fava"], FOOD["meat_dark"], a, e(x), e(y)))
    elif kind == "beans_pale":
        for x, y in ring_points(rng, 30, 0, r * 0.85):
            a = rng.randint(0, 179)
            g.append('<ellipse cx="%s" cy="%s" rx="12" ry="8" fill="%s" stroke="%s" stroke-width="1.4" '
                     'transform="rotate(%d %s %s)"/>' % (e(x), e(y), FOOD["bean_white"], FOOD["chickpea"], a, e(x), e(y)))
    elif kind == "pods":
        for x, y in ring_points(rng, 16, 0, r * 0.78):
            a = rng.randint(0, 359)
            g.append('<g transform="rotate(%d %s %s)"><path d="M%s %s l0 -34 q9 -9 9 -17 q-9 5 -9 5 q0 0 -9 -5 q0 8 9 17 z" '
                     'fill="%s" stroke="%s" stroke-width="1.6"/></g>'
                     % (a, e(x), e(y), e(x), e(y + 17), FOOD["okra"], FOOD["greens_dark"]))
    elif kind in ("cubes_dark", "cubes_pale", "cubes_green", "cubes_orange"):
        col = {"cubes_dark": FOOD["aubergine"], "cubes_pale": FOOD["potato"],
               "cubes_green": FOOD["okra"], "cubes_orange": "#D98B3A"}[kind]
        for x, y in ring_points(rng, 14, 0, r * 0.8):
            a = rng.randint(0, 89)
            g.append('<rect x="%s" y="%s" width="22" height="20" rx="5" fill="%s" '
                     'transform="rotate(%d %s %s)"/>' % (e(x - 11), e(y - 10), col, a, e(x), e(y)))
    elif kind == "slivers":
        for x, y in ring_points(rng, 22, r * 0.15, r * 0.7):
            a = rng.randint(0, 359)
            g.append('<path d="M%s %s q14 -8 26 0" fill="none" stroke="%s" stroke-width="5" '
                     'stroke-linecap="round" transform="rotate(%d %s %s)"/>'
                     % (e(x - 13), e(y), FOOD["onion_fried"], a, e(x), e(y)))
    elif kind == "mince":
        for x, y in ring_points(rng, 40, 0, r * 0.8):
            g.append('<circle cx="%s" cy="%s" r="5.5" fill="%s"/>'
                     % (e(x), e(y), rng.choice([FOOD["meat"], FOOD["meat_dark"]])))
    elif kind == "chunks":
        for x, y in ring_points(rng, 11, 0, r * 0.72):
            a = rng.randint(0, 89)
            g.append('<rect x="%s" y="%s" width="30" height="26" rx="8" fill="%s" stroke="%s" '
                     'stroke-width="1.8" transform="rotate(%d %s %s)"/>'
                     % (e(x - 15), e(y - 13), FOOD["meat"], FOOD["meat_dark"], a, e(x), e(y)))
    elif kind == "poultry":
        g.append('<ellipse cx="%s" cy="%s" rx="86" ry="62" fill="%s" stroke="%s" stroke-width="3"/>'
                 % (e(CX), e(CY - 10), FOOD["chicken"], FOOD["onion_fried"]))
        g.append('<path d="M%s %s q40 -26 80 0" fill="none" stroke="%s" stroke-width="3" opacity="0.5"/>'
                 % (e(CX - 40), e(CY - 20), FOOD["onion_fried"]))
    elif kind == "fillet":
        g.append('<rect x="%s" y="%s" width="180" height="96" rx="26" fill="%s" stroke="%s" stroke-width="3"/>'
                 % (e(CX - 90), e(CY - 48), FOOD["fish"], FOOD["nut"]))
        for i in range(4):
            g.append('<path d="M%s %s q18 10 0 20" fill="none" stroke="%s" stroke-width="2.4" opacity="0.6"/>'
                     % (e(CX - 60 + i * 34), e(CY - 22), FOOD["nut"]))
    elif kind == "shrimp":
        for x, y in ring_points(rng, 9, 0, r * 0.7):
            a = rng.randint(0, 359)
            g.append('<path d="M%s %s a16 16 0 1 1 -0.1 0" fill="none" stroke="#E08A5E" stroke-width="9" '
                     'stroke-linecap="round" transform="rotate(%d %s %s)"/>' % (e(x), e(y - 14), a, e(x), e(y)))
    elif kind == "egg":
        for x, y in ring_points(rng, 3, 0, r * 0.5):
            g.append('<circle cx="%s" cy="%s" r="40" fill="%s"/>' % (e(x), e(y), FOOD["egg_white"]))
            g.append('<circle cx="%s" cy="%s" r="17" fill="%s"/>' % (e(x), e(y), FOOD["yolk"]))
    elif kind == "patties":
        for x, y in ring_points(rng, 7, 0, r * 0.62):
            a = rng.randint(0, 179)
            g.append('<g transform="rotate(%d %s %s)">'
                     '<ellipse cx="%s" cy="%s" rx="46" ry="42" fill="%s" stroke="%s" stroke-width="3"/>'
                     '<ellipse cx="%s" cy="%s" rx="30" ry="26" fill="%s" opacity="0.9"/></g>'
                     % (a, e(x), e(y), e(x), e(y), FOOD["onion_fried"], FOOD["meat_dark"],
                        e(x), e(y), FOOD["herb"]))
    elif kind == "bread_round":
        g.append('<circle cx="%s" cy="%s" r="%s" fill="%s" stroke="%s" stroke-width="4"/>'
                 % (e(CX), e(CY), e(r * 0.82), FOOD["bread"], FOOD["nut"]))
        for x, y in ring_points(rng, 14, 0, r * 0.66):
            g.append('<circle cx="%s" cy="%s" r="%s" fill="%s" opacity="0.55"/>'
                     % (e(x), e(y), e(rng.uniform(5, 11)), FOOD["syrup"]))
        g.append('<path d="M%s %s a%s %s 0 0 1 %s 0" fill="none" stroke="%s" stroke-width="5" opacity="0.7"/>'
                 % (e(CX - r * 0.5), e(CY), e(r * 0.5), e(r * 0.5), e(r * 1.0), FOOD["nut"]))
    elif kind == "sauce_small":
        g.append('<circle cx="%s" cy="%s" r="%s" fill="%s" opacity="0.92"/>'
                 % (e(CX + 6), e(CY - 4), e(r * 0.38), FOOD["sauce"]))
    elif kind == "sauce_pool":
        g.append('<circle cx="%s" cy="%s" r="%s" fill="%s"/>' % (e(CX), e(CY), e(r * 0.46), FOOD["sauce"]))
        g.append('<circle cx="%s" cy="%s" r="%s" fill="%s" opacity="0.55"/>'
                 % (e(CX + 8), e(CY - 6), e(r * 0.33), FOOD["sauce_light"]))
    elif kind == "puree_green":
        g.append('<circle cx="%s" cy="%s" r="%s" fill="%s"/>' % (e(CX), e(CY), e(r * 0.94), FOOD["greens"]))
        g.append('<circle cx="%s" cy="%s" r="%s" fill="%s" opacity="0.45"/>'
                 % (e(CX - 10), e(CY - 12), e(r * 0.6), FOOD["herb"]))
    elif kind == "herbs":
        for x, y in ring_points(rng, 30, 0, r * 0.9):
            a = rng.randint(0, 179)
            g.append('<ellipse cx="%s" cy="%s" rx="6" ry="3" fill="%s" transform="rotate(%d %s %s)"/>'
                     % (e(x), e(y), FOOD["herb"], a, e(x), e(y)))
    elif kind == "flecks":
        for x, y in ring_points(rng, 20, 0, r * 0.85):
            g.append('<circle cx="%s" cy="%s" r="2.8" fill="%s"/>' % (e(x), e(y), FOOD["meat_dark"]))
    elif kind == "nuts":
        for x, y in ring_points(rng, 16, 0, r * 0.75):
            a = rng.randint(0, 179)
            g.append('<ellipse cx="%s" cy="%s" rx="9" ry="6" fill="%s" stroke="%s" stroke-width="1.3" '
                     'transform="rotate(%d %s %s)"/>' % (e(x), e(y), FOOD["nut"], FOOD["syrup"], a, e(x), e(y)))
    elif kind == "milk_base":
        g.append('<circle cx="%s" cy="%s" r="%s" fill="%s"/>' % (e(CX), e(CY), e(r * 0.94), FOOD["milk"]))
    elif kind == "crumb":
        g.append('<circle cx="%s" cy="%s" r="%s" fill="%s"/>' % (e(CX), e(CY), e(r * 0.9), FOOD["chickpea"]))
    elif kind == "layers":
        for i in range(5):
            g.append('<path d="M%s %s q%s -30 %s 0" fill="none" stroke="%s" stroke-width="7" opacity="0.85"/>'
                     % (e(CX - r * 0.7), e(CY - 60 + i * 30), e(r * 0.7), e(r * 1.4), FOOD["bread"]))
    elif kind in ("strands", "strands_gold"):
        col = FOOD["onion_fried"] if kind == "strands_gold" else FOOD["bread"]
        for i in range(22):
            y = CY - r * 0.7 + i * (r * 1.4 / 21)
            g.append('<path d="M%s %s q%s %s %s 0" fill="none" stroke="%s" stroke-width="4" '
                     'stroke-linecap="round" opacity="0.9"/>'
                     % (e(CX - r * 0.78), e(y), e(r * 0.39), rng.choice([-14, 14]), e(r * 1.56), col))
    elif kind == "bread_pieces":
        for x, y in ring_points(rng, 9, 0, r * 0.72):
            a = rng.randint(0, 89)
            g.append('<rect x="%s" y="%s" width="42" height="30" rx="9" fill="%s" stroke="%s" '
                     'stroke-width="2" transform="rotate(%d %s %s)"/>'
                     % (e(x - 21), e(y - 15), FOOD["bread"], FOOD["nut"], a, e(x), e(y)))
    elif kind == "cheese_crumbs":
        for x, y in ring_points(rng, 14, 0, r * 0.75):
            a = rng.randint(0, 89)
            g.append('<rect x="%s" y="%s" width="20" height="16" rx="4" fill="%s" '
                     'transform="rotate(%d %s %s)"/>' % (e(x - 10), e(y - 8), FOOD["cheese"], a, e(x), e(y)))
    elif kind in ("rolls", "rolls_green"):
        col = FOOD["greens"] if kind == "rolls_green" else "#BFCF8E"
        edge = FOOD["greens_dark"]
        for i, (x, y) in enumerate(ring_points(rng, 13, 0, r * 0.74)):
            a = rng.randint(0, 179)
            g.append('<g transform="rotate(%d %s %s)"><rect x="%s" y="%s" width="66" height="26" rx="13" '
                     'fill="%s" stroke="%s" stroke-width="2.2"/>'
                     '<path d="M%s %s l0 26" stroke="%s" stroke-width="1.6" opacity="0.6"/></g>'
                     % (a, e(x), e(y), e(x - 33), e(y - 13), col, edge, e(x), e(y - 13), edge))
    return "".join(g)


def vessel(category):
    """Bowl or plate, in the brand's own green."""
    deep = category in DEEP_BOWL
    flat = category in FLAT_PLATE
    r_out = 228 if not flat else 236
    r_food = 196 if not flat else 188
    stroke = 11 if deep else 9
    parts = [
        '<circle cx="300" cy="300" r="292" fill="%s" opacity="0.06"/>' % P["primaryGreen"],
        '<ellipse cx="308" cy="318" rx="%d" ry="%d" fill="%s" opacity="0.10"/>' % (r_out + 4, r_out - 2, P["darkColor"]),
        '<circle cx="300" cy="300" r="%d" fill="#FFFFFF" stroke="%s" stroke-width="%d"/>' % (r_out, P["primaryGreen"], stroke),
        '<circle cx="300" cy="300" r="%d" fill="none" stroke="%s" stroke-width="3" opacity="0.65"/>' % (r_food + 10, P["surfaceLight"]),
    ]
    return "".join(parts), r_food


def draw(meal):
    rng = random.Random(meal["id"])          # stable per dish, run to run
    body, r_food = vessel(meal["category"])

    base = FOOD["rice_dark"] if meal["category"] != "dessert" else FOOD["milk"]
    body += '<circle cx="300" cy="300" r="%d" fill="%s"/>' % (r_food, base)

    # Order matters: a sauce or puree is a layer under everything, solids sit
    # on it, herbs go last so they read as scattered on top.
    order = {"sauce_pool": 0, "sauce_small": 3, "puree_green": 0, "milk_base": 0, "crumb": 0,
             "grains": 1, "strands": 1, "strands_gold": 1, "layers": 1,
             "herbs": 9, "flecks": 9, "nuts": 8, "slivers": 8}
    if meal["id"] in DISH_ART:
        ordered = DISH_ART[meal["id"]]
        clip = '<clipPath id="f"><circle cx="300" cy="300" r="%d"/></clipPath>' % r_food
        inner = "".join(paint(k, rng, r_food) for k in ordered)
        body += '<defs>%s</defs><g clip-path="url(#f)">%s</g>' % (clip, inner)
        return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 600 600" width="600" '
                'height="600" role="img" aria-label="%s">%s</svg>'
                % (meal["name_en"].replace('"', "'"), body))

    jobs = []
    for row in meal["ingredients"]:
        kind = PAINTERS.get(row["ingredient_id"], "")
        if not kind:
            continue
        jobs.append((order.get(kind, 5), kind))
    seen, ordered = set(), []
    for pri, kind in sorted(jobs, key=lambda j: j[0]):
        if kind in seen:
            continue
        seen.add(kind)
        ordered.append(kind)

    if not ordered:                           # nothing recognisable: keep the
        ordered = ["grains"]                  # bowl honest rather than empty

    clip = '<clipPath id="f"><circle cx="300" cy="300" r="%d"/></clipPath>' % r_food
    inner = "".join(paint(k, rng, r_food) for k in ordered)
    body += '<defs>%s</defs><g clip-path="url(#f)">%s</g>' % (clip, inner)

    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 600 600" width="600" height="600" '
            'role="img" aria-label="%s">%s</svg>'
            % (meal["name_en"].replace('"', "'"), body))


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--dish")
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--sheet", action="store_true")
    a = ap.parse_args()

    assert_ids_exist()
    os.makedirs(OUT, exist_ok=True)
    meals = MEALS if (a.all or a.sheet) else [m for m in MEALS if m["id"] == a.dish]
    if not meals:
        raise SystemExit("no such dish; pass --all or a valid id")

    total = 0
    for m in meals:
        svg = draw(m)
        p = os.path.join(OUT, "%s.svg" % m["id"])
        open(p, "w", encoding="utf-8", newline="\n").write(svg)
        total += len(svg)
        if not (a.all or a.sheet):
            print("  %s  %.1f KB" % (p, len(svg) / 1024))
    if a.all or a.sheet:
        print("  %d dishes -> %s" % (len(meals), OUT))
        print("  %.0f KB total, %.1f KB average" % (total / 1024, total / 1024 / len(meals)))

    if a.sheet:
        cols = 8
        rows = (len(meals) + cols - 1) // cols
        cells = []
        for i, m in enumerate(meals):
            x, y = (i % cols) * 160, (i // cols) * 180
            cells.append('<g transform="translate(%d %d)"><image href="%s.svg" width="150" height="150"/>'
                         '<text x="75" y="166" text-anchor="middle" font-family="sans-serif" '
                         'font-size="11" fill="#122016">%s</text></g>'
                         % (x, y, m["id"], m["name_en"][:20]))
        sheet = ('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" '
                 'style="background:%s">%s</svg>'
                 % (cols * 160, rows * 180, P["surfaceLight"], "".join(cells)))
        open(os.path.join(OUT, "_sheet.svg"), "w", encoding="utf-8", newline="\n").write(sheet)
        print("  contact sheet -> %s/_sheet.svg" % OUT)


if __name__ == "__main__":
    main()
