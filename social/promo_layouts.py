"""Compositions for the brand posts, in either theme.

The statement cards in promo_cards.py all share one layout, which is correct for
a statement and monotonous across ten posts. These give each idea a shape: a word
at poster scale, a wall of names, a numbered list, a numeral, a seal, a split, a
quote, a mirror, a question, and one card that is almost empty.

## The two themes

`green` is the deep gradient with white type. `white` leads on gold.

Gold cannot carry text on white. #F4C542 on #FFFFFF is about 1.7:1, against a 4.5
floor, so gold set as type on a white card is unreadable for everyone and
invisible for some. The white theme therefore makes gold dominate as **fill**:
bands, panels, slabs, the seal, half of the split card. Type on gold is near
black at roughly 9:1, which is stronger than the green theme manages. Gold ends
up covering more of the card than it ever could as lettering, and stays legible.

Small green text does the work gold cannot: #1C7A43 is the text green, and it
clears AA on white comfortably.

Every function takes (img, d, c, lang, rtl, ctx) and draws in place:

    c    the copy dict for this card and language
    ctx  what the card needs from the catalogue, plus ctx["pal"], the theme

Text goes through brand.shape via draw_text without exception: Pillow has no
raqm here, so a string that skips it comes out disconnected and reversed.
"""

from PIL import Image

from promo_mark import circle_icon, lockup
from brand import (CANVAS, GOLD, GREEN_TEXT, MARGIN, MUTED, ON_GREEN, PRIMARY, DARK,
                   draw_text, font, gradient, rule,
                   shape, text_width, wrap)

W, H = CANVAS
WHITE = (255, 255, 255)

THEMES = {
    "green": {
        "solid": None,            # None means paint the brand gradient
        "head": WHITE,
        "body": ON_GREEN,
        "kicker": GOLD,
        "closer": GOLD,
        "accent": GOLD,
        "panel": WHITE,           # a panel laid over the gradient
        "on_panel": DARK,
        "hair": (86, 134, 104),
        "on_dark": True,
        "rule_h": 10,
    },
    "white": {
        "solid": WHITE,
        "head": DARK,
        "body": MUTED,
        "kicker": GREEN_TEXT,     # gold as type on white fails contrast outright
        "closer": GREEN_TEXT,
        "accent": GOLD,
        "panel": GOLD,            # gold dominates by covering area, not lettering
        "on_panel": DARK,
        "hair": (225, 216, 196),
        "on_dark": False,
        "rule_h": 16,
    },
}


def base_image(theme):
    pal = THEMES[theme]
    if pal["solid"] is None:
        return gradient((W, H), diagonal=0.3)
    return Image.new("RGB", (W, H), pal["solid"])


def _chrome(img, d, lang, rtl, icon, cta, closer=None, pal=None):
    """The furniture every card carries: mark at the top, closer and CTA at the
    bottom. Drawn last so a composition can use the full canvas above it."""
    pal = pal or THEMES["green"]
    start = W - MARGIN if rtl else MARGIN
    lockup(img, d, start, 60, size=52, on_dark=pal["on_dark"], rtl=rtl,
                icon_path=icon)
    if closer:
        draw_text(d, (start, H - 250), closer, font(34, 600), pal["closer"],
                  align="start", rtl=rtl)
    draw_text(d, (start, H - 186), cta, font(29, 500), pal["body"],
              align="start", rtl=rtl)
    rule(d, 0, H - pal["rule_h"], W, pal["accent"], pal["rule_h"])


def _band(d, y0, y1, pal):
    """A full-bleed slab of the theme's panel colour. In the white theme this is
    the gold; in the green theme it is a white card, so it is inset instead."""
    if pal["solid"] is None:
        d.rounded_rectangle([MARGIN - 20, y0, W - MARGIN + 20, y1], 28,
                            fill=pal["panel"])
    else:
        d.rectangle([0, y0, W, y1], fill=pal["panel"])


# ----------------------------------------------------------------- oversized ---
def oversized(img, d, c, lang, rtl, ctx):
    """One word at the largest size the canvas will carry.

    The size is solved for rather than picked: ملوخية and Molokheya are very
    different widths, and a size that fills the card for one overflows for the
    other. Binary search on the measured width keeps both flush to the margins,
    which is the whole effect.
    """
    pal = ctx["pal"]
    target = W - MARGIN * 2
    lo, hi = 60, 320
    while lo < hi:
        mid = (lo + hi + 1) // 2
        if text_width(c["word"], font(mid, 700)) <= target:
            lo = mid
        else:
            hi = mid - 1
    f = font(lo, 700)
    shaped = shape(c["word"])

    # The word's own box, measured, so the slab wraps it rather than guessing.
    probe = d.textbbox((W / 2, 520), shaped, font=f, anchor="ma")
    if pal["solid"] is not None:
        _band(d, probe[1] - 70, probe[3] + 70, pal)
        ink = pal["on_panel"]
    else:
        ink = pal["head"]

    draw_text(d, (W / 2, 400), c["above"], font(34, 500), pal["kicker"],
              align="center", rtl=rtl)
    d.text((W / 2, 520), shaped, font=f, fill=ink, anchor="ma")

    # Measured, not estimated. A multiple of the point size put the rule through
    # the descenders of ملوخية, because Arabic descends well past where a Latin
    # cap-height rule of thumb expects a baseline to be.
    # Clamped against the closer, which sits at H - 250. Placing this purely
    # relative to the word ran الجمعة straight into it.
    y = min(probe[3] + (116 if pal["solid"] is not None else 46), H - 380)
    rule(d, W / 2 - 70, y, W / 2 + 70, pal["accent"], 8)
    draw_text(d, (W / 2, y + 54), c["below"], font(38, 500), pal["body"],
              align="center", rtl=rtl)


# ---------------------------------------------------------------------- wall ---
def wall(img, d, c, lang, rtl, ctx):
    """Real dish names, packed into lines at mixed weights.

    The names come from the catalogue, so this card cannot advertise a dish the
    app does not have. Sizes alternate to give the block texture; the packing is
    greedy on measured width, so no line ever overruns the margin.
    """
    pal = ctx["pal"]
    names = ctx["names"]
    max_w = W - MARGIN * 2
    sizes = [58, 44, 52, 40, 62, 46]

    # The block is bounded by the space it has, not by a line count. English dish
    # names are far longer than the Arabic, so nine lines fitted one language and
    # ran the last line straight through the footer in the other.
    top, row_h = 320, 96
    max_rows = (H - 300 - top) // row_h

    lines, line, line_w, i = [], [], 0, 0
    for name in names:
        size = sizes[i % len(sizes)]
        w = text_width(name, font(size, 600)) + 44
        if w > max_w:
            continue
        if line and line_w + w > max_w:
            lines.append(line)
            line, line_w = [], 0
            if len(lines) >= max_rows:
                break
        line.append((name, size))
        line_w += w
        i += 1
    if line and len(lines) < max_rows:
        lines.append(line)

    if pal["solid"] is not None:
        _band(d, top - 56, top + len(lines) * row_h + 20, pal)
        ink, alt = pal["on_panel"], PRIMARY
    else:
        ink, alt = pal["head"], pal["accent"]

    start = W - MARGIN if rtl else MARGIN
    draw_text(d, (start, 214), c["kicker"], font(32, 600), pal["kicker"],
              align="start", rtl=rtl)

    y = top
    for row in lines:
        x = start
        for name, size in (reversed(row) if rtl else row):
            f = font(size, 600)
            w = text_width(name, f)
            # Every third name picks up the secondary ink, so the block has
            # rhythm without a second typeface.
            draw_text(d, (x, y), name, f, alt if hash(name) % 3 == 0 else ink,
                      align="start", rtl=rtl)
            x = x - w - 44 if rtl else x + w + 44
        y += row_h


# ---------------------------------------------------------------------- list ---
def numbered_list(img, d, c, lang, rtl, ctx):
    """Five items, each on its own rule, numbered in the reading direction."""
    pal = ctx["pal"]
    start = W - MARGIN if rtl else MARGIN
    draw_text(d, (start, 214), c["kicker"], font(32, 600), pal["kicker"],
              align="start", rtl=rtl)

    y = 330
    for i, item in enumerate(c["items"], 1):
        # The index sits in a filled chip rather than beside the item, which is
        # what lets gold carry it on a white card without becoming small gold type.
        chip = 54
        cx = start - chip if rtl else start
        d.rounded_rectangle([cx, y + 6, cx + chip, y + 6 + chip], 14,
                            fill=pal["accent"])
        d.text((cx + chip / 2, y + 6 + chip / 2), "%d" % i, font=font(28, 700),
               fill=DARK, anchor="mm")

        x = start - 96 if rtl else start + 96
        draw_text(d, (x, y), item, font(62, 700), pal["head"], align="start", rtl=rtl)
        d.rectangle([MARGIN, y + 104, W - MARGIN, y + 106], fill=pal["hair"])
        y += 140


# ------------------------------------------------------------------- numeral ---
def numeral(img, d, c, lang, rtl, ctx):
    """A single figure, set large enough that it is the whole composition.

    The figure is named by the copy rather than assumed. It defaulted to the
    recipe count, which silently put 95 on the ingredients card.
    """
    pal = ctx["pal"]
    value = str(ctx[c.get("figure", "count")])
    draw_text(d, (W / 2, 372), c["above"], font(34, 500), pal["kicker"],
              align="center", rtl=rtl)

    f = font(300, 700)
    box = d.textbbox((W / 2, 432), value, font=f, anchor="ma")
    if pal["solid"] is not None:
        pad = 64
        d.rounded_rectangle([box[0] - pad, box[1] - pad, box[2] + pad, box[3] + pad],
                            40, fill=pal["panel"])
        ink = pal["on_panel"]
    else:
        ink = pal["head"]
    d.text((W / 2, 432), value, font=f, fill=ink, anchor="ma")

    y = box[3] + (128 if pal["solid"] is not None else 70)
    for line in wrap(c["below"], font(38, 500), W - MARGIN * 2 - 60):
        draw_text(d, (W / 2, y), line, font(38, 500), pal["body"],
                  align="center", rtl=rtl)
        y += 56


# ---------------------------------------------------------------------- seal ---
def seal(img, d, c, lang, rtl, ctx):
    """A stamp: two rings, the mark inside, a line above and below."""
    pal = ctx["pal"]
    cx, cy, r = W / 2, 720, 268

    # On white the disc is filled gold, which is the single biggest area of gold
    # in the set and the reason this card carries the theme.
    if pal["solid"] is not None:
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=pal["panel"])
        d.ellipse([cx - r + 16, cy - r + 16, cx + r - 16, cy + r - 16],
                  outline=WHITE, width=3)
        ink = pal["on_panel"]
    else:
        d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=pal["accent"], width=6)
        d.ellipse([cx - r + 18, cy - r + 18, cx + r - 18, cy + r - 18],
                  outline=pal["accent"], width=2)
        ink = pal["head"]

    mark = 150
    icon = circle_icon(ctx["icon"], mark)
    img.paste(icon, (int(cx - mark / 2), int(cy - mark / 2) - 6), icon)

    # Each line is fitted to the chord at its own height, not to the circle's
    # width. "For Egyptian kitchens" is half again as wide as لمطابخ مصرية, and
    # fitting it to the full diameter still ran it through the ring, because it
    # sits near the bottom where the circle has narrowed to two thirds of that.
    inner = r - 18

    def fitted(text, offset, ceiling=40):
        half = (inner ** 2 - offset ** 2) ** 0.5
        room = max(int(half * 2) - 34, 120)
        size = ceiling
        while size > 18 and text_width(text, font(size, 700)) > room:
            size -= 1
        return font(size, 700)

    top_y, bottom_y = cy - r + 70, cy + r - 108
    draw_text(d, (cx, top_y), c["top"], fitted(c["top"], abs(top_y + 20 - cy)),
              ink, align="center", rtl=rtl)
    draw_text(d, (cx, bottom_y), c["bottom"],
              fitted(c["bottom"], abs(bottom_y + 20 - cy)), ink,
              align="center", rtl=rtl)


# --------------------------------------------------------------------- split ---
def split(img, d, c, lang, rtl, ctx):
    """Two halves for a two-part idea, so the card reads as a contrast before a
    single word of it has been read."""
    pal = ctx["pal"]
    if pal["solid"] is not None:
        d.rectangle([0, H // 2, W, H], fill=pal["panel"])
        top_ink, bottom_ink = pal["head"], pal["on_panel"]
    else:
        img.paste(Image.new("RGB", (W, H // 2), (12, 56, 32)), (0, H // 2))
        top_ink, bottom_ink = ON_GREEN, WHITE

    start = W - MARGIN if rtl else MARGIN
    draw_text(d, (start, 214), c["kicker"], font(32, 600), pal["kicker"],
              align="start", rtl=rtl)

    y = 380
    for line in wrap(c["left"], font(76, 700), W - MARGIN * 2):
        draw_text(d, (start, y), line, font(76, 700), top_ink, align="start", rtl=rtl)
        y += 104

    y = H // 2 + 96
    for line in wrap(c["right"], font(76, 700), W - MARGIN * 2):
        draw_text(d, (start, y), line, font(76, 700), bottom_ink,
                  align="start", rtl=rtl)
        y += 104


# --------------------------------------------------------------------- quote ---
def quote(img, d, c, lang, rtl, ctx):
    """A sentiment, given the room a pull quote gets and an oversized mark.

    The quote mark is the one place gold works as a glyph on white: at 220pt it
    is a graphic shape, not type anybody has to read.
    """
    pal = ctx["pal"]
    mark_x = W - MARGIN - 40 if rtl else MARGIN
    d.text((mark_x, 290), shape("”" if rtl else "“"), font=font(220, 700),
           fill=pal["accent"], anchor="ma")

    start = W - MARGIN if rtl else MARGIN
    y = 520
    for line in wrap(c["quote"], font(72, 700), W - MARGIN * 2):
        draw_text(d, (start, y), line, font(72, 700), pal["head"],
                  align="start", rtl=rtl)
        y += 100

    y += 36
    rule(d, start - 110 if rtl else start, y, start if rtl else start + 110,
         pal["accent"], 8)
    y += 52
    for line in wrap(c["attrib"], font(38, 500), W - MARGIN * 2):
        draw_text(d, (start, y), line, font(38, 500), pal["body"],
                  align="start", rtl=rtl)
        y += 56


# -------------------------------------------------------------------- mirror ---
def mirror(img, d, c, lang, rtl, ctx):
    """Two scripts facing each other across a rule, the second on a filled pill."""
    pal = ctx["pal"]
    start = W - MARGIN if rtl else MARGIN
    draw_text(d, (start, 214), c["kicker"], font(32, 600), pal["kicker"],
              align="start", rtl=rtl)

    d.text((W / 2, 430), shape(c["a"]), font=font(104, 700), fill=pal["head"],
           anchor="ma")

    f = font(104, 700)
    shaped = shape(c["b"])
    box = d.textbbox((W / 2, 660), shaped, font=f, anchor="ma")
    if pal["solid"] is not None:
        d.rounded_rectangle([box[0] - 56, box[1] - 34, box[2] + 56, box[3] + 34],
                            36, fill=pal["panel"])
        ink = pal["on_panel"]
    else:
        ink = pal["body"]

    rule(d, W / 2 - 90, 600, W / 2 + 90, pal["accent"], 8)
    d.text((W / 2, 660), shaped, font=f, fill=ink, anchor="ma")


# ------------------------------------------------------------------ question ---
def question(img, d, c, lang, rtl, ctx):
    """A question with the page left open under it, so the card looks like it is
    waiting for an answer rather than making a point."""
    pal = ctx["pal"]
    start = W - MARGIN if rtl else MARGIN
    draw_text(d, (start, 214), c["kicker"], font(32, 600), pal["kicker"],
              align="start", rtl=rtl)

    y = 360
    for line in wrap(c["question"], font(68, 700), W - MARGIN * 2):
        draw_text(d, (start, y), line, font(68, 700), pal["head"],
                  align="start", rtl=rtl)
        y += 96

    # Ruled lines, like a form nobody has filled in yet. Gold carries them on
    # white, where they are among the few large marks on the card.
    y += 60
    for _ in range(3):
        d.rectangle([MARGIN, y, W - MARGIN, y + (6 if pal["solid"] else 2)],
                    fill=pal["accent"] if pal["solid"] else WHITE)
        y += 86


# ------------------------------------------------------------------- minimal ---
def minimal(img, d, c, lang, rtl, ctx):
    """One short line in a mostly empty field. The restraint is the post."""
    pal = ctx["pal"]
    start = W - MARGIN if rtl else MARGIN

    rule(d, start - 130 if rtl else start, 560, start if rtl else start + 130,
         pal["accent"], 10)

    y = 640
    for line in wrap(c["line"], font(54, 600), W - MARGIN * 2):
        draw_text(d, (start, y), line, font(54, 600), pal["head"],
                  align="start", rtl=rtl)
        y += 78


LAYOUTS = {
    "oversized": oversized,
    "wall": wall,
    "list": numbered_list,
    "numeral": numeral,
    "seal": seal,
    "split": split,
    "quote": quote,
    "mirror": mirror,
    "question": question,
    "minimal": minimal,
}
