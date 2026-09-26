#!/usr/bin/env python3
"""Branded dish cards for the app's empty visual slots.

    python social/dish_cards.py --sample
    python social/dish_cards.py --all

Writes 1080x720 PNGs to social/out/dishes/, which is gitignored.

**This is not generated dish art.** Three runs at that were built and
abandoned here, and the objection is to the whole category. There is no
depiction of food in these: they are the dish's own name, category, cost
and macros set in the brand's typography, which is the same thing the feed
cards do and the same thing Menna approved on 2026-09-20.

White and gold, imported from promo_layouts rather than restated. Gold
never carries text: it is the cost pill and the category rule, with
near-black type on top.

Every figure is read from the seed at render time, from HEAD rather than
the working tree, so a card cannot claim a price the shipped app does not.
"""

import argparse
import json
import os
import subprocess
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from brand import DARK, GOLD, GREEN_TEXT, PRIMARY, font, shape, text_width  # noqa: E402
from promo_layouts import THEMES  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
OUT = os.path.join(HERE, "out", "dishes")
PAL = THEMES["white"]

W, H = 1080, 720
PAD = 72


def seed(name):
    try:
        out = subprocess.run(["git", "show", "HEAD:seed/seed_data/%s" % name],
                             cwd=ROOT, capture_output=True, check=True)
        return json.loads(out.stdout.decode("utf-8"))
    except (subprocess.CalledProcessError, FileNotFoundError):
        print("  ! git unavailable, reading the working tree")
        return json.load(open(os.path.join(ROOT, "seed/seed_data", name), encoding="utf-8"))


def meals():
    m = seed("meals.json")
    return m if isinstance(m, list) else m.get("meals", m)


def card(meal):
    img = Image.new("RGB", (W, H), PAL["solid"])
    d = ImageDraw.Draw(img)

    # The stripe down the leading edge mirrors the one meal_card.dart
    # already draws, and it is the brand green for every category. A
    # five tone category ramp was built and dropped for reading as five
    # different greens on a phone; the first cut of these cards pulled it
    # back out of brand.py and put it on all 95.
    d.rectangle([0, 0, 14, H], fill=PRIMARY)

    # Arabic name is the headline: this is an Egyptian app and the dish is
    # what someone is looking for.
    name_ar = shape(meal["name_ar"])
    f_ar = font(88, 700)
    if text_width(name_ar, f_ar) > W - PAD * 2 - 40:
        f_ar = font(68, 700)
    d.text((W - PAD, PAD + 10), name_ar, font=f_ar, fill=PAL["head"], anchor="ra")

    f_en = font(44, 500)
    d.text((W - PAD, PAD + 132), meal["name_en"], font=f_en, fill=PAL["body"], anchor="ra")

    d.rectangle([PAD, 250, W - PAD, 252], fill=PAL["hair"])

    # Macros, read not invented.
    n = meal["nutrition_per_serving"]
    stats = [("%d" % round(n["calories"]), "سعرة"),
             ("%d جم" % round(n["protein_g"]), "بروتين"),
             ("%d دقيقة" % (meal.get("prep_time_min", 0) + meal.get("cook_time_min", 0)), "الوقت")]
    x = W - PAD
    for value, label in stats:
        v = shape(value)
        fv = font(54, 700)
        d.text((x, 300), v, font=fv, fill=PAL["head"], anchor="ra")
        d.text((x, 372), shape(label), font=font(34, 400), fill=PAL["body"], anchor="ra")
        x -= max(text_width(v, fv), text_width(shape(label), font(34, 400))) + 72

    # The cost pill. Gold as area with dark type on it, never gold type.
    cost = meal.get("cost_per_serving", {}).get("egp")
    if cost is not None:
        label = shape("%d جنيه للطبق" % round(cost))
        f = font(52, 700)
        tw, th = text_width(label, f), f.getbbox("Ag")[3]
        bw, bh = tw + 64, th + 40
        bx, by = W - PAD - bw, H - PAD - bh
        d.rounded_rectangle([bx, by, bx + bw, by + bh], 16, fill=PAL["panel"])
        d.text((bx + bw / 2, by + bh / 2), label, font=f, fill=PAL["on_panel"], anchor="mm")

    return img


def main():
    ap = argparse.ArgumentParser(description="Branded dish cards from the seed.")
    ap.add_argument("--sample", action="store_true", help="three dishes, for judging the look")
    ap.add_argument("--all", action="store_true", help="every priced dish")
    a = ap.parse_args()

    ms = meals()
    if a.all:
        picked = [m for m in ms if m.get("cost_data_complete") and m.get("nutrition_data_complete")]
    else:
        by_id = {m["id"]: m for m in ms}
        picked = [by_id[i] for i in ("koshari", "molokhia_bil_zeit", "taameya") if i in by_id]

    os.makedirs(OUT, exist_ok=True)
    for m in picked:
        card(m).save(os.path.join(OUT, "%s.png" % m["id"]), "PNG", optimize=True)
    total = sum(os.path.getsize(os.path.join(OUT, "%s.png" % m["id"])) for m in picked)
    print("%d cards -> %s" % (len(picked), OUT))
    print("%.0f KB total, %.0f KB average" % (total / 1024, total / 1024 / max(1, len(picked))))


if __name__ == "__main__":
    main()
