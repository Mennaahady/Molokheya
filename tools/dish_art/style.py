#!/usr/bin/env python3
"""Drawing primitives for the dish illustrations: the cartoon-shading recipe.

Kept apart from generate.py because this file is the STYLE and that file is
the KNOWLEDGE of what each dish looks like. Tuning the look should not risk
the ingredient mapping, which has been wrong before and was expensive.

WHY THESE PRIMITIVES
--------------------
The reference style we were handed staged food beautifully - cream table,
rimmed plate, napkin corner, a small side bowl - and then rendered the food
itself as filtered noise. Rice came out as chocolate sprinkles, feteer as an
orange blur, ful as molten wax. The two images that worked, the kofta skewers
and the molokheya, were the two whose food was DRAWN: discrete shapes with
edges. Everything here follows from that.

So a piece of food is never a texture. It is:

    an outlined shape  +  a darker edge  +  one highlight

and its silhouette is never a perfect circle, because perfect circles read as
clip art. blob() wobbles every outline on a seeded random walk and closes it
with Catmull-Rom, so the edge is smooth but hand-drawn rather than geometric.
That single change does more for "cartoonish but real" than any amount of
shading.
"""

import math

TAU = math.pi * 2


def e(x):
    return ("%.1f" % x).rstrip("0").rstrip(".")


def shade(col, f):
    """Darken (f<1) or lighten (f>1) a #RRGGBB, so every painter's outline and
    highlight are derived from its own fill rather than hand-picked."""
    r, g, b = (int(col[i:i + 2], 16) for i in (1, 3, 5))
    if f <= 1:
        r, g, b = r * f, g * f, b * f
    else:
        t = f - 1
        r, g, b = r + (255 - r) * t, g + (255 - g) * t, b + (255 - b) * t
    return "#%02X%02X%02X" % tuple(max(0, min(255, int(v))) for v in (r, g, b))


def closed(pts):
    """Catmull-Rom through the points, emitted as a closed cubic path."""
    n = len(pts)
    d = ["M%s %s" % (e(pts[0][0]), e(pts[0][1]))]
    for i in range(n):
        p0, p1 = pts[(i - 1) % n], pts[i]
        p2, p3 = pts[(i + 1) % n], pts[(i + 2) % n]
        d.append("C%s %s %s %s %s %s" % (
            e(p1[0] + (p2[0] - p0[0]) / 6.0), e(p1[1] + (p2[1] - p0[1]) / 6.0),
            e(p2[0] - (p3[0] - p1[0]) / 6.0), e(p2[1] - (p3[1] - p1[1]) / 6.0),
            e(p2[0]), e(p2[1])))
    return "".join(d) + "Z"


def blob(rng, cx, cy, r, wob=0.09, n=13, squash=1.0, rot=0.0):
    """A closed organic outline. wob is how far the radius wanders."""
    pts = []
    for i in range(n):
        a = TAU * i / n + rot
        rr = r * (1 + rng.uniform(-wob, wob))
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr * squash))
    return closed(pts)


def piece(d, col, sw=2.4, edge=0.62, op=None):
    """One drawn object: fill, darker outline from its own colour."""
    o = '' if op is None else ' opacity="%s"' % op
    return ('<path d="%s" fill="%s" stroke="%s" stroke-width="%s" '
            'stroke-linejoin="round"%s/>' % (d, col, shade(col, edge), e(sw), o))


def gloss(cx, cy, rx, ry, rot=-35, op=0.34):
    """The single highlight every piece gets, offset up and left because the
    whole set is lit from the same corner."""
    return ('<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="#FFFFFF" '
            'opacity="%s" transform="rotate(%s %s %s)"/>'
            % (e(cx), e(cy), e(rx), e(ry), op, e(rot), e(cx), e(cy)))


def lump(rng, cx, cy, r, col, wob=0.1, n=11, squash=1.0, sw=2.2, hi=0.42):
    """A blob with its outline and its highlight: the default food object."""
    g = [piece(blob(rng, cx, cy, r, wob, n, squash), col, sw)]
    if hi:
        g.append(gloss(cx - r * 0.3, cy - r * 0.33, r * hi, r * hi * 0.55 * squash))
    return "".join(g)


def scatter(rng, n, cx, cy, r_min, r_max, squash=1.0):
    """Points inside the food area, area-uniform so the middle is not crowded."""
    out = []
    for _ in range(n):
        a = rng.uniform(0, TAU)
        r = math.sqrt(rng.uniform(0, 1)) * (r_max - r_min) + r_min
        out.append((cx + math.cos(a) * r, cy + math.sin(a) * r * squash))
    return out


def grid(rng, n, cx, cy, r, step, jitter=0.22):
    """Points on a jittered lattice, for things that are PACKED rather than
    scattered: stuffed rolls, skewers, pieces laid out in a dish. Scatter
    makes those look spilled."""
    out, k = [], 0
    rows = int(r * 2 / step) + 1
    for iy in range(rows):
        y = cy - r + iy * step
        half = math.sqrt(max(0.0, r * r - (y - cy) ** 2))
        cols = int(half * 2 / step) + 1
        for ix in range(cols):
            x = cx - half + ix * step
            out.append((x + rng.uniform(-1, 1) * step * jitter,
                        y + rng.uniform(-1, 1) * step * jitter))
            k += 1
    rng.shuffle(out)
    return out[:n]


class Shapes:
    """Small repeated objects go into <defs> once and are placed with <use>.

    A dish has ninety rice grains and seventy specks of mince, and each one
    is a wobbled path of a dozen cubic segments. Writing every copy out in
    full took the first version of this style to 80 KB a dish, seven and a
    half megabytes across the set. Instancing them brings it back under ten.

    Painters draw a handful of VARIANTS at the origin and place each one
    many times; the variants are what stop the repetition from showing.
    """

    def __init__(self):
        self._ids = {}

    def place(self, markup, x, y, rot=0, scale=1.0):
        i = self._ids.setdefault(markup, "s%d" % len(self._ids))
        t = "translate(%s %s)" % (e(x), e(y))
        if rot:
            t += " rotate(%s)" % e(rot)
        if scale != 1.0:
            t += " scale(%s)" % e(scale)
        return '<use href="#%s" transform="%s"/>' % (i, t)

    def defs(self):
        return "".join('<g id="%s">%s</g>' % (i, m) for m, i in self._ids.items())
