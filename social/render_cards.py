#!/usr/bin/env python3
"""Render branded social carousels for Molokheya recipes.

Source of truth is seed/seed_data/*.json, so a card can never disagree with the
app. Four slides per recipe: cover, ingredients, nutrition and cost, call to
action. The cooking method is deliberately NOT on a card. Ingredients and macros
are the hook; the method is what the app is for.

    python social/render_cards.py --week --lang both
    python social/render_cards.py --meal koshari --lang ar
    python social/render_cards.py --all --lang en

Output lands in social/out/<lang>/<meal_id>/.
"""

import argparse
import json
import os
import random
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import captions
from brand import (CANVAS, CREAM, DARK, GOLD, GREEN_TEXT, HAIRLINE,
                   MARGIN, MUTED, PRIMARY, RADIUS_CARD, RADIUS_CHIP, chip, draw_block,
                   draw_text, font, glow, gradient, logo_lockup, rounded_icon, rule, shadow,
                   shape, text_width, wrap)
from dish_art import has_art, hero

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SEED = os.path.join(ROOT, "seed", "seed_data")
ICON = os.path.join(ROOT, "landing", "assets", "icon.png")
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
W, H = CANVAS

L10N = {
    "en": {
        "rtl": False,
        "ingredients": "Ingredients",
        "for_servings": "for {n} servings",
        "per_serving": "Per serving",
        "calories": "calories",
        "protein": "Protein", "carbs": "Carbs", "fat": "Fat",
        "cost": "Cost per serving",
        "egp": "EGP",
        "time": "Time", "min": "min", "serves": "Serves",
        "cta_title": "The full method, step by step, in the app",
        "cta_sub": "Free to start. Link in bio.",
        "vegan": "Vegan", "vegetarian": "Vegetarian",
        "halal": "Halal", "gluten_free": "Gluten free",
        "categories": {"breakfast": "Breakfast", "mainDish": "Main dish",
                       "soupStew": "Soup", "side": "Side", "dessert": "Dessert"},
        "units": {"cup": "cup", "clove": "clove", "piece": "piece", "tbsp": "tbsp",
                  "tsp": "tsp", "bunch": "bunch", "g": "g", "can": "can"},
        "plural": {"cup": "cups", "clove": "cloves", "piece": "pieces",
                   "bunch": "bunches", "can": "cans"},
    },
    "ar": {
        "rtl": True,
        "ingredients": "المكونات",
        "for_servings": "لـ {n} أفراد",
        "per_serving": "للفرد الواحد",
        "calories": "سعرة حرارية",
        "protein": "بروتين",
        "carbs": "كربوهيدرات",
        "fat": "دهون",
        "cost": "التكلفة للفرد",
        "egp": "جنيه",
        "time": "الوقت", "min": "دقيقة",
        "serves": "يكفي",
        "cta_title": "الطريقة كاملة، "
                     "خطوة بخطوة، "
                     "في التطبيق",
        "cta_sub": "ابدأ مجانًا. "
                   "اللينك في البايو.",
        "vegan": "نباتي كامل",
        "vegetarian": "نباتي",
        "halal": "حلال",
        "gluten_free": "خالي من الجلوتين",
        "categories": {
            "breakfast": "فطار",
            "mainDish": "طبق رئيسي",
            "soupStew": "شوربة",
            "side": "طبق جانبي",
            "dessert": "حلو",
        },
        "units": {
            "cup": "كوب", "clove": "فص", "piece": "حبة",
            "tbsp": "م. كبيرة",
            "tsp": "م. صغيرة",
            "bunch": "باقة", "g": "جم", "can": "علبة",
        },
        "plural": {},
    },
}

FRACTIONS = {0.25: "¼", 0.5: "½", 0.75: "¾"}


def load():
    with open(os.path.join(SEED, "meals.json"), encoding="utf-8") as f:
        meals = json.load(f)
    with open(os.path.join(SEED, "ingredients.json"), encoding="utf-8") as f:
        ingredients = {i["id"]: i for i in json.load(f)}
    return meals, ingredients


def qty_text(q, unit, t):
    """0.5 -> the half glyph, 1.5 -> '1 1/2' or '1.5'. Western digits throughout,
    which is standard in Egyptian usage.

    A mixed number keeps its fraction glyph only in a left-to-right layout. The
    glyphs U+00BC to U+00BE carry bidi class ON, not EN, so inside a right-to-left
    paragraph the neutral resolves to the paragraph direction and swaps with the
    digit beside it: "1 1/2 kob" comes out reading "1/2 1 kob". A pure fraction is
    unaffected, since it has no digit to swap with, so it keeps the glyph in both
    directions. The glyph check cannot catch this, because every codepoint is
    present and covered and only the order is wrong.

    A decimal is used in the mixed right-to-left case instead. Every character in
    it is EN or CS, so nothing is left for the bidi algorithm to reorder.
    """
    whole, frac = int(q), round(q - int(q), 2)
    glyph = FRACTIONS.get(frac, "")

    if whole and glyph and t["rtl"]:
        num = ("%g" % q)          # 1.5, not the reordering 1 + half glyph
    else:
        num = (str(whole) if whole else "") + glyph
    if not num:
        num = "%g" % q

    label = t["plural"].get(unit, t["units"][unit]) if q > 1 and not t["rtl"] else t["units"][unit]
    return "%s %s" % (num, label)


# Fats that can be a cooking medium rather than something eaten. A recipe listing
# a cup or more of these is frying, and counting the whole amount inflates its
# calories: Ta'meya once read 1304 kcal/serving because 436 g of frying oil was
# scored in full, when food absorbs only 10 to 15 percent of it. A card puts that
# number in front of strangers who will check it, so those recipes do not render.
#
# A fat carrying `consumed_fraction` has already had that judgement made in the
# seed data -- the share of the listed quantity that reaches the plate -- and the
# app's nutrition scores only that share. So this weighs only that share too, and
# Ta'meya's bath counts as the 65 g eaten rather than the 436 g poured. Nothing
# here needs a list of which recipes were fixed: the next fried recipe is covered
# the day its fraction is written down.
#
# What that leaves held back is fat listed by the cup with nothing saying it is
# poured away -- Ghorayebah and Kahk, whose ghee is in the dough and is genuinely
# eaten. Their figures are real, and still deserve a human look before they go on
# a public card. Once one has been verified, add its id to REVIEWED_FAT_OK.
FRYING_FATS = {"vegetable_oil", "ghee_samna"}
FRYING_BATH_GRAMS = 200  # a cup or more is a bath, not a dressing
REVIEWED_FAT_OK = set()  # e.g. "kahk": ghee is in the dough and is eaten


def frying_fat_grams(meal, ing_index):
    """Largest single quantity of a cooking fat that is eaten, in grams.

    `consumed_fraction` is absent on nearly every ingredient and means "all of
    it" when it is, so it reads with a default of 1.0.
    """
    worst = 0
    for item in meal["ingredients"]:
        if item["ingredient_id"] not in FRYING_FATS:
            continue
        ing = ing_index[item["ingredient_id"]]
        per_unit = ing.get("grams_per_unit", {}).get(item["unit"],
                                                     1 if item["unit"] == "g" else 0)
        eaten = item["quantity"] * per_unit * item.get("consumed_fraction", 1.0)
        worst = max(worst, eaten)
    return worst


def unverified_nutrition(meal, ing_index):
    if meal["id"] in REVIEWED_FAT_OK:
        return 0
    grams = frying_fat_grams(meal, ing_index)
    return grams if grams >= FRYING_BATH_GRAMS else 0


def dietary_chips(meal, t):
    tags = meal["tags"]
    out = []
    if tags.get("is_vegan"):
        out.append(t["vegan"])
    elif tags.get("is_vegetarian"):
        out.append(t["vegetarian"])
    if not tags.get("contains_gluten"):
        out.append(t["gluten_free"])
    if tags.get("is_halal"):
        out.append(t["halal"])
    return out[:3]


# ------------------------------------------------------------------ slides ---
HERO_H = 800


def hero_background(meal_id, fade_from, fade_to):
    """The dish across the top of the cover, dissolving into the brand green.

    The picture is on cream and the logo and title are cream, so two scrims
    do the work: a short one at the top for the logo, and the long fade the
    title block sits on. The fade runs from `fade_from` to `fade_to`, which
    the caller derives from where the title starts, so a two-line name pulls
    the green up with it instead of printing over the plate, and a one-line
    name leaves the dish clear instead of tinting half of it.
    """
    img = gradient((W, H))
    # Crop to the band that will actually stay visible, so the middle of the
    # plate lands in the middle of it. Cropping to a fixed height put the
    # plate's centre on the fade and showed only its top half.
    img.paste(hero(meal_id, W, min(HERO_H, fade_to + 70)), (0, 0))
    green = gradient((W, H))
    mask = Image.new("L", (W, H), 0)
    md = ImageDraw.Draw(mask)
    for y in range(H):
        top = max(0.0, 1 - y / 220.0) ** 1.5 * 0.92
        k = (y - fade_from) / max(1.0, fade_to - fade_from)
        low = 0.0 if k <= 0 else 1.0 if k >= 1 else k * k * (3 - 2 * k)
        md.line([0, y, W, y], fill=int(255 * max(top, low)))
    img.paste(green, (0, 0), mask)
    return img


def cover(meal, t, lang):
    rtl = t["rtl"]
    art = has_art(meal["id"])
    img = gradient((W, H))
    if not art:
        glow(img, (W - 120, 150), 520)
    d = ImageDraw.Draw(img)
    start = W - MARGIN if rtl else MARGIN

    logo_lockup(img, d, start, MARGIN, size=62, on_dark=True, rtl=rtl, icon_path=ICON)
    d = ImageDraw.Draw(img)

    name = meal["name_ar"] if lang == "ar" else meal["name_en"]
    alt = meal["name_en"] if lang == "ar" else meal["name_ar"]

    size = 104
    while len(wrap(name, font(size, 800), W - MARGIN * 2)) > 2 and size > 64:
        size -= 6
    f_name = font(size, 800)
    lines = wrap(name, f_name, W - MARGIN * 2)

    # Arabic needs far more leading than Latin: the script's ascenders and
    # descenders both overshoot, and a 1.18 line box makes a tail collide with
    # the line below.
    line_h = int(size * (1.46 if rtl else 1.18))
    f_alt = font(46, 600)
    alt_gap = 30 if rtl else 12
    alt_h = int(46 * (1.5 if not rtl else 1.2))

    # Chip, title and alt name travel together as one block, bottom-aligned above
    # the stat panel, so one-line and two-line names compose identically.
    chip_h = 30 + 24
    group_h = chip_h + 44 + len(lines) * line_h + alt_gap + alt_h
    top = (H - 360) - 112 - group_h

    if art:
        # Background first, then everything else exactly as before, so a
        # dish with a picture and one without share one layout.
        img = hero_background(meal["id"], top - 190, min(HERO_H - 20, top + 30))
        d = ImageDraw.Draw(img)
        logo_lockup(img, d, start, MARGIN, size=62, on_dark=True, rtl=rtl, icon_path=ICON)
        d = ImageDraw.Draw(img)

    chip(d, start, top, t["categories"][meal["category"]], font(30, 700),
         GOLD, None, rtl=rtl, outline=GOLD)
    y = draw_block(d, start, top + chip_h + 44, name, f_name, CREAM,
                   W - MARGIN * 2, line_h, align="start", rtl=rtl)
    draw_text(d, (start, y + alt_gap), alt, f_alt, GOLD, align="start", rtl=rtl)

    total_min = meal["prep_time_min"] + meal["cook_time_min"]
    n = meal["nutrition_per_serving"]
    cells = [
        ("%d %s" % (total_min, t["min"]), t["time"]),
        (str(meal["servings_default"]), t["serves"]),
        ("%d" % round(n["calories"]), t["calories"]),
        ("%.0f %s" % (round(meal["cost_per_serving"]["egp"]), t["egp"]), t["cost"]),
    ]
    if rtl:
        cells.reverse()

    panel = [MARGIN, H - 360, W - MARGIN, H - 150]
    d.rounded_rectangle(panel, RADIUS_CARD, fill=(24, 96, 56))
    cw = (panel[2] - panel[0]) / len(cells)
    for i, (value, label) in enumerate(cells):
        cx = panel[0] + cw * (i + 0.5)
        f_val = font(48, 800)
        while text_width(value, f_val) > cw - 36 and f_val.size > 26:
            f_val = font(f_val.size - 2, 800)
        f_lab = font(24, 600)
        while text_width(label, f_lab) > cw - 24 and f_lab.size > 16:
            f_lab = font(f_lab.size - 1, 600)
        d.text((cx, panel[1] + 68), shape(value), font=f_val, fill=CREAM, anchor="mm")
        d.text((cx, panel[1] + 140), shape(label), font=f_lab, fill=(150, 196, 163), anchor="mm")
        if i:
            d.line([panel[0] + cw * i, panel[1] + 40, panel[0] + cw * i, panel[3] - 40],
                   fill=(38, 116, 72), width=2)

    rule(d, 0, H - 10, W, GOLD, 10)
    return img


def ingredients_slide(meal, ing_index, t, lang):
    rtl = t["rtl"]
    img = Image.new("RGB", (W, H), CREAM)
    d = ImageDraw.Draw(img)
    start = W - MARGIN if rtl else MARGIN

    draw_text(d, (start, MARGIN), t["ingredients"], font(72, 800), GREEN_TEXT, align="start", rtl=rtl)
    draw_text(d, (start, MARGIN + 104), t["for_servings"].format(n=meal["servings_default"]),
              font(34, 600), MUTED, align="start", rtl=rtl)
    rule(d, start - 110 if rtl else start, MARGIN + 176, start if rtl else start + 110, GOLD, 5)

    items = meal["ingredients"]
    two_col = len(items) > 7
    col_w = (W - MARGIN * 2 - 60) / 2 if two_col else W - MARGIN * 2
    rows = (len(items) + 1) // 2 if two_col else len(items)
    # Centre the list in the space between the header and the footer, so a
    # three-ingredient recipe and a thirteen-ingredient one both look deliberate.
    area_top, area_bottom = MARGIN + 250, H - 215
    step = min(96, int((area_bottom - area_top) / max(rows, 1)))
    top = area_top + ((area_bottom - area_top) - rows * step) // 2

    f_qty = font(31, 400)
    for i, item in enumerate(items):
        col, row = (i // rows, i % rows) if two_col else (0, i)
        y = top + row * step
        if rtl:
            edge = W - MARGIN - col * (col_w + 60)
            dot_x, name_x, qty_x = edge - 8, edge - 34, edge - col_w
        else:
            edge = MARGIN + col * (col_w + 60)
            dot_x, name_x, qty_x = edge + 8, edge + 34, edge + col_w

        d.ellipse([dot_x - 7, y + 16, dot_x + 7, y + 30], fill=PRIMARY)
        ing = ing_index[item["ingredient_id"]]
        name = ing["name_ar"] if lang == "ar" else ing["name_en"]
        qty = qty_text(item["quantity"], item["unit"], t)
        room = col_w - 44 - text_width(qty, f_qty) - 28
        f = font(34, 600)
        while text_width(name, f) > room and f.size > 22:
            f = font(f.size - 2, 600)
        draw_text(d, (name_x, y), name, f, DARK, align="start", rtl=rtl)
        draw_text(d, (qty_x, y + 5), qty, f_qty, MUTED, align="end", rtl=rtl)

    logo_lockup(img, d, start, H - 150, size=52, on_dark=False, rtl=rtl, icon_path=ICON)
    d = ImageDraw.Draw(img)
    rule(d, 0, H - 8, W, GOLD, 8)
    return img


def nutrition_slide(meal, t, lang):
    rtl = t["rtl"]
    img = Image.new("RGB", (W, H), CREAM)
    d = ImageDraw.Draw(img)
    start = W - MARGIN if rtl else MARGIN
    n = meal["nutrition_per_serving"]

    draw_text(d, (start, MARGIN), t["per_serving"], font(72, 800), GREEN_TEXT, align="start", rtl=rtl)
    rule(d, start - 110 if rtl else start, MARGIN + 122, start if rtl else start + 110, GOLD, 5)

    kcal = round(n["calories"])
    y = MARGIN + 196
    f_big = font(158, 800)
    draw_text(d, (start, y), str(kcal), f_big, GREEN_TEXT, align="start", rtl=rtl)
    kw = text_width(str(kcal), f_big)
    draw_text(d, (start - kw - 22 if rtl else start + kw + 22, y + 92),
              t["calories"], font(34, 600), MUTED, align="start", rtl=rtl)

    # macro split by calorie contribution: protein and carbs 4 kcal/g, fat 9
    p, c, fat = n["protein_g"], n["carbs_g"], n["fat_g"]
    parts = [(t["protein"], p, p * 4, PRIMARY),
             (t["carbs"], c, c * 4, (46, 156, 96)),
             (t["fat"], fat, fat * 9, GOLD)]
    total = sum(x[2] for x in parts) or 1

    bar_y, bar_h = y + 252, 34
    x = W - MARGIN if rtl else MARGIN
    for i, (_, _, cal, color) in enumerate(parts):
        seg = (W - MARGIN * 2) * cal / total
        box = [x - seg, bar_y, x, bar_y + bar_h] if rtl else [x, bar_y, x + seg, bar_y + bar_h]
        d.rounded_rectangle(box, RADIUS_CHIP if i in (0, len(parts) - 1) else 0, fill=color)
        x = x - seg if rtl else x + seg

    ly = bar_y + 96
    for label, grams, _, color in parts:
        d.rounded_rectangle([start - 26 if rtl else start, ly + 8,
                             start if rtl else start + 26, ly + 34], 6, fill=color)
        draw_text(d, (start - 44 if rtl else start + 44, ly), label, font(36, 600), DARK,
                  align="start", rtl=rtl)
        draw_text(d, (MARGIN if rtl else W - MARGIN, ly),
                  "%.0f %s" % (grams, t["units"]["g"]),
                  font(36, 700), GREEN_TEXT, align="end", rtl=rtl)
        ly += 66

    panel = [MARGIN, H - 424, W - MARGIN, H - 204]
    shadow(img, [panel[0] + 8, panel[1] + 14, panel[2] - 8, panel[3] + 10], blur=16, opacity=60)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle(panel, RADIUS_CARD, fill=PRIMARY)
    cost = meal["cost_per_serving"]["egp"]
    d.text((W / 2, panel[1] + 80), shape("%.0f %s" % (round(cost), t["egp"])),
           font=font(78, 800), fill=CREAM, anchor="mm")
    d.text((W / 2, panel[1] + 158), shape(t["cost"]), font=font(31, 600),
           fill=(180, 216, 190), anchor="mm")

    cx = start
    for label in dietary_chips(meal, t):
        cw, _ = chip(d, cx, H - 172, label, font(26, 700), GREEN_TEXT, None,
                     rtl=rtl, outline=HAIRLINE, pad_x=20, pad_y=9)
        cx = cx - cw - 14 if rtl else cx + cw + 14

    rule(d, 0, H - 8, W, GOLD, 8)
    return img


def cta(meal, t, lang):
    img = gradient((W, H), diagonal=0.3)
    glow(img, (W // 2, H // 2 - 120), 560, strength=40)

    size = 196
    icon = rounded_icon(ICON, size)
    ix, iy = (W - size) // 2, 316
    shadow(img, [ix + 6, iy + 16, ix + size - 6, iy + size + 14], radius=size // 2, blur=18, opacity=110)
    img.paste(icon, (ix, iy), icon)
    d = ImageDraw.Draw(img)

    y = iy + size + 96
    f = font(62, 800)
    for line in wrap(t["cta_title"], f, W - MARGIN * 2):
        d.text((W / 2, y), shape(line), font=f, fill=CREAM, anchor="ma")
        y += 84
    d.text((W / 2, y + 40), shape(t["cta_sub"]), font=font(38, 600), fill=GOLD, anchor="ma")

    rule(d, 0, H - 10, W, GOLD, 10)
    return img


# ------------------------------------------------------------------ driver ---
def render_meal(meal, ing_index, lang, outdir):
    t = L10N[lang]
    slides = [
        ("1-cover", cover(meal, t, lang)),
        ("2-ingredients", ingredients_slide(meal, ing_index, t, lang)),
        ("3-nutrition", nutrition_slide(meal, t, lang)),
        ("4-cta", cta(meal, t, lang)),
    ]
    d = os.path.join(outdir, lang, meal["id"])
    os.makedirs(d, exist_ok=True)
    for name, img in slides:
        img.save(os.path.join(d, name + ".png"), "PNG", optimize=True)
    captions.write(meal, lang, d)
    return d


def contact_sheet(meal_ids, meals_by_id, lang, outdir, cols=4):
    """One grid of every cover, so a week can be eyeballed before anything is posted."""
    thumbs = [cover(meals_by_id[m], L10N[lang], lang).resize((270, 338), Image.LANCZOS)
              for m in meal_ids]
    rows = (len(thumbs) + cols - 1) // cols
    pad = 16
    sheet = Image.new("RGB", (cols * 270 + pad * (cols + 1), rows * 338 + pad * (rows + 1)), CREAM)
    for i, th in enumerate(thumbs):
        sheet.paste(th, (pad + (i % cols) * (270 + pad), pad + (i // cols) * (338 + pad)))
    p = os.path.join(outdir, lang, "_contact-sheet.png")
    os.makedirs(os.path.dirname(p), exist_ok=True)
    sheet.save(p, "PNG", optimize=True)
    return p


def check_quantity_order():
    """Catch a quantity whose digits come out reordered in a right-to-left layout.

    check_glyphs() cannot see this. Every codepoint is present and covered; only
    the order is wrong, so the card renders a plausible-looking "1/2 1" that a
    reader takes as the wrong amount. Walks every quantity that appears in the
    catalogue and asserts the digits survive shaping in the order they were
    written.
    """
    meals, ing_index = load()
    quantities = sorted({item["quantity"] for m in meals for item in m["ingredients"]})
    units = sorted({item["unit"] for m in meals for item in m["ingredients"]})

    broken = []
    for lang, t in L10N.items():
        for q in quantities:
            for unit in units:
                logical = qty_text(q, unit, t)
                visual = shape(logical)
                want = [c for c in logical if c.isdigit() or c in FRACTIONS.values()]
                got = [c for c in visual if c.isdigit() or c in FRACTIONS.values()]
                if want != got:
                    broken.append((lang, q, unit, logical, visual))

    if broken:
        for lang, q, unit, logical, visual in broken[:10]:
            print("  %s %-5s %-5s wrote %r, reads %r" % (lang, q, unit, logical, visual))
        sys.exit("%d quantity string(s) reorder under bidi" % len(broken))
    print("quantity order: %d quantities x %d units x %d languages, all read as written"
          % (len(quantities), len(units), len(L10N)))


def check_glyphs():
    """Fail loudly if any string we draw would render as tofu.

    Cairo lacks the isolated Arabic presentation forms, so a reshaper
    misconfiguration silently produces boxes instead of letters. Boxes on a
    published card are unrecoverable, so this runs over every meal name,
    ingredient name and UI string before a batch render.
    """
    from fontTools.ttLib import TTFont
    from brand import font_paths, shape

    # Every weight is checked: a glyph present in Bold but missing from Regular
    # would only show up on the one slide that uses that weight.
    coverage = {p: set(TTFont(p).getBestCmap()) for p in font_paths()}
    cmap = set.intersection(*coverage.values())
    meals, ing_index = load()

    strings = []
    for lang, t in L10N.items():
        for key, val in t.items():
            if isinstance(val, str):
                strings.append(val.replace("{n}", "4"))
            elif isinstance(val, dict):
                strings.extend(v for v in val.values() if isinstance(v, str))
        strings.extend(m["name_ar" if lang == "ar" else "name_en"] for m in meals)
        strings.extend(i["name_ar" if lang == "ar" else "name_en"] for i in ing_index.values())

    missing = {}
    for s in strings:
        for ch in shape(s):
            if ord(ch) not in cmap and not ch.isspace():
                missing.setdefault(hex(ord(ch)), set()).add(s)
    if missing:
        for cp, examples in sorted(missing.items()):
            print("  MISSING %s in %d strings, e.g. %r" % (cp, len(examples), sorted(examples)[0]))
        sys.exit("%d codepoint(s) would render as tofu in IBM Plex Sans Arabic" % len(missing))
    print("glyph check: %d strings, every codepoint covered across %d weights"
          % (len(strings), len(coverage)))


def main():
    ap = argparse.ArgumentParser(description="Render Molokheya recipe carousels.")
    g = ap.add_mutually_exclusive_group(required=True)
    g.add_argument("--meal", help="a single meal id, e.g. koshari")
    g.add_argument("--all", action="store_true", help="every recipe")
    g.add_argument("--week", action="store_true", help="seven, spread across categories")
    g.add_argument("--check", action="store_true", help="verify font coverage, render nothing")
    ap.add_argument("--lang", choices=["ar", "en", "both"], default="both")
    ap.add_argument("--seed", type=int, default=None, help="make --week reproducible")
    ap.add_argument("--out", default=OUT)
    ap.add_argument("--include-unverified", action="store_true",
                    help="render recipes whose calories are dominated by cooking fat")
    args = ap.parse_args()

    meals, ing_index = load()
    by_id = {m["id"]: m for m in meals}

    if args.check:
        check_glyphs()
        check_quantity_order()
        suspect = [(m["id"], unverified_nutrition(m, ing_index)) for m in meals]
        suspect = [(i, g) for i, g in suspect if g]
        if suspect:
            print("\nnutrition check: %d recipe(s) held back, calories dominated by cooking fat"
                  % len(suspect))
            for mid, grams in sorted(suspect, key=lambda x: -x[1]):
                print("  %-26s %4d g fat  %5d kcal/serving"
                      % (mid, grams, round(by_id[mid]["nutrition_per_serving"]["calories"])))
            print("  verify by hand, then add the id to REVIEWED_FAT_OK")
        else:
            print("nutrition check: no recipe held back")
        return

    if args.meal:
        if args.meal not in by_id:
            sys.exit("no such meal: %s\ntry one of: %s" % (args.meal, ", ".join(sorted(by_id)[:8])))
        chosen = [args.meal]
    elif args.all:
        chosen = [m["id"] for m in meals]
    else:
        rnd = random.Random(args.seed)
        buckets = {}
        for m in meals:
            buckets.setdefault(m["category"], []).append(m["id"])
        chosen = []
        while len(chosen) < 7:
            for cat in sorted(buckets):
                if buckets[cat] and len(chosen) < 7:
                    chosen.append(buckets[cat].pop(rnd.randrange(len(buckets[cat]))))

    if not args.include_unverified:
        held = [m for m in chosen if unverified_nutrition(by_id[m], ing_index)]
        chosen = [m for m in chosen if m not in held]
        for mid in held:
            print("held back: %s, %d kcal/serving is dominated by cooking fat"
                  % (mid, round(by_id[mid]["nutrition_per_serving"]["calories"])), file=sys.stderr)
        if held:
            print("%d recipe(s) held back. Verify the figure, add the id to "
                  "REVIEWED_FAT_OK, or pass --include-unverified." % len(held), file=sys.stderr)
        if not chosen:
            sys.exit("nothing left to render")

    for lang in (["ar", "en"] if args.lang == "both" else [args.lang]):
        for mid in chosen:
            render_meal(by_id[mid], ing_index, lang, args.out)
        print("%s: %d recipes, %d slides -> %s"
              % (lang, len(chosen), len(chosen) * 4, os.path.join(args.out, lang)))
        if len(chosen) > 1:
            print("   contact sheet: %s" % contact_sheet(chosen, by_id, lang, args.out))


if __name__ == "__main__":
    main()
