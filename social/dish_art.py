"""The dish illustrations, for anything in social/ that wants to show the food.

    from dish_art import has_art, tile, hero

Eleven dishes have one, in `social/art/anime/<meal_id>.jpg`. They are the
cel-shaded anime set Menna approved on 2026-09-28, on the brand's own staging:
white plate, thin green rim (gold for dessert), cream linen. How they were
made, and why seven attempts at drawing the food with code were rejected
before them, is in .claude/skills/molokheya-dish-art.

THEY ARE TRACKED ON PURPOSE. Everything else this pipeline renders lives in
social/out/, which is gitignored because it can be rebuilt from the seed.
These cannot: each cost credits, and the balance is spent. The originals are
2K and stay in social/out/dishes/anime/; these are 1440px copies, which is
more than a 1080 wide card or reel ever asks for.

A dish with no illustration is not an error. Callers ask has_art() and fall
back to the typographic layout they already had, so the 106 dishes without
one render exactly as before.

Never substitute a near miss. molokhia_chicken shows chicken and rice beside
the bowl and bamia_lahma shows beef in the sauce; neither may stand in for
the meatless molokhia_bil_zeit or bamia_bil_zeit. A picture of the wrong
dish next to a real price is the one mistake these cards cannot afford.
"""

import functools
import os

from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(HERE, "art", "anime")


def path(meal_id):
    return os.path.join(ART, "%s.jpg" % meal_id)


def has_art(meal_id):
    return os.path.exists(path(meal_id))


def available():
    return sorted(f[:-4] for f in os.listdir(ART) if f.endswith(".jpg"))


@functools.lru_cache(maxsize=32)
def _source(meal_id):
    if not has_art(meal_id):
        raise SystemExit("no illustration for %r; have: %s"
                         % (meal_id, ", ".join(available())))
    return Image.open(path(meal_id)).convert("RGB")


@functools.lru_cache(maxsize=64)
def tile(meal_id, size, radius=None):
    """The dish as a rounded square with a soft shadow under it, RGBA.

    Returns an image larger than `size` by the shadow's margin; `tile_margin`
    says by how much, so callers can centre the picture rather than the box.
    """
    radius = int(size * 0.09) if radius is None else radius
    m = tile_margin(size)
    pic = _source(meal_id).resize((size, size), Image.LANCZOS)
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, size - 1, size - 1], radius, fill=255)

    out = Image.new("RGBA", (size + 2 * m, size + 2 * m), (0, 0, 0, 0))
    sh = Image.new("L", out.size, 0)
    ImageDraw.Draw(sh).rounded_rectangle(
        [m, m + m // 3, m + size, m + size + m // 3], radius, fill=120)
    sh = sh.filter(ImageFilter.GaussianBlur(m // 2))
    out.paste(Image.new("RGBA", out.size, (8, 34, 20, 255)), (0, 0), sh)
    out.paste(pic, (m, m), mask)
    return out


def tile_margin(size):
    return max(12, size // 14)


@functools.lru_cache(maxsize=32)
def hero(meal_id, width, height):
    """The dish cropped to fill width x height, RGB. Centre crop: every
    illustration has its plate in the middle of a square frame."""
    src = _source(meal_id)
    scale = max(width / src.width, height / src.height)
    w, h = int(round(src.width * scale)), int(round(src.height * scale))
    im = src.resize((w, h), Image.LANCZOS)
    x, y = (w - width) // 2, (h - height) // 2
    return im.crop((x, y, x + width, y + height))
