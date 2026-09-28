#!/usr/bin/env python3
"""Ta'meya, cel-shaded, drawn with the claude-drawing skill's Anime engine.

    python tools/dish_paint/taameya.py [out.png]

Free, local, no image model: numpy + Pillow only.

WHY THIS ENGINE AND NOT THE SVG
-------------------------------
The SVG cel attempt got the composition right - three-quarter view, cast
shadow, a real pile - and still read as cartoon burgers, because SVG gives
you a flat fill and a stroke and nothing else. What the anime reference has
that it lacked is RENDERING: a hard-edged shadow crescent on every form, a
warm cast to the light, bloom on the highlights, grain on the paper. This
engine has all of those as primitives.

The load-bearing trick is the one the skill describes for its clouds: the
shadow face of a form is the form's own mask minus itself shifted toward the
light. One subtraction gives the crisp two-tone that IS cel shading.

Staging is the brand's, unchanged: white plate, thin primaryGreen rim (read
from app_theme.dart), warm cream linen, light from the upper left.
"""
import os
import re
import sys

SKILL = os.path.join(os.path.expanduser("~"), ".claude", "skills", "claude-drawing", "lib")
sys.path.insert(0, SKILL)
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

import numpy as np                      # noqa: E402
from anime import Anime                 # noqa: E402
from core import blob_pts, blur, shift  # noqa: E402


def brand():
    src = open(os.path.join(ROOT, "app/lib/core/theme/app_theme.dart"), encoding="utf-8").read()
    m = re.search(r"static const Color primaryGreen = Color\(0x[fF]{2}([0-9a-fA-F]{6})\)", src)
    return "#" + m.group(1)


GREEN = brand()
out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "social", "out", "dishes", "paint", "taameya.png")
os.makedirs(os.path.dirname(out), exist_ok=True)

W = H = 1200
a = Anime(W, H, seed=41)
rng = a.rng
LIGHT = (-0.55, -0.83)                  # upper left, the brand's one light
INK = "#4a2e1a"


def ell(cx, cy, rx, ry, n=90):
    t = np.linspace(0, 2 * np.pi, n, endpoint=False)
    return [(cx + rx * np.cos(u), cy + ry * np.sin(u)) for u in t]


def cel(mask, lit, shade, depth=10, outline=None, width=3.0):
    """Two-tone cel fill: lit colour, then the shadow crescent, then ink.

    The crescent is mask minus mask-shifted-toward-the-light, which is the
    hard-edged shadow every cel-shaded form has. `depth` is how far the
    light wraps around before the shadow starts."""
    a.fill(mask, lit)
    lit_side = shift(mask, int(LIGHT[0] * depth), int(LIGHT[1] * depth))
    a.fill(np.clip(mask - lit_side, 0, 1), shade)
    if outline is not None:
        a.lines(outline, width, INK, 0.9, closed=True)


# ---- table: warm cream linen with a soft fold, nothing else
a.fill(np.ones((H, W)), "#f4e4c4")
a.gradient(np.ones((H, W)), "#f8ead0", "#e6cfa6", 0, H)
fold = a.poly([(0, 880), (W, 820), (W, H), (0, H)])
a.fill(blur(fold, 40), "#dcc8a4", 0.35)
a.stage("table")

# ---- plate, seen at an angle
PX, PY, RX, RY = 600, 640, 640, 268
a.fill(blur(a.poly(ell(PX + 22, PY + 34, RX * 1.02, RY * 0.9)), 26), "#6b5535", 0.28)
lip = a.poly(ell(PX, PY + 16, RX, RY))
a.fill(lip, "#d9cfb9")
plate = a.poly(ell(PX, PY, RX, RY))
a.fill(plate, "#fdfbf4")
rim = np.clip(a.poly(ell(PX, PY, RX - 16, RY - 7)) - a.poly(ell(PX, PY, RX - 24, RY - 10.5)), 0, 1)
a.fill(rim, GREEN)
rim2 = np.clip(a.poly(ell(PX, PY, RX - 34, RY - 14)) - a.poly(ell(PX, PY, RX - 38, RY - 15.8)), 0, 1)
a.fill(rim2, GREEN, 0.55)
well = a.poly(ell(PX, PY + 4, RX * 0.72, RY * 0.7))
a.fill(well, "#f1ede4")
a.lines(ell(PX, PY, RX, RY), 2.2, "#b9ae9c", 0.55, closed=True)
a.stage("plate")

# ---- tahini dish behind the pile, real accompaniment
TX, TY = 905, 455
a.fill(blur(a.poly(ell(TX + 14, TY + 22, 156, 60)), 16), "#6b5535", 0.22)
a.fill(a.poly(ell(TX, TY + 12, 150, 57)), "#d9cfb9")
a.fill(a.poly(ell(TX, TY, 150, 57)), "#fdfbf4")
a.fill(np.clip(a.poly(ell(TX, TY, 134, 50)) - a.poly(ell(TX, TY, 127, 47)), 0, 1), GREEN)
tah = a.poly(ell(TX, TY + 3, 112, 40))
cel(tah, "#efe0bf", "#d9c49a", depth=9)
a.fill(a.poly(ell(TX - 26, TY - 8, 44, 12)), "#fbf2dc", 0.7)
a.lines(ell(TX, TY, 150, 57), 2.2, "#b9ae9c", 0.5, closed=True)

# ---- tomato slices, front right
for (cx, cy, r, rot) in [(1020, 760, 78, 0.0), (1085, 822, 76, 0.3), (950, 832, 70, -0.2)]:
    ry = r * 0.55
    m = a.poly(ell(cx, cy, r, ry))
    cel(m, "#e9553a", "#bf3a27", depth=9, outline=ell(cx, cy, r, ry), width=2.6)
    inner = a.poly(ell(cx, cy, r * 0.72, ry * 0.7))
    a.fill(inner, "#f27d64", 0.9)
    for k in range(7):
        ang = k * 2 * np.pi / 7 + rot
        a.fill(a.poly(ell(cx + np.cos(ang) * r * 0.42, cy + np.sin(ang) * ry * 0.42, 6, 3.6)), "#fbe9c9", 0.9)
    a.fill(a.poly(ell(cx, cy, r * 0.22, ry * 0.22)), "#f6b8a3")
a.stage("props")

# ---- the pile of ta'meya, drawn back to front so overlap reads as depth
CRUST, CRUST_D, CRUST_DD = "#c9832b", "#9c5d1c", "#6f3f12"
HERB, HERB_D = "#7cc043", "#4f8f2c"

def patty(cx, cy, r, split=False, seed=0, scale=1.0):
    r = r * scale
    ry = r * 0.84
    # A DOME, not a coin. Ta'meya is fried as a ball and flattens only a
    # little, so the silhouette is nearly round and the form is sold by a
    # deep shadow crescent rather than a visible side wall. The earlier
    # ry = 0.62 * r plus a thick slab is what made them read as burgers.
    top = blob_pts(cx, cy, r, ry, rough=0.16, n=52, seed=seed)
    slab = blob_pts(cx, cy + r * 0.12, r * 0.99, ry * 0.98, rough=0.16, n=52, seed=seed)
    a.fill(blur(a.poly(blob_pts(cx + 14, cy + ry * 0.55, r * 1.05, ry * 0.42, 0.1, 40, seed)), 12), "#6b5535", 0.32)
    a.fill(a.poly(slab), CRUST_DD)
    a.fill(np.clip(a.poly(slab) - a.poly(top), 0, 1), CRUST_D)
    tm = a.poly(top)
    cel(tm, CRUST, CRUST_D, depth=int(r * 0.30))
    # a second, deeper band at the far edge is what turns the disc into a ball
    deep = np.clip(tm - shift(tm, int(LIGHT[0] * r * 0.55), int(LIGHT[1] * r * 0.55)), 0, 1)
    a.fill(deep, CRUST_DD, 0.55)
    # craggy crust: a scatter of darker specks, and sesame seeds sitting proud
    for _ in range(int(36 * scale)):
        ang, rr = rng.uniform(0, 2 * np.pi), np.sqrt(rng.uniform(0, 1)) * 0.86
        px, py = cx + np.cos(ang) * r * rr, cy + np.sin(ang) * ry * rr
        a.fill(a.poly(blob_pts(px, py, rng.uniform(5, 11), rng.uniform(3, 6.5), 0.3, 14, int(px + py))), CRUST_D, 0.5)
    for _ in range(int(30 * scale)):
        ang, rr = rng.uniform(0, 2 * np.pi), np.sqrt(rng.uniform(0, 1)) * 0.8
        px, py = cx + np.cos(ang) * r * rr, cy + np.sin(ang) * ry * rr
        a.fill(a.poly(ell(px, py, 4.2, 2.5, 10)), "#f5e6c2", 0.95)
        a.fill(a.poly(ell(px - 0.8, py - 0.6, 1.6, 0.9, 8)), "#ffffff", 0.7)
    if split:
        # Broken open: the FRONT of the patty is the exposed green face, tilted
        # toward the viewer, and crust survives only along the back rim. A
        # green disc stamped on top reads as a lid; this reads as a
        # cross-section, which is what the reference shows.
        cut_y = cy - ry * 0.18
        inner = blob_pts(cx, cy + ry * 0.1, r * 0.9, ry * 0.95, rough=0.2, n=56, seed=seed + 7)
        im = np.clip(a.poly(inner) * tm * (a.YY > cut_y), 0, 1)
        cel(im, HERB, HERB_D, depth=int(r * 0.12))
        # the interior is dense with herb: many flecks in several greens, the
        # pale ones reading as the airy crumb catching light
        for _ in range(int(150 * scale)):
            ang, rr = rng.uniform(0, 2 * np.pi), np.sqrt(rng.uniform(0, 1)) * 0.9
            px, py = cx + np.cos(ang) * r * 0.8 * rr, cy + ry * 0.1 + np.sin(ang) * ry * 0.85 * rr
            if py > cut_y:
                a.fill(a.poly(ell(px, py, rng.uniform(2.5, 6), rng.uniform(1.5, 3.5), 10)),
                       rng.choice([HERB_D, "#3f7a22", "#a8d86a", "#c7ea8a", HERB_D]), 0.85)
        from core import spline as _sp
        brk = _sp([(cx - r * 0.92, cut_y + rng.uniform(-3, 3)), (cx - r * 0.4, cut_y + rng.uniform(-6, 6)),
                   (cx + r * 0.1, cut_y + rng.uniform(-6, 6)), (cx + r * 0.6, cut_y + rng.uniform(-5, 5)),
                   (cx + r * 0.92, cut_y + rng.uniform(-3, 3))], 8)
        a.lines(brk.tolist(), 2.6, INK, 0.8)
    else:
        # one soft specular on the lit side, the cel highlight
        a.fill(a.poly(ell(cx - r * 0.34, cy - ry * 0.3, r * 0.26, ry * 0.2)), "#ffffff", 0.22)
    a.lines(top, 3.2, INK, 0.9, closed=True)

# Six pieces, as the reference has: three whole at the back and sides, one
# whole lifted onto the pile, and the two broken halves front and centre
# where the green is the first thing the eye lands on.
pile = [  # (u, v, lift, split)  in plate units, back row first
    (-0.40, -0.52, 0, False), (0.18, -0.60, 0, False), (0.64, -0.10, 0, False),
    (-0.06, -0.24, 122, False),
    (-0.44, 0.16, 0, True), (0.22, 0.20, 0, True),
]
pile.sort(key=lambda p: (p[1] + (p[2] > 0) * 0.35))
for i, (u, v, lift, split) in enumerate(pile):
    x = PX + u * RX * 0.66
    y = PY + v * RY * 0.62 - lift
    s = 0.9 + 0.16 * ((v + 1) / 2)
    patty(x, y, 178, split=split, seed=100 + i, scale=s)
a.stage("pile")

# ---- warm the light: golden on the lit side, a touch of cool in the shade.
# Cel shadows that are only "darker" look coloured-in; a warm/cool split is
# most of what makes the reference feel lit.
diag = np.clip((a.XX / W) * 0.6 + (a.YY / H) * 0.4, 0, 1)
a.screen(np.clip(1 - diag * 1.6, 0, 1), "#ffcf7a", 0.14)
a.fill(np.clip(diag - 0.5, 0, 1), "#6a5a8a", 0.07)

# ---- steam, then the anime finishing pass
for k in range(3):
    x0 = PX - 90 + k * 90 + rng.uniform(-14, 14)
    h = rng.uniform(150, 240)
    sway = rng.choice([-40, 40])
    pts = [(x0, PY - RY * 0.9), (x0 + sway, PY - RY * 0.9 - h * 0.35),
           (x0 - sway * 0.6, PY - RY * 0.9 - h * 0.7), (x0 + sway * 0.3, PY - RY * 0.9 - h)]
    from core import spline
    sp = spline(pts, 12)
    a.lines(sp.tolist(), rng.uniform(16, 26), "#ffffff", 0.0)
    strip = a.poly([(p[0] - 11, p[1]) for p in sp] + [(p[0] + 11, p[1]) for p in sp[::-1]])
    a.fill(blur(strip, 12), "#ffffff", rng.uniform(0.28, 0.42))
a.sparkles(10, box=(300, 380, 900, 720), size=(1.5, 3.0))
a.bloom(0.84, 16, 0.22)
a.vignette(0.14)
a.save(out)
print("saved", out)
