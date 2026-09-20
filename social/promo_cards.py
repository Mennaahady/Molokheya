#!/usr/bin/env python3
"""Brand cards for the account, as opposed to recipe cards for the catalogue.

render_cards.py publishes the catalogue: a dish, its ingredients, its macros. This
file publishes Molokheya itself, and the two have opposite jobs. A recipe card is
useful on its own, which is the point and also the cost. These say who the brand is
before there is anything to install.

**The feed is white and gold.** `--theme white` is the default, decided on
2026-09-20 with both themes rendered side by side. Green stays available for
stories and a launch moment. Do not mix them in one grid: they are strong enough
separately that alternating reads as two accounts rather than one with range.

**Nothing here carries an install CTA.** The app is not launched, so every card
ends on `تابعنا، التطبيق قريب` rather than a link in bio. A call to action that
goes nowhere costs more trust than the click it would have earned.

Twenty cards. Ten statements sharing one composition, ten posters with a layout
each, plus `week`, which is the only data-backed card and is not in the feed set:

    name why human egyptian budget numbers algorithm green beginning soon
    dish names categories count stamp contrast slow homes bilingual ask

Copy lives in promo_copy.py (statements) and promo_posters.py (posters), apart
from the drawing code, because it gets argued with far more often than the
layout does. Compositions and both palettes live in promo_layouts.py.

Card copy is taken from landing/index.html wherever the brand already says
something, rather than written fresh, so the account and the site tell one story.
The week's figures come out of seed/seed_data the same way the app computes them:
a price on a public card is a claim strangers will check.

Three things to know before adding a card:

**Run --check first.** It walks every string on every card against all four font
weights. A card added without its copy registered there can ship empty boxes, and
that has to include anything a layout draws directly rather than through a copy
field, such as the pull quote's quotation marks.

**Keep harakat off the cards.** The reshaper preserves them and at display size a
mark collides with the letter under it: مجانًا rendered as something reading مجائا,
and مولّدة has the same problem. Captions are set by the platform's own text
engine and keep their diacritics.

**Gold cannot carry text on white.** #F4C542 on white is about 1.7:1 against a 4.5
floor. In the white theme gold dominates as fill, with near-black type on top at
roughly 9:1. Small text that gold cannot carry goes to #1C7A43.

    python social/promo_cards.py --check
    python social/promo_cards.py --card name --lang both
    python social/promo_cards.py --card dish --lang ar --theme green

Output lands in social/out/promo/<theme>/<lang>/<card>/, beside a caption.txt.
"""

import argparse
import json
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import promo_layouts

from PIL import Image, ImageDraw

from promo_mark import circle_icon, lockup
from brand import (CANVAS, CREAM, GOLD, GREEN_TEXT, HAIRLINE, MARGIN, MUTED, ON_GREEN,
                   PRIMARY, DARK, chip, draw_text, font, gradient,
                   rule, shape, text_width, wrap)

for _stream in (sys.stdout, sys.stderr):
    try:
        _stream.reconfigure(encoding="utf-8", errors="replace")
    except (AttributeError, ValueError):
        pass

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SEED = os.path.join(ROOT, "seed", "seed_data")
ICON = os.path.join(ROOT, "landing", "assets", "icon.png")
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out", "promo")

W, H = CANVAS

# Set by main() before anything draws. One value, constant for a whole run, so it
# is not worth threading through every card signature.
#
# White and gold is the feed, chosen on 2026-09-20 with both themes rendered side
# by side. Green stays available for stories and a launch moment, but the two are
# strong enough separately that alternating them in one grid reads as two
# accounts rather than one with range.
THEME = "white"

# The app moved its light background off cream in commit 27366f6: cream sits at
# full saturation and read as artisan-food beige, and because cards took it too,
# a card and the page behind it were the same colour. The app now layers white
# cards on this, and the promo cards follow rather than staying on the old cream
# while the product they advertise has moved. Read from
# app/lib/core/theme/app_theme.dart, AppTheme.surfaceLight.
#
# It lives here rather than in brand.py because brand.py belongs to the recipe
# cards, which still legitimately use cream as their surface.
SURFACE_LIGHT = (251, 246, 239)   # #FBF6EF
CARD_WHITE = (255, 255, 255)

# A week of the main meal, for a household of four. Both halves of that sentence
# have to appear on the card: "a week for 380 pounds" read as a household's whole
# food bill would be a false claim, and this is the number people will argue with.
WEEK_DAYS = 7
WEEK_SERVINGS = 4

# The Egyptian week starts on Saturday. Short colloquial forms, not MSA, because
# that is how the days are said.
DAY_NAMES = {
    "ar": ["السبت", "الحد", "الاتنين", "التلات", "الاربع", "الخميس", "الجمعة"],
    "en": ["Saturday", "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday"],
}

L10N = {
    "ar": {
        "rtl": True,
        "kicker": "أسبوع اقتصادي",
        "headline": "غدا الأسبوع كله",
        "unit": "جنيه",
        # Western digits throughout, which is standard Egyptian usage and what the
        # rest of the card and the app both show. Mixing the two numeral sets on
        # one card looks like two people made it.
        "basis": "الغدا 7 أيام، لـ 4 أفراد",
        "per_day": "في اليوم",
        "footer": "الأسعار متحسبة من المكونات، مش تخمين.",
        # Pre-launch, so no install line and no link in bio. There is nothing in a
        # store to send anyone to yet, and a CTA that goes nowhere costs more
        # trust than the click it would have earned.
        #
        # Diacritics are avoided in card copy on purpose: the reshaper keeps
        # harakat and at this size a fathatan collides with the letter under it,
        # which turned مجانًا into something that read as مجائا. Captions are set
        # by Instagram's own text engine and can carry them.
        "cta": "تابعنا، التطبيق قريب.",
    },
    "en": {
        "rtl": False,
        "kicker": "An economical week",
        "headline": "A full week of dinners",
        "unit": "EGP",
        "basis": "Main meal, 7 days, for 4 people",
        "per_day": "a day",
        "footer": "Priced from the ingredients, not guessed.",
        "cta": "Follow along. Launching soon.",
    },
}


def load():
    with open(os.path.join(SEED, "meals.json"), encoding="utf-8") as fh:
        return json.load(fh)


def cost_of(meal):
    """Per-serving cost in EGP, rounded the way the app rounds it.

    app/lib/widgets/format_cost.dart rounds to the whole pound on purpose: an
    estimate computed from ingredient prices is not precise to the piaster, and
    showing decimals would be false precision. A card that disagreed with the
    screen it is advertising would be worse than one that said nothing.
    """
    return round(meal["cost_per_serving"]["egp"])


# --------------------------------------------------------------------- week ---
def pick_week(meals, rnd):
    """Seven evening meals, the way the week is actually eaten.

    Main dishes with soups and stews mixed in, because an Egyptian week is not
    seven main dishes: lentil soup nights are real, and they are what makes a
    weekly total honest rather than a parade of feast food.

    The card says `أسبوع اقتصادي`, an economical week, so the pick is drawn from
    the cheaper half of the priced catalogue and the label is the truth about what
    was picked. Drawing from the whole catalogue and still calling it economical
    would be the dishonest version; so would quietly taking the seven cheapest
    dishes in the file and calling it a week anyone would eat.
    """
    pool = [m for m in meals
            if m["category"] in ("mainDish", "soupStew") and m.get("cost_data_complete")]
    if len(pool) < WEEK_DAYS:
        sys.exit("not enough priced main dishes to build a week")

    pool.sort(key=cost_of)
    affordable = pool[:max(WEEK_DAYS * 2, len(pool) // 2)]
    stews = [m for m in affordable if m["category"] == "soupStew"]
    mains = [m for m in affordable if m["category"] == "mainDish"]
    if len(stews) < 2 or len(mains) < WEEK_DAYS - 2:
        sys.exit("the affordable half does not hold a varied week")

    chosen = rnd.sample(stews, 2) + rnd.sample(mains, WEEK_DAYS - 2)
    rnd.shuffle(chosen)
    return chosen


def week_card(meals, t, lang, rnd):
    rtl = t["rtl"]
    week = pick_week(meals, rnd)
    per_day = [cost_of(m) for m in week]
    total = sum(c * WEEK_SERVINGS for c in per_day)

    img = Image.new("RGB", (W, H), SURFACE_LIGHT)
    d = ImageDraw.Draw(img)

    # Green band carries the claim, cream body carries the evidence. The split is
    # the argument: a number up top that a reader can check line by line below it.
    band_h = 545
    img.paste(gradient((W, band_h), diagonal=0.35), (0, 0))

    start = W - MARGIN if rtl else MARGIN
    lockup(img, d, start, 56, size=58, on_dark=True, rtl=rtl, icon_path=ICON)

    chip(d, start, 155, t["kicker"], font(32, 600), ON_GREEN, (255, 255, 255, 0),
         rtl=rtl, outline=GOLD)

    draw_text(d, (start, 236), t["headline"], font(46, 600), ON_GREEN,
              align="start", rtl=rtl)

    # The total and its unit are positioned by hand rather than handed to bidi as
    # one string: a Latin-digit number beside an Arabic word is exactly the mixed
    # run that gets reordered, and formatCostEgp in the app hit the same thing.
    #
    # The number is anchored on the logical start edge, which in RTL is the right
    # edge, so it has to be right-anchored there. Drawing it left-anchored from
    # the right margin ran a three-digit total straight off the canvas.
    f_total = font(122, 700)
    f_unit = font(44, 600)
    num = str(total)
    num_w = text_width(num, f_total)
    gap = 20
    num_y, unit_y = 300, 372
    if rtl:
        d.text((start, num_y), num, font=f_total, fill=(255, 255, 255), anchor="ra")
        draw_text(d, (start - num_w - gap, unit_y), t["unit"], f_unit, GOLD,
                  align="start", rtl=True)
    else:
        d.text((start, num_y), num, font=f_total, fill=(255, 255, 255), anchor="la")
        draw_text(d, (start + num_w + gap, unit_y), t["unit"], f_unit, GOLD,
                  align="start", rtl=False)

    draw_text(d, (start, 452), t["basis"], font(32, 500), ON_GREEN,
              align="start", rtl=rtl)

    # The seven rows. Day on the logical start edge, dish in the middle, price on
    # the end edge, so the eye can run down the prices alone and add them up.
    y = band_h + 44
    row_h = 66

    # White card on the warm background, the layering the app adopted in 27366f6.
    # The week is a document, so it should sit on a surface rather than float on
    # the page the way it did when card and page were the same cream.
    d.rounded_rectangle([48, band_h + 18, W - 48, y + row_h * WEEK_DAYS - 2],
                        24, fill=CARD_WHITE)

    f_day = font(27, 500)
    f_dish = font(35, 600)
    f_cost = font(35, 700)
    end = MARGIN if rtl else W - MARGIN

    # The day column is measured, not guessed. A hard-coded 140 fitted the short
    # Egyptian forms and ran "Wednesday" straight into the dish beside it.
    day_col = max(text_width(n, f_day) for n in DAY_NAMES[lang]) + 34
    cost_col = max(text_width(str(c * WEEK_SERVINGS), f_cost) for c in per_day) + 30

    for i, meal in enumerate(week):
        name = meal["name_ar"] if lang == "ar" else meal["name_en"]
        day = DAY_NAMES[lang][i]
        cost = per_day[i] * WEEK_SERVINGS

        draw_text(d, (start, y + 6), day, f_day, MUTED, align="start", rtl=rtl)

        name_x = start - day_col if rtl else start + day_col
        max_w = W - MARGIN * 2 - day_col - cost_col
        draw_text(d, (name_x, y), wrap(name, f_dish, max_w)[0], f_dish, DARK,
                  align="start", rtl=rtl)

        draw_text(d, (end, y), str(cost), f_cost, GREEN_TEXT, align="end", rtl=rtl)

        if i < WEEK_DAYS - 1:
            d.rectangle([MARGIN, y + row_h - 14, W - MARGIN, y + row_h - 13], fill=HAIRLINE)
        y += row_h

    # Per-day average, which is the number that actually lands. A week is abstract,
    # and nobody budgets by the week.
    avg = round(total / WEEK_DAYS)
    y += 22
    d.rounded_rectangle([MARGIN, y, W - MARGIN, y + 96], 20, fill=PRIMARY)
    d.text((W / 2, y + 48), shape("%s %s %s" % (avg, t["unit"], t["per_day"])),
           font=font(42, 700), fill=(255, 255, 255), anchor="mm")

    y += 96 + 46
    draw_text(d, (W / 2, y), t["footer"], font(28, 500), MUTED, align="center", rtl=rtl)
    draw_text(d, (W / 2, y + 52), t["cta"], font(30, 600), GREEN_TEXT,
              align="center", rtl=rtl)

    rule(d, 0, H - 10, W, GOLD, 10)
    return img, {"week": [m["id"] for m in week], "total": total, "avg": avg,
                 "per_day": per_day}


def week_caption(t, lang, facts, meals_by_id):
    names = [meals_by_id[m]["name_ar" if lang == "ar" else "name_en"] for m in facts["week"]]
    if lang == "ar":
        return (
            "غدا الأسبوع كله لـ 4 أفراد بـ %d جنيه.\n\n"
            "%s\n\n"
            "يعني %d جنيه في اليوم للبيت كله. الأسعار متحسبة من المكونات "
            "واحد واحد، مش تخمين، وتقدر تغير عدد الأفراد والخطة تتحسب من أول وجديد.\n\n"
            "التطبيق قريب. تابعنا عشان تعرف أول ما ينزل.\n\n"
            "#ملوخية #اكل_اقتصادي #على_قد_الايد #جدول_اكل_اسبوعي #أكل_مصري "
            "#تخطيط_وجبات #اكل_بيتي #مطبخ_مصري #توفير"
            % (facts["total"], "، ".join(names), facts["avg"]))
    return (
        "A full week of dinners for four, at %d EGP.\n\n"
        "%s\n\n"
        "That is %d EGP a day for the whole household. Every price is computed from "
        "the ingredients one by one, not guessed, and changing the number of people "
        "recalculates the plan.\n\n"
        "The app is coming soon. Follow along to hear when it lands.\n\n"
        "#Molokheya #EgyptianFood #MealPlanning #BudgetCooking #Egypt #HomeCooking"
        % (facts["total"], ", ".join(names), facts["avg"]))


# --------------------------------------------------------------------- name ---
# The brand card, not a feature card. Nothing here describes what the app does,
# because a pre-launch account is introducing a name, not demonstrating a planner.
#
# Every line is taken from landing/index.html rather than written fresh. The
# promise about AI-generated recipes is the sharpest thing the brand says and it
# is already approved copy in both languages, so it carries as it stands.
NAME_CARD = {
    "ar": {
        "rtl": True,
        "wordmark": "ملوخية",
        "latin": "Molokheya",
        # No shadda on مولدة. The reshaper keeps harakat, and the same collision
        # that turned مجانًا into مجائا applies to any mark sitting over a letter
        # at display size. The landing page keeps مولّدة, where a browser sets it.
        "promise": "مفيش وصفات مولدة بالذكاء الاصطناعي.",
        "promise_2": "أكل بيتي حقيقي.",
        "origin": "صنع في مصر، لمطابخ مصرية.",
        "cta": "تابعنا، التطبيق قريب.",
    },
    "en": {
        "rtl": False,
        "wordmark": "Molokheya",
        "latin": "ملوخية",
        "promise": "No AI-generated recipes,",
        "promise_2": "and no shortcuts.",
        "origin": "Made in Egypt, for Egyptian kitchens.",
        "cta": "Follow along. Launching soon.",
    },
}


def name_card(meals, t, lang, rnd):
    """The name, the promise, the origin. One idea, held for a whole card."""
    t = NAME_CARD[lang]
    rtl = t["rtl"]

    pal = THEMES[THEME]
    img = base_image(THEME)
    d = ImageDraw.Draw(img)

    # The mark is the subject here, so it is centred and large rather than tucked
    # into a corner as a signature the way it is on the week card.
    icon_size = 190
    # On white the mark sits on a gold disc, which is what carries the theme on a
    # card that is otherwise all type.
    if pal["solid"] is not None:
        rad = icon_size // 2 + 46
        d.ellipse([W / 2 - rad, 238 + icon_size / 2 - rad,
                   W / 2 + rad, 238 + icon_size / 2 + rad], fill=pal["panel"])
    icon = circle_icon(ICON, icon_size)
    img.paste(icon, ((W - icon_size) // 2, 238), icon)

    d.text((W / 2, 496), shape(t["wordmark"]), font=font(118, 700),
           fill=pal["head"], anchor="ma")
    d.text((W / 2, 646), shape(t["latin"]), font=font(50, 500),
           fill=pal["closer"], anchor="ma")

    rule(d, W / 2 - 60, 742, W / 2 + 60, pal["accent"], 8)

    y = 826
    for line in (t["promise"], t["promise_2"]):
        d.text((W / 2, y), shape(line), font=font(46, 600), fill=pal["head"],
               anchor="ma")
        y += 74

    y += 46
    d.text((W / 2, y), shape(t["origin"]), font=font(36, 500), fill=pal["body"],
           anchor="ma")

    d.text((W / 2, H - 190), shape(t["cta"]), font=font(32, 600),
           fill=pal["closer"], anchor="ma")

    rule(d, 0, H - pal["rule_h"], W, pal["accent"], pal["rule_h"])
    return img, {}


def name_caption(t, lang, facts, meals_by_id):
    if lang == "ar":
        return (
            "ملوخية.\n\n"
            "اسم أكلة موجودة في كل بيت مصري، وده بالظبط اللي التطبيق عنه: "
            "الأكل اللي الناس بتعمله فعلا في بيوتها، مش اللي بيتظبط للصورة.\n\n"
            "مفيش وصفات مولّدة بالذكاء الاصطناعي، ومفيش طرق مختصرة. "
            "أكل بيتي حقيقي، متخطط على مقاس أسبوعك.\n\n"
            "التطبيق قريب. تابعنا عشان تعرف أول ما ينزل.\n\n"
            "#ملوخية #أكل_مصري #اكل_بيتي #مطبخ_مصري #صنع_في_مصر #وصفات_مصرية")
    return (
        "Molokheya.\n\n"
        "Named after a dish in every Egyptian home, which is exactly what this is "
        "about: the food people actually cook, not the food that photographs well.\n\n"
        "No AI-generated recipes and no shortcuts. Real, home-style Egyptian "
        "cooking, planned around your week.\n\n"
        "The app is coming soon. Follow along to hear when it lands.\n\n"
        "#Molokheya #EgyptianFood #HomeCooking #MadeInEgypt #Egypt")


# ---------------------------------------------------------------- statement ---
# Three more brand cards. None of them shows the product, because a pre-launch
# account is establishing a point of view, not demonstrating a planner.
#
# They share one layout: a kicker, a headline held over two or three lines, and
# one supporting sentence. Written as data rather than three near-identical draw
# functions, so the copy can be argued with without touching any drawing code.
from promo_copy import STATEMENTS
from promo_layouts import LAYOUTS, THEMES, base_image
from promo_posters import POSTERS
from promo_fresh import CTAS, FRESH, cta_for


def statement_card(name):
    """Build a draw function for one statement, closed over its copy."""

    def draw(meals, t, lang, rnd):
        c = STATEMENTS[name][lang]
        rtl = lang == "ar"
        pal = THEMES[THEME]

        img = base_image(THEME)
        head, body, kick = pal["head"], pal["body"], pal["kicker"]
        d = ImageDraw.Draw(img)

        # On white, a statement card is type on a field and nothing else, which
        # left the theme resting on one hairline at the foot. A spine down the
        # reading edge gives gold real presence without putting it anywhere it
        # would have to be read.
        if pal["solid"] is not None:
            spine = 30
            d.rectangle([W - spine, 0, W, H] if rtl else [0, 0, spine, H],
                        fill=pal["accent"])

        start = W - MARGIN if rtl else MARGIN
        lockup(img, d, start, 64, size=54, on_dark=pal["on_dark"], rtl=rtl,
                    icon_path=ICON)

        draw_text(d, (start, 236), c["kicker"], font(32, 600), kick,
                  align="start", rtl=rtl)

        # The headline is the card. It gets the middle third and nothing competes.
        y = 420
        for line in c["lines"]:
            draw_text(d, (start, y), line, font(84, 700), head, align="start", rtl=rtl)
            y += 118

        rule(d, start - 120 if rtl else start, y + 40,
             start if rtl else start + 120, pal["accent"], 8)

        y += 118
        for line in wrap(c["support"], font(42, 500), W - MARGIN * 2):
            draw_text(d, (start, y), line, font(42, 500), body, align="start", rtl=rtl)
            y += 62

        draw_text(d, (start, H - 268), c["closer"], font(36, 600), pal["closer"],
                  align="start", rtl=rtl)
        draw_text(d, (start, H - 196),
                  cta_for(sorted(STATEMENTS).index(name), lang), font(30, 500),
                  body, align="start", rtl=rtl)

        rule(d, 0, H - pal["rule_h"], W, pal["accent"], pal["rule_h"])
        return img, {}

    return draw


def statement_caption(name):
    def caption(t, lang, facts, meals_by_id):
        c = STATEMENTS[name][lang]
        follow = cta_for(sorted(STATEMENTS).index(name), lang)
        # Only the headline opens the caption. Folding the support line in too
        # made the `why` caption ask "what are we cooking tonight?" twice in
        # three lines, because the body opens on the same question.
        return "%s\n\n%s\n\n%s\n\n%s" % (
            " ".join(c["lines"]), c["body"], follow, c["tags"])

    return caption


# --------------------------------------------------------------------- green ---
# The identity card. The swatches are read from brand.py rather than typed, so
# this card cannot claim a colour the cards themselves are not drawn in. If the
# palette moves, this moves with it or the render fails loudly.
IDENTITY = {
    "ar": {
        "kicker": "الهوية",
        "headline": "أخضر الملوخية.",
        "swatches": ["الأخضر الأساسي", "أخضر الكتابة", "الدهبي"],
        "note": "لونين أخضر، مش واحد. التاني عشان الكتابة تفضل مقروءة.",
    },
    "en": {
        "kicker": "Identity",
        "headline": "The Molokheya green.",
        "swatches": ["Primary green", "Green for text", "Gold"],
        "note": "Two greens, not one. The second keeps green type legible.",
    },
}


def green_card(meals, t, lang, rnd):
    c = IDENTITY[lang]
    rtl = lang == "ar"

    pal = THEMES[THEME]
    img = base_image(THEME)
    d = ImageDraw.Draw(img)

    start = W - MARGIN if rtl else MARGIN
    lockup(img, d, start, 64, size=54, on_dark=pal["on_dark"], rtl=rtl,
                icon_path=ICON)

    draw_text(d, (start, 226), c["kicker"], font(32, 600), pal["kicker"],
              align="start", rtl=rtl)
    draw_text(d, (start, 292), c["headline"], font(72, 700), pal["head"],
              align="start", rtl=rtl)

    # The mark and the palette share one white panel. The swatches are inset from
    # the panel edge rather than sitting on the page margin, which had them
    # touching the rounded corner and reading as clipped.
    panel = [MARGIN, 420, W - MARGIN, 1130]
    pad = 44
    # The panel is white on green and gold on white, so the swatches always sit
    # on the opposite surface to the page and stay readable either way.
    d.rounded_rectangle(panel, 28, fill=pal["panel"])

    mark = 210
    icon = circle_icon(ICON, mark)
    img.paste(icon, ((W - mark) // 2, 462), icon)

    # Swatches, read from the palette the renderer actually draws with, so this
    # card cannot claim a colour the cards themselves are not drawn in.
    colours = [PRIMARY, GREEN_TEXT, GOLD]
    sw, gap = 92, 112
    top = 740
    for i, (rgb, label) in enumerate(zip(colours, c["swatches"])):
        row_y = top + i * gap
        x = panel[2] - pad - sw if rtl else panel[0] + pad
        # Outlined, because on the white theme the panel is gold and the
        # gold swatch sat on it invisibly.
        d.rounded_rectangle([x, row_y, x + sw, row_y + sw], 18, fill=rgb,
                            outline=pal["on_panel"], width=3)
        text_x = x - 28 if rtl else x + sw + 28
        draw_text(d, (text_x, row_y + 8), label, font(34, 600), pal["on_panel"],
                  align="start", rtl=rtl)
        draw_text(d, (text_x, row_y + 52), "#%02X%02X%02X" % rgb, font(29, 500),
                  pal["on_panel"], align="start", rtl=rtl)

    y = 1186
    for line in wrap(c["note"], font(30, 500), W - MARGIN * 2):
        draw_text(d, (start, y), line, font(30, 500), pal["body"],
                  align="start", rtl=rtl)
        y += 44

    rule(d, 0, H - pal["rule_h"], W, pal["accent"], pal["rule_h"])
    return img, {}


def green_caption(t, lang, facts, meals_by_id):
    if lang == "ar":
        return (
            "أخضر الملوخية.\n\n"
            "العلامة ورقة، والاسم أكلة، واللون أخضر الملوخية نفسها.\n\n"
            "وفيه لونين أخضر مش واحد: التاني موجود عشان أي كلام مكتوب "
            "بالأخضر على خلفية فاتحة يفضل مقروء لأي حد. تفصيلة صغيرة، "
            "بس دي نوع الشغل اللي التطبيق كله متعمل بيه.\n\n"
            "التطبيق قريب. تابعنا عشان تعرف أول ما ينزل.\n\n"
            "#ملوخية #هوية_بصرية #تصميم #أكل_مصري #صنع_في_مصر")
    return (
        "The Molokheya green.\n\n"
        "The mark is a leaf, the name is a dish, and the colour is the green of "
        "the dish itself.\n\n"
        "There are two greens rather than one. The second exists so that green "
        "text on a light background stays legible for everyone reading it. A small "
        "detail, but it is the kind of work the whole app is built out of.\n\n"
        "The app is coming soon. Follow along to hear when it lands.\n\n"
        "#Molokheya #BrandIdentity #Design #EgyptianFood #MadeInEgypt")


CARDS = {
    "name": (name_card, name_caption),
    "green": (green_card, green_caption),
    "week": (week_card, week_caption),
}
# Every statement post registers itself, so adding one is a copy edit in
# promo_copy.py and nothing else.
for _name in STATEMENTS:
    CARDS[_name] = (statement_card(_name), statement_caption(_name))


# -------------------------------------------------------------------- posters ---
def poster_card(name):
    """A post with a composition of its own, from promo_layouts."""

    def draw(meals, t, lang, rnd):
        spec = POSTERS[name]
        c = spec[lang]
        rtl = lang == "ar"

        pal = THEMES[THEME]
        img = base_image(THEME)
        d = ImageDraw.Draw(img)

        # Whatever the layout needs from the catalogue, loaded once here so no
        # drawing function has to know where the data lives.
        short = sorted((m["name_ar"] if lang == "ar" else m["name_en"]
                        for m in meals), key=len)[:40]
        rnd.shuffle(short)
        with open(os.path.join(SEED, "ingredients.json"), encoding="utf-8") as fh:
            ingredient_count = len(json.load(fh))
        ctx = {"names": short, "count": len(meals), "icon": ICON, "pal": pal,
               "ingredients": ingredient_count}

        LAYOUTS[spec["layout"]](img, d, c, lang, rtl, ctx)
        promo_layouts._chrome(img, d, lang, rtl, ICON,
                              cta_for(sorted(POSTERS).index(name), lang),
                              c.get("closer"), pal)
        return img, {}

    return draw


def poster_caption(name):
    def caption(t, lang, facts, meals_by_id):
        c = POSTERS[name][lang]
        # Indexed against POSTERS, not STATEMENTS. The two caption builders had
        # the same follow line, so a blind replace pointed this one at the wrong
        # list and every poster raised on its own name.
        follow = cta_for(sorted(POSTERS).index(name), lang)
        return "%s\n\n%s\n\n%s" % (c["body"], follow, c["tags"])

    return caption


POSTERS.update(FRESH)

for _name in POSTERS:
    CARDS[_name] = (poster_card(_name), poster_caption(_name))



# -------------------------------------------------------------------- check ---
def check_glyphs():
    """Every string this file draws, against every weight, before any batch.

    render_cards.py has the same gate for the catalogue and the reasoning is in
    social/README.md: a font can carry some presentation forms and not others, and
    Pillow draws a missing one as an empty box without complaining. Boxes on a
    published card cannot be taken back. This file adds strings of its own, so it
    needs its own walk rather than trusting the catalogue's.
    """
    from fontTools.ttLib import TTFont
    from brand import font_paths

    coverage = {p: set(TTFont(p).getBestCmap()) for p in font_paths()}
    cmap = set.intersection(*coverage.values())

    strings = []
    for lang, t in L10N.items():
        strings.extend(v for v in t.values() if isinstance(v, str))
        strings.extend(v for v in NAME_CARD[lang].values() if isinstance(v, str))
        strings.extend(DAY_NAMES[lang])
        # Every card's copy, not just the first two. A card added without its
        # strings walked here is a card that can ship tofu.
        for spec in STATEMENTS.values():
            strings.extend(v for v in spec[lang].values() if isinstance(v, str))
            strings.extend(spec[lang]["lines"])
        strings.extend(v for v in IDENTITY[lang].values() if isinstance(v, str))
        strings.extend(IDENTITY[lang]["swatches"])
        # The poster set, including its list items, and the two curly quote
        # marks the quote layout draws directly rather than through any copy
        # field. A character drawn outside a copy dict is exactly the kind that
        # ships as an empty box unnoticed.
        for spec in POSTERS.values():
            strings.extend(v for v in spec[lang].values() if isinstance(v, str))
            strings.extend(spec[lang].get("items", []))
        # Every sign-off, not just the one the old single CTA used.
        strings.extend(CTAS[lang])
        strings.extend(["“", "”"])
    meals = load()
    by_id = {m["id"]: m for m in meals}
    strings.extend(m["name_ar"] for m in meals)
    strings.extend(m["name_en"] for m in meals)
    for lang in ("ar", "en"):
        facts = {"week": [m["id"] for m in meals[:WEEK_DAYS]], "total": 380, "avg": 54,
                 "per_day": [0] * WEEK_DAYS}
        strings.append(CARDS["week"][1](L10N[lang], lang, facts, by_id))

    missing = {}
    for s in strings:
        for ch in shape(s):
            if ord(ch) not in cmap and not ch.isspace():
                missing.setdefault(hex(ord(ch)), set()).add(s)
    if missing:
        for cp, examples in sorted(missing.items()):
            print("  MISSING %s in %d string(s), e.g. %r"
                  % (cp, len(examples), sorted(examples)[0][:60]))
        sys.exit("%d codepoint(s) would render as tofu" % len(missing))
    print("glyph check: %d strings, every codepoint covered across %d weights"
          % (len(strings), len(coverage)))


# --------------------------------------------------------------------- main ---
def main():
    ap = argparse.ArgumentParser(description="Render Molokheya app promo cards.")
    ap.add_argument("--card", choices=sorted(CARDS), help="which card to render")
    ap.add_argument("--check", action="store_true", help="glyph coverage, render nothing")
    ap.add_argument("--lang", choices=["ar", "en", "both"], default="ar")
    ap.add_argument("--seed", type=int, default=None, help="make the pick reproducible")
    ap.add_argument("--theme", choices=sorted(THEMES), default="white",
                    help="white leading on gold (the feed), or the green gradient")
    ap.add_argument("--out", default=OUT)
    args = ap.parse_args()

    if args.check:
        check_glyphs()
        return
    if not args.card:
        sys.exit("pass --card week, or --check")

    global THEME
    THEME = args.theme

    meals = load()
    by_id = {m["id"]: m for m in meals}
    builder, captioner = CARDS[args.card]

    for lang in (["ar", "en"] if args.lang == "both" else [args.lang]):
        rnd = random.Random(args.seed)
        img, facts = builder(meals, L10N[lang], lang, rnd)
        d = os.path.join(args.out, args.theme, lang, args.card)
        os.makedirs(d, exist_ok=True)
        path = os.path.join(d, "1-%s.png" % args.card)
        img.save(path, "PNG", optimize=True)
        with open(os.path.join(d, "caption.txt"), "w", encoding="utf-8", newline="\n") as fh:
            fh.write(captioner(L10N[lang], lang, facts, by_id))
        print("%s: %s" % (lang, path))
        # Only the data-backed cards have figures to report. A brand card has no
        # numbers on it by design, so there is nothing to print back.
        if "total" in facts:
            print("   %d EGP total, %d a day, from %s"
                  % (facts["total"], facts["avg"], ", ".join(facts["week"])))


if __name__ == "__main__":
    main()
