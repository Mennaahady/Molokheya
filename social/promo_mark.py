"""The Molokheya mark, masked round.

The brand mark is a circle. `brand.rounded_icon` masks the source asset to a
rounded square, which is the iOS/Android app-icon shape rather than the logo
shape, and `brand.logo_lockup` inherits it. Both are correct for a home-screen
icon and wrong everywhere else.

`landing/assets/icon.png` is a fully opaque 512x512 white square with the leaf
centred, so the shape comes entirely from whatever mask is applied. Masking it to
a circle costs nothing and is what the logo actually is.

brand.rounded_icon now masks to a circle too (it was corrected on 2026-10-24), so
the recipe carousels, the contact sheets, the videos and the Play Store graphic
all draw the round mark. This module is kept because the promo cards import it.
"""

import functools

from PIL import Image, ImageDraw

from brand import CREAM, GREEN_TEXT, font, text_width


@functools.lru_cache(maxsize=16)
def circle_icon(path, size):
    """The mark as a circle. Cached: it is drawn at least twice per card."""
    icon = Image.open(path).convert("RGBA").resize((size, size), Image.LANCZOS)
    mask = Image.new("L", (size * 4, size * 4), 0)
    # Drawn at 4x and downsampled, because a circle this size drawn directly has
    # visibly stepped edges against a flat background, and every card has one.
    ImageDraw.Draw(mask).ellipse([0, 0, size * 4 - 1, size * 4 - 1], fill=255)
    icon.putalpha(mask.resize((size, size), Image.LANCZOS))
    return icon


def lockup(img, d, x, y, size=64, on_dark=True, rtl=False, icon_path=None):
    """Mark plus wordmark. x is the logical start edge; returns the height.

    Mirrors brand.logo_lockup exactly apart from the mask, so the two can sit in
    one grid without the spacing shifting.
    """
    icon = circle_icon(icon_path, size)
    f = font(int(size * 0.56), 800)
    gap = 18
    total = size + gap + text_width("Molokheya", f)
    left = x - total if rtl else x

    img.paste(icon, (int(left), int(y)), icon)
    d.text((left + size + gap, y + size / 2), "Molokheya", font=f,
           fill=CREAM if on_dark else GREEN_TEXT, anchor="lm")
    return size
