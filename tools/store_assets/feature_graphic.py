#!/usr/bin/env python3
"""Generate the Google Play feature graphic: 1024 x 500, PNG.

    python tools/store_assets/feature_graphic.py

Writes to out/ beside this script, which is gitignored: regenerate rather
than version it, the same way tools/ios_screenshots does.

Play crops this image on some surfaces and overlays its own UI on others, so
everything that carries meaning sits well inside the edges. It deliberately
does not repeat the app name in large type across the middle, because Play
already prints the name beneath it and two of them read as a mistake.

Typeface and palette come from the app itself rather than being restated
here: brand.py reads the four bundled IBM Plex Sans Arabic weights out of
app/assets/fonts. There is no 800 weight, so 700 is as heavy as this gets.
"""

import os
import sys

from PIL import Image, ImageDraw

SOCIAL = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__)))), "social")
sys.path.insert(0, SOCIAL)

from brand import CREAM, GOLD, font, glow, gradient, rounded_icon, shape  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
ICON = os.path.join(ROOT, "landing", "assets", "icon.png")
OUT = os.path.join(HERE, "out")

W, H = 1024, 500
MARGIN = 72


def build():
    img = gradient((W, H), diagonal=0.5)
    glow(img, (W - 150, 90), 430, strength=46)

    size = 168
    icon = rounded_icon(ICON, size)
    ix, iy = MARGIN, (H - size) // 2
    img.paste(icon, (ix, iy), icon)

    d = ImageDraw.Draw(img)
    x = ix + size + 54

    d.text((x, 168), shape("Molokheya"), font=font(66, 700), fill=CREAM)
    d.text((x, 248), shape("ملوخية"),
           font=font(34, 600), fill=GOLD)
    d.text((x, 300), shape("Real Egyptian meal planning"),
           font=font(30, 600), fill=(224, 236, 225))

    # The claim that actually separates it, kept to one line.
    d.text((x, 344), shape("Weekly plans, shopping lists, and what each meal costs"),
           font=font(23, 400), fill=(178, 208, 186))

    d.rectangle([0, H - 7, W, H], fill=GOLD)
    return img


def main():
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, "play-feature-graphic.png")
    img = build()
    assert img.size == (1024, 500), img.size
    img.save(path, "PNG", optimize=True)
    print("%s  %dx%d  %.0f KB" % (path, img.width, img.height,
                                  os.path.getsize(path) / 1024))


if __name__ == "__main__":
    main()
