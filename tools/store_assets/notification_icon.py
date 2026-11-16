#!/usr/bin/env python3
"""Trace the app mark into the Android status-bar icon.

    python tools/store_assets/notification_icon.py

Android draws a notification's small icon as a flat white silhouette (it only
uses the alpha channel), so the coloured launcher icon cannot be used and the
old hand-drawn single leaf looked like a blob. This traces the real mark in
app/assets/icon/icon.png (the green shape on cream) into a vector drawable at
app/android/app/src/main/res/drawable/ic_stat_reminder.xml, so the status-bar
glyph is the same two-leaf mark as the launcher icon.

Marching squares on a downscaled mask, loops joined, then simplified. No
dependencies beyond Pillow and numpy.
"""
import os

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SOURCE = os.path.join(ROOT, "app", "assets", "icon", "icon.png")
TARGET = os.path.join(ROOT, "app", "android", "app", "src", "main", "res", "drawable", "ic_stat_reminder.xml")
GRID = 260          # mask resolution the contour is traced on
EPS = 0.7           # simplification tolerance, in mask pixels
VIEW = 24.0
FIT = 20.0          # the mark fills this much of the 24dp canvas


def mask():
    rgb = np.array(Image.open(SOURCE).convert("RGB")).astype(int)
    green = (rgb[:, :, 1] - rgb[:, :, 0]) > 40
    ys, xs = np.where(green)
    x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
    crop = Image.fromarray((green[y0:y1 + 1, x0:x1 + 1] * 255).astype("uint8"))
    scale = GRID / max(crop.size)
    small = crop.resize((max(1, round(crop.width * scale)), max(1, round(crop.height * scale))), Image.LANCZOS)
    return np.pad(np.array(small) > 127, 1)


def loops(m):
    """Marching squares at the 0.5 level of a binary mask: closed polygons."""
    h, w = m.shape
    segs = {}
    def add(a, b):
        segs.setdefault(a, []).append(b)
        segs.setdefault(b, []).append(a)
    for y in range(h - 1):
        for x in range(w - 1):
            tl, tr, br, bl = int(m[y, x]), int(m[y, x + 1]), int(m[y + 1, x + 1]), int(m[y + 1, x])
            code = (tl << 3) | (tr << 2) | (br << 1) | bl
            t, r, b, l = (x + .5, y), (x + 1, y + .5), (x + .5, y + 1), (x, y + .5)
            table = {1: [(l, b)], 2: [(b, r)], 3: [(l, r)], 4: [(t, r)], 5: [(l, t), (b, r)], 6: [(t, b)],
                     7: [(l, t)], 8: [(l, t)], 9: [(t, b)], 10: [(l, b), (t, r)], 11: [(t, r)], 12: [(l, r)],
                     13: [(b, r)], 14: [(l, b)]}
            for a, c in table.get(code, []):
                add(a, c)
    seen, out = set(), []
    for start in list(segs):
        if start in seen:
            continue
        loop, prev, cur = [start], None, start
        while True:
            seen.add(cur)
            nxt = [n for n in segs[cur] if n != prev]
            if not nxt:
                break
            prev, cur = cur, nxt[0]
            if cur == start:
                break
            loop.append(cur)
        if len(loop) > 6:
            out.append(loop)
    return out


def rdp(points, eps):
    if len(points) < 3:
        return points
    (x1, y1), (x2, y2) = points[0], points[-1]
    dx, dy = x2 - x1, y2 - y1
    norm = (dx * dx + dy * dy) ** 0.5 or 1.0
    dists = [abs(dy * (x - x1) - dx * (y - y1)) / norm for x, y in points[1:-1]]
    i = max(range(len(dists)), key=dists.__getitem__) if dists else 0
    if dists and dists[i] > eps:
        left = rdp(points[:i + 2], eps)
        return left[:-1] + rdp(points[i + 1:], eps)
    return [points[0], points[-1]]


def simplify_loop(loop):
    """RDP needs distinct end points, so split the closed loop in two."""
    half = len(loop) // 2
    a = rdp(loop[:half + 1], EPS)
    b = rdp(loop[half:] + [loop[0]], EPS)
    return a[:-1] + b[:-1]


def build():
    m = mask()
    ls = [simplify_loop(l) for l in loops(m)]
    xs = [p[0] for l in ls for p in l]
    ys = [p[1] for l in ls for p in l]
    x0, y0 = min(xs), min(ys)
    k = FIT / max(max(xs) - x0, max(ys) - y0)
    ox = (VIEW - (max(xs) - x0) * k) / 2
    oy = (VIEW - (max(ys) - y0) * k) / 2
    d = []
    for l in ls:
        pts = ["%.2f,%.2f" % ((x - x0) * k + ox, (y - y0) * k + oy) for x, y in l]
        d.append("M" + " L".join(pts) + " Z")
    return " ".join(d)


if __name__ == "__main__":
    path = build()
    xml = '''<?xml version="1.0" encoding="utf-8"?>
<!-- Status-bar glyph for reminders. Android wants white on transparent: it
     tints the shape itself, and a coloured launcher icon would render as a
     grey square. Traced from the app mark by tools/store_assets/notification_icon.py,
     so it is the same two-leaf mark as the launcher icon. Do not edit by hand. -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp"
    android:height="24dp"
    android:viewportWidth="24"
    android:viewportHeight="24">
    <path
        android:fillColor="#FFFFFFFF"
        android:fillType="evenOdd"
        android:pathData="%s" />
</vector>
''' % path
    with open(TARGET, "w", encoding="utf-8", newline="\n") as f:
        f.write(xml)
    print(TARGET, len(path), "chars of path")
