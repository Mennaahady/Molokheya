#!/usr/bin/env python3
"""Resize the anime dish art for the landing page.

    python tools/landing_page/build_images.py

social/art/anime holds 1440 px originals (about 450 KB each). The page needs a
720 px version for stickers and tiles and a 360 px version for board rows, so
it ships those instead: landing/assets/anime/<id>.jpg and <id>-360.jpg.
"""

import os

from PIL import Image, ImageOps

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SRC = os.path.join(ROOT, "social", "art", "anime")
DST = os.path.join(ROOT, "landing", "assets", "anime")


def resize_all(src_dir, dst_dir, widths=(720, 360)):
    """Write <id>.jpg at widths[0] and <id>-<w>.jpg at each other width."""
    os.makedirs(dst_dir, exist_ok=True)
    written = []
    for name in sorted(os.listdir(src_dir)):
        stem, ext = os.path.splitext(name)
        if ext.lower() != ".jpg":
            continue
        with Image.open(os.path.join(src_dir, name)) as im:
            im = im.convert("RGB")
            for i, w in enumerate(widths):
                out = os.path.join(dst_dir, "%s.jpg" % stem if i == 0 else "%s-%d.jpg" % (stem, w))
                ImageOps.fit(im, (w, w), Image.LANCZOS).save(
                    out, "JPEG", quality=82, optimize=True, progressive=True)
                written.append(out)
    return written


ICON = os.path.join(ROOT, "landing", "assets", "icon.png")
LOGO = os.path.join(ROOT, "landing", "assets", "logo-160.png")


def make_logo(src=ICON, dst=LOGO, size=160):
    """The app's own icon, small enough for the nav and the footer (the full icon is 220 KB)."""
    with Image.open(src) as im:
        im.convert("RGBA").resize((size, size), Image.LANCZOS).save(dst, "PNG", optimize=True)
    return dst


def main():
    make_logo()
    written = resize_all(SRC, DST)
    print("%d images -> %s" % (len(written), os.path.relpath(DST, ROOT)))


if __name__ == "__main__":
    main()
