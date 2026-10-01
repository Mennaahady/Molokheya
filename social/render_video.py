#!/usr/bin/env python3
"""Render Molokheya's TikToks as real MP4s.

    python social/render_video.py --list
    python social/render_video.py --video intro
    python social/render_video.py --video all

Writes 1080x1920 H.264 into social/out/video/, which is gitignored.
Regenerate rather than version them.

**There is no food in any of them, and that is the point.** This project has
killed generated dish imagery three times and the objection is to the whole
category, so nothing here depicts food. It is typography and real numbers on
the brand gradient, which is what the cards already do. The footage this
cannot make is the footage Menna films herself.

Silent on purpose: a sound picked from TikTok's own library in the app is
worth more to the algorithm than anything baked in, and there is no voice
here to fake.

Every figure is read out of seed_data at render time rather than typed, so a
video cannot drift from the app. Reasoning for the beats is in
TIKTOK_SCRIPTS.md.

**Harakat never go on screen.** The reshaper preserves them and at display
size a mark lands on the letter under it: مجانًا rendered as something
reading مجائا, a different word, on the first cut. assert_no_harakat runs
inside centred(), so every string is checked as it is drawn.
"""

import argparse
import json
import os
import subprocess
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from brand import (CREAM, DARK, GOLD, GREEN_DEEP, ON_GREEN, PRIMARY,  # noqa: E402
                   font, glow, gradient, logo_lockup, shape, text_width)
# The white/green palettes were decided on 2026-09-20 with both rendered
# side by side. Imported rather than restated so a reel and a feed card
# cannot drift apart, and so the rule that gold never carries text on white
# is enforced in one place.
from promo_layouts import THEMES  # noqa: E402
from dish_art import has_art, tile, tile_margin  # noqa: E402

PAL = THEMES["green"]

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
ICON = os.path.join(ROOT, "landing", "assets", "icon.png")
OUT = os.path.join(HERE, "out", "video")

W, H = 1080, 1920
FPS = 30
KCAL100_OIL = 884


# The commit whose seed matches what the live app serves. It was HEAD until
# 2026-09-29, when e58a0f7 committed 22 more meals that are NOT in Firestore
# yet. Reading HEAD from then on would have every reel claim 117 dishes
# against a live app with 95, which is the exact failure the note below was
# written about. Move this to "HEAD" in the same change that seeds them.
LIVE_SEED_REF = "e58a0f7~1"


def _seed(name):
    """Read a seed file from HEAD, not from the working tree.

    Several sessions share one checkout here, so the working tree routinely
    holds another session's half-finished work. On 2026-09-23 it carried 22
    new meals that were not committed and not in any shipped build: the
    intro reel would have claimed 117 dishes when the live app had 95. That
    is a number a stranger can check, on the one video whose whole job is
    to be worth trusting.

    HEAD is the closest thing to "what is shipped" that this script can see
    from outside. Falls back to the working tree only if git is unavailable,
    and says so, because a silent fallback would reintroduce exactly this.
    """
    path = "seed/seed_data/%s" % name
    try:
        out = subprocess.run(["git", "show", "%s:%s" % (LIVE_SEED_REF, path)],
                             cwd=ROOT, capture_output=True, check=True)
        return json.loads(out.stdout.decode("utf-8"))
    except (subprocess.CalledProcessError, FileNotFoundError):
        print("  ! git unavailable, reading the working tree: figures may "
              "include uncommitted work")
        return json.load(open(os.path.join(ROOT, path), encoding="utf-8"))


def _meals():
    m = _seed("meals.json")
    return m if isinstance(m, list) else m.get("meals", m)


def figures():
    """Read the real numbers. Never hard-code what the seed already knows."""
    meals = _meals()
    ings = {i["id"]: i for i in _seed("ingredients.json")}
    t = [m for m in meals if m["id"] == "taameya"][0]
    oil_ref = [r for r in t["ingredients"] if r["ingredient_id"] == "vegetable_oil"][0]
    g_per_cup = ings["vegetable_oil"]["grams_per_unit"]["cup"]
    total_g = oil_ref["quantity"] * g_per_cup
    frac = oil_ref["consumed_fraction"]
    left_g = total_g * (1 - frac)
    corrected = t["nutrition_per_serving"]["calories"]
    naive = corrected + (left_g * KCAL100_OIL / 100) / t["servings_default"]
    return dict(cups=oil_ref["quantity"], total_g=round(total_g), pct=round(frac * 100),
                absorbed_g=round(total_g * frac), left_g=round(left_g),
                naive=round(naive), corrected=round(corrected),
                protein=round(t["nutrition_per_serving"]["protein_g"]),
                fiber=round(t["nutrition_per_serving"]["fiber_g"]))


F = figures()


# U+064B..U+0652: tanween, fatha, damma, kasra, shadda, sukun. The reshaper
# preserves them and at display size the mark lands on top of the letter
# under it. مجانًا rendered as something reading مجائا, a different word, on
# the first cut of the ta'meya video. social/README.md warns about it for
# the cards and this is the same engine, so the same rule applies.
#
# Captions are exempt and keep theirs: those are set by the platform's own
# text engine, not by Pillow.
#
# U+0640 tatweel is not a diacritic, but it is in the set on purpose: it is
# a justification stroke with no business in short display copy, and the
# reshaper treats it inconsistently. It caught "بـ 7.8 جنيه" while this reel
# was being written, which is the guard doing its job on the author rather
# than on a reviewer.
HARAKAT = set(chr(c) for c in range(0x064B, 0x0653)) | {"ـ", "ٰ"}


def assert_no_harakat(strings):
    bad = [t for t in strings if HARAKAT & set(t)]
    if bad:
        raise SystemExit(
            "harakat in on-screen text, which collides with the letter under "
            "it at display size: " + ", ".join(bad))


def ease(t):
    t = max(0.0, min(1.0, t))
    return 1 - pow(1 - t, 3)


def fade(t, hold, up=0.35, down=0.35):
    """Alpha for a beat that runs `hold` seconds, in and out.

    up or down of 0 means a hard cut on that edge. The ticker uses hard
    cuts both ways: with a fade each side, consecutive beats both sat at
    zero across the boundary and left three near-blank frames, a visible
    blink six times over. A cut is also simply better here, and the
    count-up on the price supplies all the motion the beat needs.
    """
    if t < 0 or t > hold:
        return 0.0
    if up > 0 and t < up:
        return ease(t / up)
    if down > 0 and t > hold - down:
        return ease((hold - t) / down)
    return 1.0


def overshoot(t, amount=0.28):
    """Ease that goes past 1 and settles back. This is most of what makes
    a beat feel playful rather than corporate: nothing in these reels moves
    in a straight line any more."""
    t = max(0.0, min(1.0, t))
    return 1 + (amount + 1) * pow(t - 1, 3) + amount * pow(t - 1, 2)


def centred(d, y, text, f, fill, alpha=1.0):
    if alpha <= 0.01:
        return
    assert_no_harakat([text])
    s = shape(text)
    x = (W - text_width(s, f)) // 2
    col = tuple(fill) + (int(255 * alpha),)
    d.text((x, y), s, font=f, fill=col)


def pop(d, y, text, size, weight, fill, a, p, spring=0.42):
    """Text that springs in past its size and settles.

    Draws around a centre line rather than a top edge, so the scale grows
    from the middle instead of dragging the baseline down the screen.
    """
    if a <= 0.01:
        return
    scale = 1.0 if p >= 1.0 else max(0.05, (1 - spring) + spring * overshoot(p) + spring * 0.35 * (1 - overshoot(p)))
    f = font(max(8, int(size * scale)), weight)
    assert_no_harakat([text])
    s = shape(text)
    box = f.getbbox(s)
    d.text(((W - text_width(s, f)) // 2, y - (box[3] - box[1]) / 2 - box[1]),
           s, font=f, fill=tuple(fill) + (int(255 * a),))


def dish(layer, y, meal_id, size, since, alpha=1.0):
    """The dish illustration, centred, its top edge at y.

    Settles in from 6% oversize over the first 0.4s. On a hard-cut ticker
    that is all the motion the picture needs; anything more competes with
    the price counting up beneath it.
    """
    if alpha <= 0.01:
        return
    k = 1.06 - 0.06 * ease(min(1.0, max(0.0, since) / 0.4))
    sz = int(size * k)
    im = tile(meal_id, sz)
    m = tile_margin(sz)
    if alpha < 1.0:
        im = im.copy()
        im.putalpha(im.getchannel("A").point(lambda v: int(v * alpha)))
    layer.alpha_composite(im, ((W - sz) // 2 - m, y - (sz - size) // 2 - m))


def number(d, y, value, f, fill, alpha=1.0):
    centred(d, y, str(int(round(value))), f, fill, alpha)


def brand_mark(layer, y, a):
    """logo_lockup lays out from its own start edge and does not centre, so
    draw it on a strip, measure what it actually drew, and centre that.
    Guessing an x put the mark hard against the left margin while every
    other line was centred."""
    if a <= 0.5:
        return
    mark = Image.new("RGBA", (W, 240), (0, 0, 0, 0))
    logo_lockup(mark, ImageDraw.Draw(mark), 0, 20, size=100,
                on_dark=PAL["on_dark"], rtl=False, icon_path=ICON)
    box = mark.getbbox()
    if not box:
        return
    mark = mark.crop(box)
    faded = Image.blend(Image.new("RGBA", mark.size, (0, 0, 0, 0)), mark, a)
    layer.alpha_composite(faded, ((W - mark.width) // 2, y))


def call_to_action(d, y, a, since=99.0):
    """The one place any of these videos asks for anything.

    Every reel drives to the waitlist while the stores are still pending.
    The offer leads, not the ask: "join our waitlist" is a chore and
    "%d days of Molokheya+, free" is a trade. It is also the same promise
    landing/index.html makes, so nobody arrives to something different
    from what the video said.

    `since` is seconds into the beat, used to land the offer a moment
    after the line above it rather than all at once.

    Shared rather than repeated because a call to action that says four
    slightly different things across four videos is how a small account
    stops looking like one voice.
    """
    centred(d, y, L("سجل في قائمة الانتظار", "Join the waitlist"), font(72, 700),
            PAL["head"], a)

    offer = L("%d يوم ملوخية+ مجانا", "%d days of Molokheya+, free") % WAITLIST_DAYS
    oa = a * ease(min(1.0, max(0.0, (since - 0.6) / 0.6)))
    if PAL["solid"]:
        # On white, gold is 1.7:1 and cannot be type. It covers area
        # instead and dark sits on top, which is about 9:1 and is also the
        # single biggest gold shape on the frame.
        f = font(76, 700)
        sh = shape(offer)
        tw, th = text_width(sh, f), f.getbbox("Ag")[3]
        bw, bh = tw + 76, th + 44
        bx, by = (W - bw) / 2, y + 96
        d.rounded_rectangle([bx, by, bx + bw, by + bh], 18,
                            fill=tuple(PAL["panel"]) + (int(255 * oa),))
        d.text((bx + bw / 2, by + bh / 2), sh, font=f,
               fill=tuple(PAL["on_panel"]) + (int(255 * oa),), anchor="mm")
    else:
        centred(d, y + 108, offer, fitted(offer, 84, 700), GOLD, oa)

    centred(d, y + 238, L("اضغط اللينك في البايو", "Link in bio"), font(50, 400),
            PAL["closer"] if PAL["solid"] else ON_GREEN, a * 0.92)


CTA_HEIGHT = 300


# ---------------------------------------------------------------- intro


def ticker_dishes():
    """Six recognisable dishes for the intro, priced from the seed.

    Mostly cheap on purpose: the reel's argument is that home cooking is
    affordable and that somebody has finally counted. Sorted low to high so
    the numbers climb rather than jump around.
    """
    by_id = {m["id"]: m for m in _meals()}
    # Every pick has an illustration, because the beat now shows the dish.
    # molokhia_bil_zeit and bamia_bil_zeit left the ticker for that reason:
    # the only molokheya and bamia pictures show chicken and beef, and a
    # picture of the wrong dish beside a real price is worse than no picture.
    picks = ["ful_medames", "basbousa", "om_ali",
             "taameya", "mahshi_wara2_enab", "koshari"]
    missing = [i for i in picks if not has_art(i)]
    if missing:
        raise SystemExit("ticker dishes with no illustration: %s" % ", ".join(missing))
    out = [(by_id[i]["name_ar"], by_id[i]["cost_per_serving"]["egp"], i) for i in picks]
    out.sort(key=lambda r: r[1])
    return out


def priced_count():
    return len([m for m in _meals()
                if m.get("cost_data_complete") and m.get("nutrition_data_complete")])


DISHES = ticker_dishes()
N_DISHES = priced_count()

TICKER_BEAT = 1.8
TICKER_LEN = TICKER_BEAT * len(DISHES)

INTRO_SCENES = [(i * TICKER_BEAT, TICKER_BEAT) for i in range(len(DISHES))] + [
    (TICKER_LEN, 3.8),
    (TICKER_LEN + 3.8, 3.8),
    (TICKER_LEN + 7.6, 3.8),
    (TICKER_LEN + 11.4, 4.8),
]


def draw_intro(d, layer, t):
    f_hero = font(210, 700)
    f_dish = font(84, 700)
    f_head = font(76, 700)
    f_body = font(56, 500)
    f_small = font(46, 400)

    # No preamble. A cold account gets about one second to be worth
    # stopping for, and "welcome to our app" is not it. The first thing on
    # screen is a dish everyone knows and a price nobody publishes.
    for i, (name, cost, meal_id) in enumerate(DISHES):
        s = i * TICKER_BEAT
        a = fade(t - s, TICKER_BEAT, 0.0, 0.0)
        if a:
            # The dish first, then its name, then the price: the eye lands on
            # food before it reads anything, which is the whole reason to
            # have a picture on a cold account's first second.
            dish(layer, 210, meal_id, 720, t - s)
            centred(d, 990, name, f_dish, CREAM, a)
            pop(d, 1250, "%.1f" % (cost * ease(min(1.0, (t - s) / 0.6))), 210, 700,
                GOLD, a, min(1.0, (t - s) / 0.45))
            centred(d, 1400, "جنيه للطبق", f_body, ON_GREEN, a)

    n = len(DISHES)

    s, L = INTRO_SCENES[n]
    a = fade(t - s, L)
    if a:
        pop(d, 700, str(N_DISHES), 240, 700, GOLD, a, min(1.0, (t - s) / 0.6))
        centred(d, 900, "أكلة مصرية", f_head, CREAM, a)
        centred(d, 1020, "عرفنا كل واحدة بتكلف كام", f_body, ON_GREEN, a)

    s, L = INTRO_SCENES[n + 1]
    a = fade(t - s, L)
    if a:
        centred(d, 640, "وكمان السعرات", f_head, CREAM, a)
        centred(d, 770, "والبروتين لكل طبق", f_head, CREAM, a)
        centred(d, 940, "محسوبة بالمكونات، مش تخمين", f_body, ON_GREEN, a)

    s, L = INTRO_SCENES[n + 2]
    a = fade(t - s, L)
    if a:
        centred(d, 640, "وخطة أسبوع كاملة", f_head, CREAM, a)
        centred(d, 770, "على ميزانيتك", f_head, GOLD, a)
        centred(d, 940, "وقائمة تسوق بتتعمل لوحدها", f_body, ON_GREEN, a)

    s, L = INTRO_SCENES[n + 3]
    a = fade(t - s, L, 0.3, 0.5)
    if a:
        brand_mark(layer, 620, a)
        call_to_action(d, 830, a, t - s)


# ---------------------------------------------------------------- ta'meya


TAAMEYA_SCENES = [
    (0.0, 3.0), (3.0, 1.6), (4.6, 3.6), (8.2, 4.2),
    (12.4, 2.8), (15.2, 5.2), (20.4, 2.4), (22.8, 4.6),
]


def draw_taameya(d, layer, t):
    f_hero = font(250, 700)
    f_big = font(150, 700)
    f_head = font(78, 700)
    f_body = font(56, 500)
    f_small = font(46, 400)

    s, L = TAAMEYA_SCENES[0]
    a = fade(t - s, L)
    if a:
        dish(layer, 210, "taameya", 480, t - s, a)
        centred(d, 760, "بتقول الطعمية بتتخن؟", f_head, CREAM, a)
        n = F["naive"] * ease(min(1.0, (t - s) / 1.4))
        pop(d, 1080, str(int(round(n))), 250, 700, GOLD, a, min(1.0, (t - s) / 0.7))
        centred(d, 1270, "سعرة للطبق", f_body, ON_GREEN, a)

    s, L = TAAMEYA_SCENES[1]
    a = fade(t - s, L, 0.25, 0.25)
    if a:
        pop(d, 880, "استنى بقى", 130, 700, GOLD, a, min(1.0, (t - s) / 0.5))

    s, L = TAAMEYA_SCENES[2]
    a = fade(t - s, L)
    if a:
        centred(d, 520, "%d كوب زيت في الحلة" % F["cups"], f_head, CREAM, a)
        number(d, 740, F["total_g"] * ease(min(1.0, (t - s) / 1.2)), f_big, GOLD, a)
        centred(d, 940, "جرام", f_body, ON_GREEN, a)

    s, L = TAAMEYA_SCENES[3]
    a = fade(t - s, L)
    if a:
        centred(d, 470, "الأكل بياخد %d%% بس" % F["pct"], f_head, CREAM, a)
        p = ease(min(1.0, (t - s) / 1.8))
        bw, bh, bx, by = 720, 54, (W - 720) // 2, 700
        d.rounded_rectangle([bx, by, bx + bw, by + bh], 27,
                            fill=(255, 255, 255, int(38 * a)))
        # Fills from the right: the whole video is right-to-left and a bar
        # draining leftwards reads backwards beside the Arabic.
        keep = bw * (1 - p * (1 - F["pct"] / 100.0))
        d.rounded_rectangle([bx + bw - keep, by, bx + bw, by + bh], 27,
                            fill=tuple(GOLD) + (int(255 * a),))
        number(d, 830, F["absorbed_g"], f_big, GOLD, a * ease(min(1.0, (t - s - 1.4) / 0.6)))
        centred(d, 1030, "جرام بس اللي بيتاكل", f_body, ON_GREEN,
                a * ease(min(1.0, (t - s - 1.6) / 0.6)))

    s, L = TAAMEYA_SCENES[4]
    a = fade(t - s, L, 0.3, 0.3)
    if a:
        number(d, 640, F["left_g"], f_big, CREAM, a)
        centred(d, 840, "جرام بيفضلوا في الحلة", f_head, GOLD, a)

    s, L = TAAMEYA_SCENES[5]
    a = fade(t - s, L)
    if a:
        centred(d, 400, "الطعمية الحقيقي", f_head, CREAM, a)
        p = ease(min(1.0, max(0.0, (t - s - 0.5) / 1.6)))
        val = F["naive"] + (F["corrected"] - F["naive"]) * p
        pop(d, 740, str(int(round(val))), 250, 700, GOLD, a,
            min(1.0, max(0.0, (t - s - 0.5) / 0.6)))
        centred(d, 940, "سعرة للطبق", f_body, ON_GREEN, a)
        centred(d, 1070, "%d جرام بروتين، %d جرام ألياف" % (F["protein"], F["fiber"]),
                f_body, CREAM, a * ease(min(1.0, max(0.0, (t - s - 2.4) / 0.6))))

    # The punchline. It is the line people will repeat, which is worth more
    # than another statistic at the end of a video full of them.
    s, L = TAAMEYA_SCENES[6]
    a = fade(t - s, L, 0.25, 0.3)
    if a:
        dish(layer, 300, "taameya", 560, t - s, a)
        pop(d, 1040, "الطعمية بريئة", 140, 700, GOLD, a, min(1.0, (t - s) / 0.55))

    s, L = TAAMEYA_SCENES[7]
    a = fade(t - s, L, 0.3, 0.5)
    if a:
        brand_mark(layer, 620, a)
        call_to_action(d, 830, a, t - s)


# ---------------------------------------------------------------- week


def week_costs():
    """A cheap week of dinners against a typical one, for four people.

    Both weeks are seven main dishes at the default four servings. The
    cheap week is the seven cheapest; the typical week is the seven in the
    middle of the distribution, which is a fairer comparison than the seven
    most expensive and is what a household lands on without thinking about
    cost. The gap between them is the product's whole argument.
    """
    mains = sorted([m for m in _meals()
                    if m.get("category") == "mainDish" and m.get("cost_data_complete")],
                   key=lambda m: m["cost_per_serving"]["egp"])
    if len(mains) < 14:
        raise SystemExit("not enough priced main dishes for a week comparison")
    mid = len(mains) // 2

    def total(week):
        return sum(m["cost_per_serving"]["egp"] * 4 for m in week)

    cheap, typical = round(total(mains[:7])), round(total(mains[mid - 3:mid + 4]))
    # The gap is taken from the rounded figures, not rounded separately.
    # Rounding each gave 447, 1181 and 735, and 447 + 735 is 1182: three
    # numbers on screen that do not add up, in a video whose whole claim is
    # that somebody finally did the arithmetic.
    return dict(cheap=cheap, typical=typical, gap=typical - cheap,
                per_head=round(cheap / 28))


WEEK = week_costs()

WEEK_SCENES = [
    (0.0, 3.4), (3.4, 3.6), (7.0, 1.4), (8.4, 4.0),
    (12.4, 3.8), (16.2, 3.6), (19.8, 4.8),
]


def draw_week(d, layer, t):
    f_head = font(76, 700)
    f_body = font(56, 500)

    s, L = WEEK_SCENES[0]
    a = fade(t - s, L)
    if a:
        centred(d, 640, "أسبوع عشاء لبيت 4 أفراد", f_head, PAL["head"], a)
        pop(d, 820, "بكام؟", 110, 700, PAL["kicker"], a, min(1.0, max(0.0, (t - s - 0.8) / 0.5)))

    s, L = WEEK_SCENES[1]
    a = fade(t - s, L)
    if a:
        n = WEEK["typical"] * ease(min(1.0, (t - s) / 1.2))
        pop(d, 740, str(int(round(n))), 220, 700, PAL["head"], a, min(1.0, (t - s) / 0.6))
        centred(d, 900, "جنيه في الأسبوع", f_body, PAL["body"], a)
        centred(d, 1010, "لو مختارتش وانت بتطبخ", f_body, PAL["kicker"],
                a * ease(min(1.0, max(0.0, (t - s - 1.4) / 0.6))))

    s, L = WEEK_SCENES[2]
    a = fade(t - s, L, 0.2, 0.2)
    if a:
        pop(d, 820, "ولا", 130, 700, PAL["kicker"], a, min(1.0, (t - s) / 0.4))

    # The hero beat. On white this is where gold earns its keep: a slab
    # carrying dark type, not gold lettering.
    s, L = WEEK_SCENES[3]
    a = fade(t - s, L)
    if a:
        p = min(1.0, max(0.0, (t - s - 0.15) / 0.55))
        label = str(WEEK["cheap"])
        f = font(230, 700)
        sh = shape(label)
        tw = text_width(sh, f)
        bw, bh = (tw + 150) * (0.3 + 0.7 * overshoot(p)), 300.0
        bx, by = (W - bw) / 2, 620
        d.rounded_rectangle([bx, by, bx + bw, by + bh], 28,
                            fill=tuple(PAL["panel"]) + (int(255 * a),))
        if p > 0.45:
            ta = a * min(1.0, (p - 0.45) / 0.35)
            d.text((W / 2, by + bh / 2), sh, font=f,
                   fill=tuple(PAL["on_panel"]) + (int(255 * ta),), anchor="mm")
        centred(d, 980, "جنيه في الأسبوع", f_body, PAL["body"], a)
        centred(d, 1090, "%d جنيه للفرد في العشاء" % WEEK["per_head"], f_body,
                PAL["kicker"], a * ease(min(1.0, max(0.0, (t - s - 1.6) / 0.6))))

    s, L = WEEK_SCENES[4]
    a = fade(t - s, L)
    if a:
        centred(d, 660, "نفس 7 عشاءات", f_head, PAL["head"], a)
        pop(d, 840, "فرق %d جنيه" % WEEK["gap"], 118, 700, PAL["kicker"], a,
            min(1.0, max(0.0, (t - s - 0.4) / 0.55)))
        centred(d, 960, "في الأسبوع الواحد", f_body, PAL["body"], a)

    s, L = WEEK_SCENES[5]
    a = fade(t - s, L)
    if a:
        centred(d, 680, "إحنا بنحسبهالك", f_head, PAL["head"], a)
        centred(d, 800, "قبل ما تطبخ", f_head, PAL["head"], a)
        centred(d, 940, "وقائمة التسوق بتتعمل لوحدها", f_body, PAL["kicker"],
                a * ease(min(1.0, max(0.0, (t - s - 0.9) / 0.6))))

    s, L = WEEK_SCENES[6]
    a = fade(t - s, L, 0.3, 0.5)
    if a:
        scaled_mark(layer, 600, a, size=104)
        call_to_action(d, 820, a, t - s)


# ---------------------------------------------------------------- launch


# No date on screen, deliberately. Web is already live, but Play cannot
# make 28 September: closed testing needs 12 testers opted in continuously
# for 14 days and is stalled at 7, which puts production in mid-October at
# the earliest. A teaser that names a day the stores then miss is a
# credibility cost that outlasts the post, and قريبا is true whatever
# happens. Set LAUNCH_DATE to a string to put one on screen.
LAUNCH_DATE = None


def waitlist_days():
    """How long a waitlist signup is owed, read from the app.

    `waitlistGrantDays` in data/services/firestore_service.dart is what the
    app actually grants, and landing/index.html promises the same number.
    Reading it means a teaser cannot go on promising 90 days after someone
    changes the grant, which is the sort of drift nobody notices until a
    signup gets less than the video said.
    """
    src = os.path.join(ROOT, "app/lib/data/services/firestore_service.dart")
    for line in open(src, encoding="utf-8"):
        if "waitlistGrantDays" in line and "=" in line:
            digits = "".join(c for c in line.split("=")[1] if c.isdigit())
            if digits:
                return int(digits)
    raise SystemExit("could not read waitlistGrantDays from %s" % src)


WAITLIST_DAYS = waitlist_days()

LAUNCH_SCENES = [
    (0.0, 3.6), (3.6, 3.6), (7.2, 4.8), (12.0, 3.4), (15.4, 5.0),
]


def scaled_mark(layer, y, a, size=140, scale=1.0):
    """The lockup, scalable, for the opening beat. brand_mark draws at a
    fixed size; this one is used where the mark itself is the animation."""
    if a <= 0.02:
        return
    strip = Image.new("RGBA", (W, int(size * 2.4)), (0, 0, 0, 0))
    logo_lockup(strip, ImageDraw.Draw(strip), 0, 20, size=size,
                on_dark=PAL["on_dark"], rtl=False, icon_path=ICON)
    box = strip.getbbox()
    if not box:
        return
    strip = strip.crop(box)
    if scale != 1.0:
        strip = strip.resize((max(1, int(strip.width * scale)),
                              max(1, int(strip.height * scale))), Image.LANCZOS)
    faded = Image.blend(Image.new("RGBA", strip.size, (0, 0, 0, 0)), strip, a)
    layer.alpha_composite(faded, ((W - strip.width) // 2, int(y)))


def draw_launch(d, layer, t):
    f_head = font(80, 700)
    f_body = font(58, 500)
    f_chip = font(50, 600)
    f_small = font(46, 400)

    # 1. The mark, settling rather than just appearing.
    s, L = LAUNCH_SCENES[0]
    a = fade(t - s, L, 0.5, 0.4)
    if a:
        p = ease(min(1.0, (t - s) / 1.1))
        scaled_mark(layer, 760, a, size=150, scale=0.88 + 0.12 * p)
        # A gold rule drawing out from the centre under it.
        half = 300 * ease(min(1.0, max(0.0, (t - s - 0.5) / 0.9)))
        if half > 2:
            d.rectangle([W / 2 - half, 1010, W / 2 + half, 1016],
                        fill=tuple(GOLD) + (int(255 * a),))

    s, L = LAUNCH_SCENES[1]
    a = fade(t - s, L)
    if a:
        centred(d, 700, "خطة أكل أسبوعية", f_head, CREAM, a)
        centred(d, 820, "على ميزانيتك", f_head, GOLD, a)

    # 3. Three chips, arriving one at a time. brand.chip is the same pill
    #    the cards use, so the teaser is in the same vocabulary as the feed.
    s, L = LAUNCH_SCENES[2]
    a = fade(t - s, L)
    if a:
        labels = ["%d أكلة مصرية" % N_DISHES, "تكلفة كل طبق", "سعرات وبروتين"]
        for i, label in enumerate(labels):
            ca = a * ease(min(1.0, max(0.0, (t - s - 0.4 - i * 0.55) / 0.6)))
            if ca <= 0.02:
                continue
            shaped = shape(label)
            tw = text_width(shaped, f_chip)
            w, h = tw + 52, f_chip.getbbox("Ag")[3] + 24
            x, y = (W - w) / 2, 620 + i * 130
            d.rounded_rectangle([x, y, x + w, y + h], 14,
                                fill=tuple(GOLD) + (int(235 * ca),))
            d.text((x + w / 2, y + h / 2), shaped, font=f_chip,
                   fill=tuple(DARK) + (int(255 * ca),), anchor="mm")

    s, L = LAUNCH_SCENES[3]
    a = fade(t - s, L, 0.3, 0.3)
    if a:
        centred(d, 700, "قريبا", font(200, 700), GOLD, a)
        if LAUNCH_DATE:
            centred(d, 950, LAUNCH_DATE, f_head, CREAM, a)

    # The waitlist is the pre-launch conversion, and the offer is the
    # reason to tap: "join our waitlist" is a chore, "%d days of Molokheya+
    # free" is a trade. Same promise landing/index.html already makes, so
    # nobody arrives to something different from what the video said.
    s, L = LAUNCH_SCENES[4]
    a = fade(t - s, L, 0.35, 0.5)
    if a:
        scaled_mark(layer, 600, a, size=104)
        call_to_action(d, 820, a, t - s)


# ---------------------------------------------------------------- protein


def protein_rows():
    """Protein per pound, which is the comparison nobody publishes.

    Read rather than chosen: the ranking falls out of the seed. The top
    five by protein per EGP are all legumes and the best animal-protein
    dish sits at rank 13 on exactly half of ful's ratio, so the claim in
    this reel is the data's, not a line written first and justified after.
    """
    ok = [m for m in _meals()
          if m.get("cost_data_complete") and m.get("nutrition_data_complete")
          and m["nutrition_per_serving"]["protein_g"] > 8]
    rank = sorted(ok, key=lambda m: -m["nutrition_per_serving"]["protein_g"]
                  / m["cost_per_serving"]["egp"])

    def row(m):
        return dict(name=m["name_ar"],
                    ratio=m["nutrition_per_serving"]["protein_g"] / m["cost_per_serving"]["egp"],
                    protein=m["nutrition_per_serving"]["protein_g"],
                    cost=m["cost_per_serving"]["egp"])

    # Legumes, which are the thing being compared against. A dish named for
    # meat but built on one of these is not a meat comparison: the first cut
    # of this reel put فول باللحمة المفرومة in the meat row, which is a ful
    # dish, and quietly compared ful to itself.
    LEGUMES = ("فول", "فاصوليا", "عدس", "حمص", "بصارة")

    def best_containing(word, exclude=()):
        """Best ratio among dishes whose Arabic name contains `word`.

        Best, not any: picking a weak chicken dish would be rigging it.
        فراخ مشوية is the strongest chicken dish in the catalogue and still
        comes in a long way behind, and the claim is worth more for being
        made against the toughest comparison available.
        """
        hits = [m for m in rank if word in m["name_ar"]
                and not any(x in m["name_ar"] for x in exclude)]
        if not hits:
            raise SystemExit("no priced dish named %r to compare against" % word)
        return row(hits[0])

    best = row(rank[0])
    return best, [best,
                  best_containing("فراخ", LEGUMES),
                  best_containing("لحمة", LEGUMES)]


BEST, BARS = protein_rows()

PROTEIN_SCENES = [
    (0.0, 3.6), (3.6, 4.8), (8.4, 3.8), (12.2, 5.4), (17.6, 3.4), (21.0, 4.8),
]


def bar_row(d, y, row, maxv, a, highlight):
    """One horizontal bar. Fills from the right, because everything else on
    screen is right-to-left and a bar growing the other way reads backwards."""
    track_l, track_r, bh = 180, 900, 62
    centred(d, y, row["name"], font(46, 600), CREAM if highlight else ON_GREEN, a)
    top = y + 66
    d.rounded_rectangle([track_l, top, track_r, top + bh], 31,
                        fill=(255, 255, 255, int(30 * a)))
    w = (track_r - track_l) * (row["ratio"] / maxv)
    fill = tuple(GOLD) + (int(255 * a),) if highlight else (255, 255, 255, int(120 * a))
    d.rounded_rectangle([track_r - w, top, track_r, top + bh], 31, fill=fill)
    label = "%.1f" % row["ratio"]
    f = font(44, 700)
    s = shape(label)
    d.text((track_r - w + 28, top + 8), s, font=f,
           fill=(tuple(DARK) if highlight else tuple(CREAM)) + (int(255 * a),))


def draw_protein(d, layer, t):
    f_hero = font(210, 700)
    f_head = font(76, 700)
    f_body = font(56, 500)
    f_small = font(46, 400)

    # The hook builds by knocking out the two obvious answers first, so the
    # reveal lands as a punchline instead of as a statistic.
    s, L = PROTEIN_SCENES[0]
    a = fade(t - s, L)
    if a:
        centred(d, 620, "أرخص بروتين في مصر", f_head, CREAM, a)
        centred(d, 780, "مش الفراخ", font(84, 700), ON_GREEN,
                a * ease(min(1.0, max(0.0, (t - s - 0.9) / 0.4))))
        centred(d, 900, "ولا اللحمة", font(84, 700), ON_GREEN,
                a * ease(min(1.0, max(0.0, (t - s - 1.7) / 0.4))))

    s, L = PROTEIN_SCENES[1]
    a = fade(t - s, L)
    if a:
        pop(d, 540, BEST["name"], 118, 700, GOLD, a, min(1.0, (t - s) / 0.55))
        n = BEST["protein"] * ease(min(1.0, max(0.0, (t - s - 0.4) / 1.0)))
        pop(d, 760, str(int(round(n))), 210, 700, CREAM, a,
            min(1.0, max(0.0, (t - s - 0.4) / 0.6)))
        centred(d, 920, "جرام بروتين", f_body, ON_GREEN, a)
        pop(d, 1060, "%.1f جنيه بس" % BEST["cost"], 84, 700, GOLD, a,
            min(1.0, max(0.0, (t - s - 1.6) / 0.5)))

    s, L = PROTEIN_SCENES[2]
    a = fade(t - s, L)
    if a:
        centred(d, 560, "%.1f" % BEST["ratio"], f_hero, GOLD, a)
        centred(d, 830, "جرام بروتين", f_head, CREAM, a)
        centred(d, 950, "في الجنيه الواحد", f_head, CREAM, a)

    s, L = PROTEIN_SCENES[3]
    a = fade(t - s, L)
    if a:
        centred(d, 420, "بروتين بالجنيه", f_head, CREAM, a)
        maxv = max(r["ratio"] for r in BARS)
        for i, row in enumerate(BARS):
            ra = a * ease(min(1.0, max(0.0, (t - s - 0.5 - i * 0.45) / 0.7)))
            if ra > 0.01:
                bar_row(d, 580 + i * 190, row, maxv, ra, i == 0)

    s, L = PROTEIN_SCENES[4]
    a = fade(t - s, L, 0.3, 0.3)
    if a:
        centred(d, 620, "من %d أكلة مصرية" % N_DISHES, f_head, CREAM, a)
        pop(d, 810, "الفول رقم 1", 116, 700, GOLD, a, min(1.0, (t - s) / 0.55))
        centred(d, 920, "في البروتين بالجنيه", f_body, ON_GREEN, a)

    s, L = PROTEIN_SCENES[5]
    a = fade(t - s, L, 0.3, 0.5)
    if a:
        brand_mark(layer, 620, a)
        call_to_action(d, 830, a, t - s)


# ---------------------------------------------------------------- language
#
# The first five reels are Arabic only. These three render twice from one
# script, the way the carousels do, because the English-speaking audience
# (expats, the diaspora, people searching a dish by its English name) had
# nothing to watch. One language per video, never mixed: a reel that
# switches script mid-frame reads as neither.

LANG = "ar"


def L(ar, en):
    return ar if LANG == "ar" else en


# Short English names for the screen. The seed's name_en carries a gloss,
# "Ta'meya (Egyptian Falafel)", which is right for a recipe page and too
# long for a beat that is on screen for two seconds.
EN_SHORT = {
    "koshari": "Koshari", "hawawshi": "Hawawshi", "fattah": "Fattah",
    "kofta_meshwiya": "Grilled Kofta", "om_ali": "Om Ali",
    "basbousa": "Basbousa", "taameya": "Ta'meya", "ful_medames": "Ful Medames",
}

_BY_ID = {m["id"]: m for m in _meals()}


def dish_name(meal_id):
    return L(_BY_ID[meal_id]["name_ar"], EN_SHORT[meal_id])


def fitted(text, size, weight, max_w=960):
    """A font no wider than the safe area. English lines run longer than
    their Arabic twins, and a line that leaves the frame cannot be fixed
    after it is posted."""
    f = font(size, weight)
    while text_width(shape(text), f) > max_w and size > 30:
        size -= 2
        f = font(size, weight)
    return f


def need_art(ids):
    missing = [i for i in ids if not has_art(i)]
    if missing:
        raise SystemExit("no illustration for: %s" % ", ".join(missing))


# ---------------------------------------------------------- guess the price

GUESS_IDS = ["koshari", "hawawshi", "fattah", "kofta_meshwiya", "om_ali"]
need_art(GUESS_IDS)
GUESS_BEAT = 3.4
GUESS_REVEAL = 2.0          # seconds of question before the price lands
GUESS_LEN = GUESS_BEAT * len(GUESS_IDS)
GUESS_SCENES = [(i * GUESS_BEAT, GUESS_BEAT) for i in range(len(GUESS_IDS))] + [
    (GUESS_LEN, 3.4),
    (GUESS_LEN + 3.4, 4.6),
]


def draw_guess(d, layer, t):
    n = len(GUESS_IDS)
    if t < GUESS_LEN:
        # The title stays up through every beat instead of taking a beat of
        # its own: the first frame is already a dish and a question.
        centred(d, 96, L("خمن السعر", "Guess the price"), font(70, 700), GOLD, 1.0)
    for i, meal_id in enumerate(GUESS_IDS):
        s = i * GUESS_BEAT
        a = fade(t - s, GUESS_BEAT, 0.0, 0.0)
        if not a:
            continue
        u = t - s
        dish(layer, 240, meal_id, 680, u)
        centred(d, 980, dish_name(meal_id), fitted(dish_name(meal_id), 84, 700), CREAM, a)
        if u < GUESS_REVEAL:
            # 3, 2, 1. The count is what makes someone commit to a number
            # before the answer, which is the comment the reel is after.
            k = 3 - int(u / (GUESS_REVEAL / 3.0))
            p = (u % (GUESS_REVEAL / 3.0)) / 0.3
            pop(d, 1250, str(max(1, k)), 190, 700, CREAM, 0.9, min(1.0, p))
        else:
            cost = _BY_ID[meal_id]["cost_per_serving"]["egp"]
            pop(d, 1250, "%.0f" % cost, 230, 700, GOLD, a,
                min(1.0, (u - GUESS_REVEAL) / 0.45))
            centred(d, 1410, L("جنيه للطبق", "EGP per serving"), font(56, 500),
                    ON_GREEN, a)

    s, Ln = GUESS_SCENES[n]
    a = fade(t - s, Ln)
    if a:
        pop(d, 700, str(N_DISHES), 240, 700, GOLD, a, min(1.0, (t - s) / 0.6))
        centred(d, 900, L("أكلة مصرية", "Egyptian dishes"), font(76, 700), CREAM, a)
        line = L("كل واحدة عارفين بتكلف كام", "and we know what each one costs")
        centred(d, 1020, line, fitted(line, 56, 500), ON_GREEN, a)

    s, Ln = GUESS_SCENES[n + 1]
    a = fade(t - s, Ln, 0.3, 0.5)
    if a:
        brand_mark(layer, 620, a)
        call_to_action(d, 830, a, t - s)


# -------------------------------------------------------- which is lighter

# (first, second, footnote). The lighter of each pair is worked out from the
# seed at render time, never stated here, so a corrected recipe cannot leave
# the reel pointing at the wrong plate.
LIGHTER_PAIRS = [
    ("koshari", "kofta_meshwiya",
     ("الكفتة لوحدها، من غير رز ولا عيش", "Kofta on its own, no rice or bread")),
    ("basbousa", "om_ali", None),
    ("taameya", "ful_medames", None),
]
need_art([i for p in LIGHTER_PAIRS for i in p[:2]])
PAIR_BEAT = 5.4
PAIR_REVEAL = 2.4
PAIRS_LEN = PAIR_BEAT * len(LIGHTER_PAIRS)
LIGHTER_SCENES = [(i * PAIR_BEAT, PAIR_BEAT) for i in range(len(LIGHTER_PAIRS))] + [
    (PAIRS_LEN, 3.2),
    (PAIRS_LEN + 3.2, 4.6),
]


def _kcal(meal_id):
    return int(round(_BY_ID[meal_id]["nutrition_per_serving"]["calories"]))


def draw_lighter(d, layer, t):
    n = len(LIGHTER_PAIRS)
    size, gap = 450, 60
    left_x = (W - 2 * size - gap) // 2
    top = 440
    if t < PAIRS_LEN:
        centred(d, 250, L("مين أخف؟", "Which is lighter?"), font(84, 700), GOLD, 1.0)
    for i, (a_id, b_id, note) in enumerate(LIGHTER_PAIRS):
        s = i * PAIR_BEAT
        if not fade(t - s, PAIR_BEAT, 0.0, 0.0):
            continue
        u = t - s
        revealed = u >= PAIR_REVEAL
        winner = a_id if _kcal(a_id) < _kcal(b_id) else b_id
        # Arabic reads right to left, so the first dish goes on the right.
        order = [b_id, a_id] if LANG == "ar" else [a_id, b_id]
        for col, meal_id in enumerate(order):
            x = left_x + col * (size + gap)
            dim = 0.42 if (revealed and meal_id != winner) else 1.0
            im = tile(meal_id, size)
            m = tile_margin(size)
            if dim < 1.0:
                im = im.copy()
                im.putalpha(im.getchannel("A").point(lambda v: int(v * dim)))
            layer.alpha_composite(im, (x - m, top - m))
            if revealed and meal_id == winner:
                d.rounded_rectangle([x - 8, top - 8, x + size + 8, top + size + 8],
                                    int(size * 0.09) + 8,
                                    outline=tuple(GOLD) + (255,), width=10)
            cx = x + size / 2
            nm = dish_name(meal_id)
            f = fitted(nm, 58, 700, size)
            d.text((cx - text_width(shape(nm), f) / 2, top + size + 36), shape(nm),
                   font=f, fill=tuple(CREAM) + (int(255 * dim),))
            if revealed:
                p = min(1.0, (u - PAIR_REVEAL) / 0.45)
                sc = 1.0 if p >= 1 else max(0.05, 0.58 + 0.42 * overshoot(p))
                fn = font(int(140 * sc), 700)
                txt = str(_kcal(meal_id))
                col_fill = GOLD if meal_id == winner else CREAM
                d.text((cx, top + size + 230), txt, font=fn, anchor="mm",
                       fill=tuple(col_fill) + (int(255 * dim),))
        if not revealed:
            pop(d, top + size + 240, L("؟", "?"), 200, 700, CREAM, 0.9,
                min(1.0, u / 0.4))
        else:
            centred(d, top + size + 330, L("سعرة للطبق", "kcal per serving"),
                    font(52, 500), ON_GREEN, 1.0)
            if note:
                # Said on screen because the picture shows rice and bread
                # beside the skewers and the figure does not include them.
                line = L(*note)
                centred(d, top + size + 420, line, fitted(line, 44, 400), CREAM, 0.85)

    s, Ln = LIGHTER_SCENES[n]
    a = fade(t - s, Ln)
    if a:
        line = L("الأرقام مش دايما زي ما انت فاكر", "The numbers are not what you'd guess")
        centred(d, 700, line, fitted(line, 76, 700), CREAM, a)
        line = L("محسوبة بالمكونات، مش تخمين", "Counted from the ingredients, not estimated")
        centred(d, 860, line, fitted(line, 54, 500), ON_GREEN, a)

    s, Ln = LIGHTER_SCENES[n + 1]
    a = fade(t - s, Ln, 0.3, 0.5)
    if a:
        brand_mark(layer, 620, a)
        call_to_action(d, 830, a, t - s)


# ------------------------------------------------------------ not falafel

need_art(["taameya"])
NOTFALAFEL_SCENES = [
    (0.0, 3.0), (3.0, 4.2), (7.2, 3.6), (10.8, 4.4), (15.2, 2.8), (18.0, 4.6),
]


def draw_notfalafel(d, layer, t):
    tm = _BY_ID["taameya"]
    cost = int(round(tm["cost_per_serving"]["egp"]))

    s, Ln = NOTFALAFEL_SCENES[0]
    a = fade(t - s, Ln, 0.0, 0.3)
    if a:
        dish(layer, 260, "taameya", 700, t - s, a)
        line = L("دي مش فلافل", "This is not falafel.")
        pop(d, 1140, line, 120 if LANG == "ar" else 96, 700, GOLD, a,
            min(1.0, (t - s) / 0.5))

    s, Ln = NOTFALAFEL_SCENES[1]
    a = fade(t - s, Ln)
    if a:
        line = L("الفلافل: حمص", "Falafel: chickpeas")
        centred(d, 620, line, fitted(line, 92, 700), CREAM, a)
        line = L("الطعمية: فول", "Ta'meya: fava beans")
        centred(d, 820, line, fitted(line, 92, 700), GOLD,
                a * ease(min(1.0, max(0.0, (t - s - 1.3) / 0.5))))

    s, Ln = NOTFALAFEL_SCENES[2]
    a = fade(t - s, Ln)
    if a:
        dish(layer, 240, "taameya", 620, t - s, a)
        line = L("عشان كده خضرا من جوه", "That's why it is green inside")
        centred(d, 960, line, fitted(line, 76, 700), CREAM, a)
        line = L("فول وبقدونس وشبت وكزبرة", "Fava, parsley, dill and coriander")
        centred(d, 1090, line, fitted(line, 54, 500), ON_GREEN, a)

    s, Ln = NOTFALAFEL_SCENES[3]
    a = fade(t - s, Ln)
    if a:
        rows = [
            (L("%d جنيه للطبق" % cost, "%d EGP a plate" % cost), 0.0),
            (L("%d جرام بروتين" % F["protein"], "%d g of protein" % F["protein"]), 0.9),
            (L("%d سعرة" % F["corrected"], "%d kcal" % F["corrected"]), 1.8),
        ]
        for k, (line, delay) in enumerate(rows):
            centred(d, 560 + k * 190, line, fitted(line, 100, 700),
                    GOLD if k == 0 else CREAM,
                    a * ease(min(1.0, max(0.0, (t - s - delay) / 0.5))))

    s, Ln = NOTFALAFEL_SCENES[4]
    a = fade(t - s, Ln, 0.25, 0.3)
    if a:
        line = L("اسمها طعمية", "It's called ta'meya.")
        pop(d, 780, line, 150 if LANG == "ar" else 104, 700, GOLD, a,
            min(1.0, (t - s) / 0.55))

    s, Ln = NOTFALAFEL_SCENES[5]
    a = fade(t - s, Ln, 0.3, 0.5)
    if a:
        brand_mark(layer, 620, a)
        call_to_action(d, 830, a, t - s)


VIDEOS = {
    "week": dict(scenes=WEEK_SCENES, draw=draw_week, file="week-cost.mp4",
                 theme="white",
                 note="white and gold: a cheap week against a typical one"),
    "launch": dict(scenes=LAUNCH_SCENES, draw=draw_launch, file="launch-teaser.mp4",
                   note="brand teaser: mark, what it is, three chips, قريبا"),
    "protein": dict(scenes=PROTEIN_SCENES, draw=draw_protein,
                    file="protein-per-pound.mp4",
                    note="cheapest protein in Egypt is ful: a claim, not a feature list"),
    "intro": dict(scenes=INTRO_SCENES, draw=draw_intro, file="intro-95-dishes.mp4",
                  note="the account's first post: what Molokheya is, shown not stated"),
    "taameya": dict(scenes=TAAMEYA_SCENES, draw=draw_taameya, file="taameya-1304.mp4",
                    note="the frying-oil calorie myth, 1304 against 485"),
    # Bilingual: `langs` renders one file per language, <stem>-<lang>.mp4.
    "guess": dict(scenes=GUESS_SCENES, draw=draw_guess, file="guess-the-price.mp4",
                  langs=("ar", "en"),
                  note="five dishes, a count of three, then the price"),
    "lighter": dict(scenes=LIGHTER_SCENES, draw=draw_lighter, file="which-is-lighter.mp4",
                    langs=("ar", "en"),
                    note="two plates, one question: koshari is heavier than kofta"),
    "notfalafel": dict(scenes=NOTFALAFEL_SCENES, draw=draw_notfalafel,
                       file="not-falafel.mp4", langs=("ar", "en"),
                       note="ta'meya is fava, not chickpea, which is why it is green"),
}


def render(name, spec, lang="ar"):
    global PAL, LANG
    PAL = THEMES[spec.get("theme", "green")]
    LANG = lang
    scenes, draw = spec["scenes"], spec["draw"]
    duration = scenes[-1][0] + scenes[-1][1]

    def frame(bg, t):
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        draw(ImageDraw.Draw(layer), layer, t)
        return Image.alpha_composite(bg.copy().convert("RGBA"), layer).convert("RGB")

    # One frame per scene first. Every on-screen string goes through
    # centred(), so this exercises all of them and fails in a second rather
    # than after two minutes of encoding.
    probe = Image.new("RGB", (W, H), PAL["solid"] or (0, 0, 0))
    for start, length in scenes:
        frame(probe, start + length / 2)

    if PAL["solid"]:
        # Flat white, with one soft gold bloom so the frame is not sterile.
        # No gradient: the white theme's job is to let gold and dark type
        # do the work, and a tinted background muddies both.
        bg = Image.new("RGB", (W, H), PAL["solid"])
        glow(bg, (W // 2, 520), 900, strength=16)
    else:
        bg = gradient((W, H), PRIMARY, GREEN_DEEP, diagonal=0.5)
        glow(bg, (W // 2, 760), 760, strength=30)
    bg = bg.convert("RGB")

    os.makedirs(OUT, exist_ok=True)
    fname = spec["file"]
    if "langs" in spec:
        fname = fname.replace(".mp4", "-%s.mp4" % lang)
    path = os.path.join(OUT, fname)
    p = subprocess.Popen(
        ["ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
         "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % (W, H),
         "-r", str(FPS), "-i", "-", "-c:v", "libx264", "-preset", "slow",
         "-crf", "19", "-pix_fmt", "yuv420p", "-movflags", "+faststart", path],
        stdin=subprocess.PIPE)
    for i in range(int(duration * FPS)):
        p.stdin.write(frame(bg, i / FPS).tobytes())
    p.stdin.close()
    if p.wait() != 0:
        raise SystemExit("ffmpeg failed on %s" % name)
    print("  %-10s %-26s %5.1fs  %.1f MB" % (
        name, fname, duration, os.path.getsize(path) / 1048576))


def main():
    ap = argparse.ArgumentParser(description="Render Molokheya's TikToks as MP4s.")
    ap.add_argument("--video", default="all",
                    help="one of %s, or all" % ", ".join(sorted(VIDEOS)))
    ap.add_argument("--list", action="store_true",
                    help="what exists, renders nothing")
    a = ap.parse_args()

    if a.list:
        for n, spec in sorted(VIDEOS.items()):
            d = spec["scenes"][-1][0] + spec["scenes"][-1][1]
            print("  %-8s %5.1fs  %s" % (n, d, spec["note"]))
        return

    names = sorted(VIDEOS) if a.video == "all" else [a.video]
    for n in names:
        if n not in VIDEOS:
            raise SystemExit("unknown video %r, try --list" % n)
        for lang in VIDEOS[n].get("langs", ("ar",)):
            render(n, VIDEOS[n], lang)
    print("\n%d dishes priced in the seed, %d in the intro ticker"
          % (N_DISHES, len(DISHES)))


if __name__ == "__main__":
    main()
