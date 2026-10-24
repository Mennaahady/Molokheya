"""Brand tokens, Arabic-aware text drawing, and shared shapes for Molokheya cards.

Everything visual lives here so the slide builders in render_cards.py stay readable.
Palette and shape rules are taken from docs/BRAND_IDENTITY.md; if that file changes,
change this one to match rather than drifting.
"""

import functools
import os

from arabic_reshaper import ArabicReshaper
from bidi.algorithm import get_display
from PIL import Image, ImageDraw, ImageFilter, ImageFont

_REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# The typeface is IBM Plex Sans Arabic, and these are the exact files the Flutter
# app bundles (app/pubspec.yaml) and the landing page loads from Google Fonts.
# Reading them from app/assets rather than keeping a second copy here means the
# cards cannot drift away from the product the day someone changes the font again.
#
# It is a static family with four weights, not a variable font, so there is no 800:
# a request for one snaps down to Bold. The site asks Google Fonts for exactly
# 400;500;600;700, so that is the whole palette.
FONT_DIR = os.path.join(_REPO, "app", "assets", "fonts")
FONT_FILES = {
    400: "IBMPlexSansArabic-Regular.ttf",
    500: "IBMPlexSansArabic-Medium.ttf",
    600: "IBMPlexSansArabic-SemiBold.ttf",
    700: "IBMPlexSansArabic-Bold.ttf",
}


def font_path(weight=400):
    """Nearest available weight file. 800 snaps to Bold, since 800 does not exist."""
    nearest = min(FONT_FILES, key=lambda w: abs(w - weight))
    return os.path.join(FONT_DIR, FONT_FILES[nearest])


def font_paths():
    return [os.path.join(FONT_DIR, name) for name in FONT_FILES.values()]

# ---------------------------------------------------------------- palette ---
# Fills use PRIMARY. Green set as TEXT on a light surface must use GREEN_TEXT:
# PRIMARY scores 4.47 on cream, just under the 4.5 AA floor.
PRIMARY = (30, 132, 73)        # #1E8449
GREEN_TEXT = (28, 122, 67)     # #1C7A43
GREEN_DEEP = (18, 74, 44)      # gradient endpoint
DARK = (18, 32, 22)            # #122016
GOLD = (244, 197, 66)          # #F4C542  accent only, never a large fill
CREAM = (255, 248, 238)        # #FFF8EE
MUTED = (117, 111, 101)        # #756f65  muted body text on cream
ON_GREEN = (224, 236, 225)     # soft cream for body text on the green surfaces
HAIRLINE = (226, 216, 200)

# One green stepped through lightness, per the brand doc. Not five hues.
# Every category is the brand green. A five tone scale was built and
# dropped because it read as five different greens on a phone, and
# categories are told apart by their labels rather than by colour. See
# app/lib/core/theme/app_theme.dart, where categoryBreakfast through
# categoryDessert are all primaryGreen.
#
# This dict kept the dropped ramp long after the app abandoned it. Nothing
# read it, so nothing was visibly wrong until dish_cards.py reached for it
# on 2026-09-26 and put five greens back on 95 cards. Kept rather than
# deleted so a lookup still answers, and now it answers correctly.
CATEGORY_COLOR = {
    "breakfast": PRIMARY,
    "mainDish": PRIMARY,
    "side": PRIMARY,
    "soupStew": PRIMARY,
    "dessert": PRIMARY,
}

RADIUS_CARD = 20
RADIUS_CHIP = 14

CANVAS = (1080, 1350)  # 4:5, the strongest-performing Instagram feed ratio
MARGIN = 84


# ------------------------------------------------------------------ fonts ---
@functools.lru_cache(maxsize=256)
def font(size, weight=400):
    """IBM Plex Sans Arabic at a given size and weight."""
    return ImageFont.truetype(font_path(weight), size)


# ------------------------------------------------------------------- text ---
def has_arabic(text):
    return any("؀" <= ch <= "ۿ" or "ݐ" <= ch <= "ݿ" for ch in str(text))


# Pillow here has no raqm, so the reshaper maps Arabic to the presentation forms
# block itself. Fonts vary in how much of that block they carry: Cairo shipped
# initial, medial and final but no isolated forms, which silently produced tofu.
# IBM Plex Sans Arabic carries 336 forms and covers every string we draw, but
# use_unshaped_instead_of_isolated stays on because it is the safer default and
# costs nothing. check_glyphs() verifies the real answer against the real files.
_RESHAPER = ArabicReshaper(configuration={
    "delete_harakat": False,
    "support_ligatures": True,
    "use_unshaped_instead_of_isolated": True,
})


def shape(text):
    """Contextual forms + bidi reorder. Pillow here has no raqm, so we do it ourselves.

    Every string that reaches ImageDraw.text must pass through this, including
    mixed strings on otherwise-English cards.
    """
    text = str(text)
    return get_display(_RESHAPER.reshape(text)) if has_arabic(text) else text


def text_width(text, f):
    return f.getbbox(shape(text))[2] - f.getbbox(shape(text))[0]


def draw_text(d, xy, text, f, fill, align="start", rtl=False):
    """Draw with logical alignment. `start` means right in RTL, left in LTR."""
    if align == "start":
        anchor_x = "r" if rtl else "l"
    elif align == "end":
        anchor_x = "l" if rtl else "r"
    else:
        anchor_x = "m"
    d.text(xy, shape(text), font=f, fill=fill, anchor=anchor_x + "a")


def wrap(text, f, max_width):
    """Word-wrap on the logical string, measuring each candidate line shaped."""
    words = str(text).split()
    if not words:
        return [""]
    lines, line = [], words[0]
    for w in words[1:]:
        if text_width(line + " " + w, f) <= max_width:
            line += " " + w
        else:
            lines.append(line)
            line = w
    lines.append(line)
    return lines


def draw_block(d, x, y, text, f, fill, max_width, line_height, align="start", rtl=False):
    """Wrapped paragraph. Returns the y coordinate just past the last line."""
    for line in wrap(text, f, max_width):
        draw_text(d, (x, y), line, f, fill, align=align, rtl=rtl)
        y += line_height
    return y


# ----------------------------------------------------------------- shapes ---
@functools.lru_cache(maxsize=8)
def _gradient(size, top, bottom, diagonal):
    """Built at 1/8 scale then upsampled. A gradient has no high-frequency detail,
    so this is visually identical to the per-pixel loop and about 60x cheaper,
    which matters when rendering 760 slides."""
    w, h = size
    sw, sh = max(w // 8, 2), max(h // 8, 2)
    small = Image.new("RGB", (sw, sh))
    px = small.load()
    vert = 1.0 - diagonal
    for y in range(sh):
        for x in range(sw):
            t = min(1.0, (y / sh) * vert + (x / sw) * diagonal)
            px[x, y] = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
    return small.resize(size, Image.BICUBIC)


def gradient(size, top=PRIMARY, bottom=GREEN_DEEP, diagonal=0.45):
    """Brand gradient. `diagonal` mixes in horizontal travel; 0 is a pure vertical."""
    return _gradient(tuple(size), tuple(top), tuple(bottom), diagonal).copy()


@functools.lru_cache(maxsize=16)
def rounded_icon(path, size):
    """The app icon masked to a circle: the brand mark is round, as it is in the app. Cached: it is loaded per slide.

    (The name is from when this was the rounded-square app-icon shape; it is kept so the callers do not change.)
    The mask is drawn at 4x and downsampled, because a circle drawn directly has stepped edges on a flat background."""
    icon = Image.open(path).convert("RGBA").resize((size, size), Image.LANCZOS)
    mask = Image.new("L", (size * 4, size * 4), 0)
    ImageDraw.Draw(mask).ellipse([0, 0, size * 4 - 1, size * 4 - 1], fill=255)
    icon.putalpha(mask.resize((size, size), Image.LANCZOS))
    return icon


def glow(img, center, radius, color=GOLD, strength=44):
    """Soft radial wash. Gold is an accent, so keep strength low."""
    layer = Image.new("L", img.size, 0)
    d = ImageDraw.Draw(layer)
    cx, cy = center
    for r in range(radius, 0, -6):
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=int(strength * (1 - r / radius) ** 2))
    img.paste(Image.new("RGB", img.size, color), (0, 0), layer)
    return img


def shadow(img, box, radius=RADIUS_CARD, blur=18, opacity=110, tint=(10, 40, 24)):
    layer = Image.new("L", img.size, 0)
    ImageDraw.Draw(layer).rounded_rectangle(box, radius, fill=opacity)
    img.paste(Image.new("RGB", img.size, tint), (0, 0), layer.filter(ImageFilter.GaussianBlur(blur)))
    return img


def chip(d, x, y, label, f, fg, bg, rtl=False, pad_x=26, pad_y=12, outline=None):
    """Pill label. x is the logical start edge. Returns (width, height)."""
    tw = text_width(label, f)
    th = f.getbbox("Ag")[3]
    w, h = tw + pad_x * 2, th + pad_y * 2
    left = x - w if rtl else x
    d.rounded_rectangle([left, y, left + w, y + h], RADIUS_CHIP, fill=bg, outline=outline, width=2 if outline else 0)
    d.text((left + w / 2, y + h / 2), shape(label), font=f, fill=fg, anchor="mm")
    return w, h


def rule(d, x0, y, x1, color=GOLD, height=6):
    d.rectangle([x0, y, x1, y + height], fill=color)


def logo_lockup(img, d, x, y, size=64, on_dark=True, rtl=False, icon_path=None):
    """Icon + wordmark. x is the logical start edge; returns the lockup height."""
    icon = rounded_icon(icon_path, size)
    f = font(int(size * 0.56), 800)
    gap = 18
    word_w = text_width("Molokheya", f)
    total = size + gap + word_w
    left = x - total if rtl else x

    img.paste(icon, (int(left), int(y)), icon)
    d.text((left + size + gap, y + size / 2), "Molokheya", font=f,
           fill=CREAM if on_dark else GREEN_TEXT, anchor="lm")
    return size
