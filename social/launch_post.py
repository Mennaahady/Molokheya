#!/usr/bin/env python3
"""The launch post: Molokheya is live on Google Play.

    python social/launch_post.py

Writes to social/out/launch/ (gitignored, rebuilt on demand):

    launch-feed-ar.png        1080 x 1350, Facebook and Instagram feed, Arabic
    launch-feed-en.png        1080 x 1350, the same in English
    launch-linkedin-en.png    1200 x 627, LinkedIn

Rules followed here, from the molokheya-growth skill:

* The green theme, because a launch is the one moment it is meant for.
* No URL on any card. "Link in bio" is the platform convention and goes stale
  never; the Play link lives in the caption, where it can be edited.
* "Free to start", never "free". No em dashes. No harakat on drawn Arabic.
* Android only: the iPhone line says "soon", because it is in review.
* Only the approved cel-shaded dish art, and only dishes that have their own
  picture, so no picture ever stands in for another dish.
* The mark is the app's own badge: the circle, a dark ring, a hard shadow, with
  the same proportions as MolokheyaLogo in the app.
"""
import os
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import dish_art  # noqa: E402
from brand import (CREAM, DARK, GOLD, ON_GREEN, PRIMARY, chip, font, glow,  # noqa: E402
                   gradient, shape, text_width, draw_text, draw_block, wrap)
from promo_mark import circle_icon  # noqa: E402

ROOT = os.path.dirname(HERE)
ICON = os.path.join(ROOT, "landing", "assets", "icon.png")
OUT = os.path.join(HERE, "out", "launch")

DISHES = ["koshari", "molokhia_chicken", "kofta_meshwiya"]

COPY = {
    "en": {
        "pill": [("Now on ", False), ("Google Play", True)],
        "headline": "Your week of Egyptian food, sorted.",
        "sub": "Real recipes, a shopping list that writes itself, and the cost of every plate.",
        "chips": ["Free to start", "iPhone soon"],
        "foot": "Link in bio",
    },
    "ar": {
        "pill": [("متاح الآن على", False), ("Google Play", True)],
        "headline": "أكل أسبوعك كله متخطط.",
        "sub": "وصفات مصرية حقيقية، وقائمة تسوق بتتكتب لوحدها، وتكلفة كل وجبة قدامك.",
        "chips": ["ابدأ مجانا", "آيفون قريب"],
        "foot": "اللينك في البايو",
    },
}


def fit_font(text, max_width, max_lines, start=96, floor=56, weight=700):
    """Largest size at which the text wraps to at most max_lines."""
    for size in range(start, floor - 1, -2):
        f = font(size, weight)
        if len(wrap(text, f, max_width)) <= max_lines:
            return f
    return font(floor, weight)


def badge(img, center, size):
    """The app's shop-front badge: circle, dark ring, hard gold shadow."""
    ring = max(4, round(size * 0.054))
    lift = round(size * 0.071)
    cx, cy = center
    left, top = cx - size // 2, cy - size // 2
    scale = 4
    layer = Image.new("RGBA", (size * scale + lift * scale, size * scale + lift * scale), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    ld.ellipse([lift * scale, lift * scale, (size + lift) * scale, (size + lift) * scale], fill=GOLD + (255,))
    ld.ellipse([0, 0, size * scale, size * scale], fill=DARK + (255,))
    layer = layer.resize((size + lift, size + lift), Image.LANCZOS)
    img.paste(layer, (left, top), layer)
    inner = circle_icon(ICON, size - 2 * ring)
    img.paste(inner, (left + ring, top + ring), inner)


def pill(img, d, center_x, y, parts, rtl, size=34):
    """Gold pill. The Latin 'Google Play' is drawn on its own so it never gets
    reordered inside an Arabic line."""
    f = font(size, 700)
    gap = 12
    widths = [text_width(t, f) for t, _ in parts]
    total = sum(widths) + gap * (len(parts) - 1)
    pad_x, pad_y = 34, 16
    th = f.getbbox("Ag")[3]
    w, h = total + pad_x * 2, th + pad_y * 2
    left = center_x - w / 2
    d.rounded_rectangle([left, y, left + w, y + h], h // 2, fill=GOLD)
    # Visual left-to-right order: in Arabic the Latin name sits left of the words.
    ordered = list(reversed(list(zip(parts, widths)))) if rtl else list(zip(parts, widths))
    x = left + pad_x
    for (text, _latin), tw in ordered:
        d.text((x, y + h / 2), shape(text), font=f, fill=DARK, anchor="lm")
        x += tw + gap
    return h


def tiles(img, y, size, gap, canvas_w):
    row = len(DISHES) * size + (len(DISHES) - 1) * gap
    x = (canvas_w - row) // 2
    for meal in DISHES:
        t = dish_art.tile(meal, size)
        m = dish_art.tile_margin(size)
        img.paste(t, (x - m, y - m), t)
        x += size + gap


def feed(lang):
    c = COPY[lang]
    rtl = lang == "ar"
    w, h = 1080, 1350
    img = gradient((w, h), diagonal=0.45)
    glow(img, (w - 140, 160), 520, GOLD, 40)
    d = ImageDraw.Draw(img)

    pill(img, d, w / 2, 92, c["pill"], rtl)
    badge(img, (w // 2 - 10, 340), 250)

    hf = fit_font(c["headline"], 940, 2, start=92)
    lh = int(hf.size * 1.2)
    y = draw_block(d, w / 2, 520, c["headline"], hf, CREAM, 940, lh, align="center", rtl=rtl)
    draw_block(d, w / 2, y + 12, c["sub"], font(36, 400), ON_GREEN, 820, 52, align="center", rtl=rtl)

    tiles(img, 935, 250, 40, w)

    cf = font(32, 600)
    widths = [text_width(t, cf) + 52 for t in c["chips"]]
    total = sum(widths) + 24 * (len(widths) - 1)
    x = (w - total) / 2
    for label, cw in zip(c["chips"], widths):
        chip(d, x, 1226, label, cf, CREAM, PRIMARY, pad_x=26, pad_y=12, outline=CREAM)
        x += cw + 24
    draw_text(d, (w / 2, 1296), c["foot"], font(28, 500), ON_GREEN, align="center", rtl=rtl)
    return img.convert("RGB")


def linkedin():
    w, h = 1200, 627
    img = gradient((w, h), diagonal=0.5)
    glow(img, (w - 120, 100), 420, GOLD, 38)
    d = ImageDraw.Draw(img)
    x = 72

    pf = font(28, 700)
    tw = text_width("Now on Google Play", pf)
    d.rounded_rectangle([x, 70, x + tw + 56, 70 + 58], 29, fill=GOLD)
    d.text((x + 28, 99), "Now on Google Play", font=pf, fill=DARK, anchor="lm")

    hf = fit_font("Molokheya is live.", 620, 1, start=88)
    draw_block(d, x, 160, "Molokheya is live.", hf, CREAM, 620, 100)
    draw_block(d, x, 290, "Egyptian meal planning with the cost of every plate, in Arabic and English. Built in Egypt.",
               font(32, 400), ON_GREEN, 560, 46)

    cf = font(26, 600)
    cx = x
    for label in ("Free to start", "iPhone soon"):
        cw = text_width(label, cf) + 52
        chip(d, cx, 500, label, cf, CREAM, PRIMARY, pad_x=26, pad_y=10, outline=CREAM)
        cx += cw + 20

    badge(img, (940, 150), 190)
    size, gap = 200, 28
    for i, meal in enumerate(DISHES[:2]):
        t = dish_art.tile(meal, size)
        m = dish_art.tile_margin(size)
        px = 720 + i * (size + gap)
        img.paste(t, (px - m, 310 - m), t)
    return img.convert("RGB")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, build in (("launch-feed-ar", lambda: feed("ar")),
                        ("launch-feed-en", lambda: feed("en")),
                        ("launch-linkedin-en", linkedin)):
        path = os.path.join(OUT, name + ".png")
        build().save(path, optimize=True)
        print(path)
