#!/usr/bin/env python3
"""Generate the Google Play app icon (512 x 512, opaque PNG) as the shadowed badge.

    python tools/store_assets/play_icon.py

The badge is the same one the app shows on its splash and sign-in screens and
the landing page uses: the app mark clipped to a circle, a dark ring, and a
hard, unblurred shadow down and to the right. Proportions are copied from
app/lib/widgets/molokheya_logo.dart (ring 5.4% of the size, shadow 7.1%), so
the store icon and the in-app logo stay one design. Writes to out/ beside this
script, which is gitignored.

Play applies its own rounded mask, so the file is a full-bleed square with no
transparency, on the app's cream background.
"""
import os

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SOURCE = os.path.join(ROOT, "app", "assets", "icon", "icon.png")
OUT = os.path.join(HERE, "out")

CANVAS = 512
BADGE = 336          # diameter of the badge, ring included
RING = BADGE * 0.054
LIFT = BADGE * 0.071
INK = (0x12, 0x20, 0x16)      # AppTheme.darkColor
BACKGROUND = (0xFB, 0xF6, 0xEF)  # the app's warm background
SCALE = 4            # draw big, shrink once, for clean edges


def build(canvas_px: int = CANVAS) -> Image.Image:
    """The badge icon at any square size; every proportion scales with the canvas."""
    k = canvas_px / CANVAS
    s = SCALE
    size = canvas_px * s
    canvas = Image.new("RGB", (size, size), BACKGROUND)
    draw = ImageDraw.Draw(canvas)

    badge, ring, lift = BADGE * k * s, RING * k * s, LIFT * k * s
    # Centre the badge and its shadow together as one shape.
    left = (size - (badge + lift)) / 2
    top = left

    # Hard shadow, then the ring disc on top of it.
    draw.ellipse([left + lift, top + lift, left + lift + badge, top + lift + badge], fill=INK)
    draw.ellipse([left, top, left + badge, top + badge], fill=INK)

    inner = badge - 2 * ring
    mark = Image.open(SOURCE).convert("RGB").resize((round(inner), round(inner)), Image.LANCZOS)
    mask = Image.new("L", mark.size, 0)
    ImageDraw.Draw(mask).ellipse([0, 0, mark.width - 1, mark.height - 1], fill=255)
    canvas.paste(mark, (round(left + ring), round(top + ring)), mask)

    return canvas.resize((canvas_px, canvas_px), Image.LANCZOS)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, "play-icon-512.png")
    build().save(path, optimize=True)
    print(path, os.path.getsize(path), "bytes")
    # The iPhone icon: the same badge at 1024, opaque and square (iOS rounds the corners itself).
    ios = os.path.join(OUT, "ios-icon-1024.png")
    build(1024).save(ios, optimize=True)
    print(ios, os.path.getsize(ios), "bytes")
