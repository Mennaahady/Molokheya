#!/usr/bin/env python3
"""Render the ta'meya TikTok as a real MP4.

    python social/render_video.py

Writes social/out/video/taameya-1304.mp4, 1080x1920, silent.

**There is no food in it, and that is the point.** This project has killed
generated dish imagery three times and the objection is to the whole
category, so nothing here depicts food. It is typography and arithmetic on
the brand gradient, which is the same thing the cards already do. The
footage this cannot make is the footage Menna films herself.

Silent on purpose: TikTok's own audio library is added in the app, and a
track chosen there is worth more to the algorithm than anything baked in.

Every figure is read out of seed_data at render time rather than typed in,
so the video cannot disagree with the app. See the script in
TIKTOK_SCRIPTS.md for the reasoning behind the beats.
"""

import json
import os
import subprocess
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from brand import (CREAM, GOLD, GREEN_DEEP, ON_GREEN, PRIMARY, font, glow,  # noqa: E402
                   gradient, logo_lockup, shape, text_width)

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
ICON = os.path.join(ROOT, "landing", "assets", "icon.png")
OUT = os.path.join(HERE, "out", "video")

W, H = 1080, 1920
FPS = 30
KCAL100_OIL = 884


def figures():
    """Read the real numbers. Never hard-code what the seed already knows."""
    meals = json.load(open(os.path.join(ROOT, "seed/seed_data/meals.json"), encoding="utf-8"))
    meals = meals if isinstance(meals, list) else meals.get("meals", meals)
    ings = {i["id"]: i for i in json.load(
        open(os.path.join(ROOT, "seed/seed_data/ingredients.json"), encoding="utf-8"))}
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
# under it. `مجانًا` rendered as something reading `مجائا`, a different
# word, on the first cut of this video. social/README.md warns about it for
# the cards and this is the same engine, so the same rule applies.
#
# Captions are exempt and keep theirs: those are set by the platform's own
# text engine, not by Pillow.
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
    """Alpha for a beat that runs `hold` seconds, in and out."""
    if t < 0 or t > hold:
        return 0.0
    if t < up:
        return ease(t / up)
    if t > hold - down:
        return ease((hold - t) / down)
    return 1.0


def centred(d, y, text, f, fill, alpha=1.0):
    if alpha <= 0.01:
        return
    assert_no_harakat([text])
    s = shape(text)
    x = (W - text_width(s, f)) // 2
    col = tuple(fill) + (int(255 * alpha),)
    d.text((x, y), s, font=f, fill=col)


def number(d, y, value, f, fill, alpha=1.0):
    centred(d, y, str(int(round(value))), f, fill, alpha)


SCENES = [
    # (start, length)
    (0.0, 3.0),    # 0 hook, 1304 counts up
    (3.0, 1.8),    # 1 "but that's wrong"
    (4.8, 4.0),    # 2 the oil: 436 g
    (8.8, 4.2),    # 3 the food takes 15%
    (13.0, 3.2),   # 4 what stays behind
    (16.2, 4.8),   # 5 the real number, 1304 -> 485
    (21.0, 3.6),   # 6 stats and the call to action
]
DURATION = SCENES[-1][0] + SCENES[-1][1]


def frame(bg, t):
    img = bg.copy()
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)

    f_hero = font(250, 700)
    f_big = font(150, 700)
    f_head = font(78, 700)
    f_body = font(56, 500)
    f_small = font(46, 400)

    s, L = SCENES[0]
    a = fade(t - s, L)
    if a:
        centred(d, 430, "لو حسبت زيت القلي كله", f_head, CREAM, a)
        grow = ease(min(1.0, (t - s) / 1.6))
        number(d, 700, F["naive"] * grow, f_hero, GOLD, a)
        centred(d, 1010, "سعرة للطبق", f_body, ON_GREEN, a)

    s, L = SCENES[1]
    a = fade(t - s, L, 0.25, 0.25)
    if a:
        centred(d, 830, "بس ده غلط", font(120, 700), GOLD, a)

    s, L = SCENES[2]
    a = fade(t - s, L)
    if a:
        centred(d, 520, "%d كوب زيت في الحلة" % F["cups"], f_head, CREAM, a)
        grow = ease(min(1.0, (t - s) / 1.2))
        number(d, 740, F["total_g"] * grow, f_big, GOLD, a)
        centred(d, 940, "جرام", f_body, ON_GREEN, a)

    s, L = SCENES[3]
    a = fade(t - s, L)
    if a:
        centred(d, 470, "الأكل بياخد %d%% بس" % F["pct"], f_head, CREAM, a)
        # A bar that drains to the absorbed fraction.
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

    s, L = SCENES[4]
    a = fade(t - s, L, 0.3, 0.3)
    if a:
        number(d, 640, F["left_g"], f_big, CREAM, a)
        centred(d, 840, "جرام بيفضلوا في الحلة", f_head, GOLD, a)

    s, L = SCENES[5]
    a = fade(t - s, L)
    if a:
        centred(d, 430, "الطعمية الحقيقي", f_head, CREAM, a)
        p = ease(min(1.0, max(0.0, (t - s - 0.5) / 1.8)))
        val = F["naive"] + (F["corrected"] - F["naive"]) * p
        number(d, 680, val, f_hero, GOLD, a)
        centred(d, 990, "سعرة للطبق", f_body, ON_GREEN, a)

    s, L = SCENES[6]
    a = fade(t - s, L, 0.3, 0.5)
    if a:
        centred(d, 560, "%d جرام بروتين" % F["protein"], f_head, CREAM, a)
        centred(d, 690, "%d جرام ألياف" % F["fiber"], f_head, CREAM, a)
        if a > 0.5:
            # logo_lockup lays out from its own start edge and does not
            # centre, so draw it on a strip, measure what it actually drew,
            # and centre that. Guessing an x put the mark hard against the
            # left while every other line was centred.
            mark = Image.new("RGBA", (W, 200), (0, 0, 0, 0))
            logo_lockup(mark, ImageDraw.Draw(mark), 0, 20, size=86,
                        on_dark=True, rtl=False, icon_path=ICON)
            box = mark.getbbox()
            if box:
                mark = mark.crop(box)
                faded = Image.blend(Image.new("RGBA", mark.size, (0, 0, 0, 0)), mark, a)
                layer.alpha_composite(faded, ((W - mark.width) // 2, 880))
        centred(d, 1090, "خطة أكل أسبوعية بالتكلفة", f_body, ON_GREEN, a)
        centred(d, 1190, "ابدأ مجانا، اللينك في البايو", f_small, ON_GREEN, a * 0.92)

    img = Image.alpha_composite(img.convert("RGBA"), layer)
    return img.convert("RGB")


def main():
    # Draw one frame per scene first. Every on-screen string passes through
    # centred(), so this exercises all of them and fails in a second rather
    # than after two minutes of encoding.
    probe = Image.new("RGB", (W, H), (0, 0, 0))
    for start, length in SCENES:
        frame(probe, start + length / 2)

    os.makedirs(OUT, exist_ok=True)
    bg = gradient((W, H), PRIMARY, GREEN_DEEP, diagonal=0.5)
    glow(bg, (W // 2, 760), 760, strength=30)
    bg = bg.convert("RGB")

    total = int(DURATION * FPS)
    path = os.path.join(OUT, "taameya-1304.mp4")
    cmd = ["ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
           "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % (W, H),
           "-r", str(FPS), "-i", "-",
           "-c:v", "libx264", "-preset", "slow", "-crf", "19",
           "-pix_fmt", "yuv420p", "-movflags", "+faststart", path]
    p = subprocess.Popen(cmd, stdin=subprocess.PIPE)
    for i in range(total):
        p.stdin.write(frame(bg, i / FPS).tobytes())
        if i % 60 == 0:
            print("  %d/%d" % (i, total), flush=True)
    p.stdin.close()
    if p.wait() != 0:
        raise SystemExit("ffmpeg failed")
    print("\n%s  %.1fs  %.1f MB" % (path, DURATION, os.path.getsize(path) / 1048576))
    print("figures used:", F)


if __name__ == "__main__":
    main()
