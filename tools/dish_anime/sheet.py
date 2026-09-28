#!/usr/bin/env python3
"""Contact sheet for reviewing dish art, at the sizes it is actually used.

    python tools/dish_anime/sheet.py                 # every anime image
    python tools/dish_anime/sheet.py --sizes 72,112  # just the small ones
    python tools/dish_anime/sheet.py --dir social/out/dishes/generated --ext png

Writes an HTML sheet and renders it to PNG with headless Chrome, so the
result can be looked at directly rather than described.

WHY THE SMALL SIZES ARE THE POINT
---------------------------------
The flat SVG set was reviewed on a 300px contact sheet, passed, and was
committed. At the sizes the recipe pages actually use - a 72px list row and
a 112px grid thumbnail - it failed completely: the staging ate the dish and
ful, koshari, sayadeya and kofta collapsed into the same beige circle.
Nothing was wrong with any individual drawing; they had been composed for a
size nobody sees them at, and the review had been done at that same size.

So 72 and 112 come first here, and 300 last. Judge the small ones. A dish
that reads at 72px reads everywhere.
"""

import argparse
import glob
import os
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DEFAULT_DIR = os.path.join("social", "out", "dishes", "anime")

# What each size stands for on the real surfaces, so a reviewer knows what
# they are being asked to judge rather than just seeing three rows.
MEANING = {72: "list row / chip", 112: "grid thumbnail", 180: "card",
           300: "hero", 600: "full"}

CHROME = [
    r"C:\Program Files\Google\Chrome\Application\chrome.exe",
    r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
    "/usr/bin/google-chrome", "/usr/bin/chromium",
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
]


def chrome():
    for c in CHROME:
        if os.path.exists(c):
            return c
    found = shutil.which("chrome") or shutil.which("google-chrome") or shutil.which("chromium")
    if found:
        return found
    raise SystemExit("no Chrome found; pass --html-only and open the sheet yourself")


def build_html(files, sizes, per_row):
    rows = []
    for size in sizes:
        imgs = "".join(
            '<figure style="width:%dpx"><img src="%s" width="%d" height="%d">'
            '<figcaption>%s</figcaption></figure>'
            % (size, p.replace(os.sep, "/"), size, size,
               os.path.splitext(os.path.basename(p))[0].replace("_", " "))
            for p in files)
        rows.append('<section><h2>%dpx &mdash; %s</h2><div class="row">%s</div></section>'
                    % (size, MEANING.get(size, ""), imgs))
    return (
        '<!doctype html><meta charset="utf-8"><style>'
        'body{background:#FAF9F5;margin:0;padding:18px;'
        'font:12px/1.3 system-ui,sans-serif;color:#333}'
        'h2{font-size:12px;font-weight:600;margin:18px 0 8px;color:#666}'
        '.row{display:flex;flex-wrap:wrap;gap:10px;align-items:flex-start;'
        'max-width:%dpx}'
        'figure{margin:0}figcaption{text-align:center;padding-top:4px;'
        'font-size:10px;color:#555;overflow:hidden;text-overflow:ellipsis;'
        'white-space:nowrap}'
        'img{border-radius:10px;display:block;object-fit:cover;background:#fff}'
        '</style>%s' % (per_row, "".join(rows)))


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--dir", default=DEFAULT_DIR, help="folder of images")
    ap.add_argument("--ext", default="jpg")
    ap.add_argument("--sizes", default="72,112,300",
                    help="px, small first; 72 and 112 are the ones that decide it")
    ap.add_argument("--only", help="comma-separated dish ids")
    ap.add_argument("--out", default=None, help="PNG path")
    ap.add_argument("--width", type=int, default=1340)
    ap.add_argument("--html-only", action="store_true")
    a = ap.parse_args()

    d = a.dir if os.path.isabs(a.dir) else os.path.join(ROOT, a.dir)
    files = sorted(glob.glob(os.path.join(d, "*.%s" % a.ext)))
    if a.only:
        want = {x.strip() for x in a.only.split(",")}
        files = [f for f in files
                 if os.path.splitext(os.path.basename(f))[0] in want]
    if not files:
        raise SystemExit("no *.%s under %s" % (a.ext, d))

    sizes = [int(x) for x in a.sizes.split(",")]
    html = build_html(files, sizes, a.width - 40)
    tmp = os.path.join(tempfile.gettempdir(), "molokheya_sheet.html")
    open(tmp, "w", encoding="utf-8").write(html)
    print("  %d images, sizes %s" % (len(files), sizes))
    if a.html_only:
        print("  %s" % tmp)
        return

    # Tall enough for every row, or Chrome crops the sheet and the small
    # sizes - the ones worth looking at - are the rows that get cut.
    per = {s: ((len(files) * (s + 10)) // (a.width - 40) + 1) * (s + 34) + 34
           for s in sizes}
    height = min(16000, sum(per.values()) + 60)
    out = a.out or os.path.join(tempfile.gettempdir(), "molokheya_sheet.png")
    subprocess.run([chrome(), "--headless=new", "--disable-gpu",
                    "--hide-scrollbars", "--screenshot=%s" % out,
                    "--window-size=%d,%d" % (a.width, height),
                    "file:///" + tmp.replace("\\", "/")],
                   capture_output=True, check=False)
    if not os.path.exists(out):
        raise SystemExit("Chrome produced no screenshot; try --html-only")
    print("  %s  (%.0f KB)" % (out, os.path.getsize(out) / 1024))
    print("\n  Judge the 72px row first. A dish that reads there reads everywhere.")


if __name__ == "__main__":
    main()
