#!/usr/bin/env python3
"""Check every generated recipe page before any of them is deployed.

    python tools/recipe_pages/audit.py

192 pages written unattended is 192 chances for one silent mistake to ship
in both languages at once. This walks all of them and fails loudly.

The Latin-unit check is the important one. A number, a space and a Latin
unit inside Arabic reorders so the unit lands in front of its own number:
it has been found and fixed four separate times in this project, always by
a person looking at a screen rather than by anything automated. These pages
would put it on 95 more surfaces at once.
"""

import glob
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LATIN_UNIT = re.compile(r"(cup|tbsp|tsp|clove|bunch|can|piece)")
REQUIRED = ('rel="canonical"', 'hreflang="ar"', 'hreflang="en"',
            '<h1>', 'application/ld+json')


def main():
    os.chdir(ROOT)
    files = sorted(glob.glob("landing/recipes/*.html")
                   + glob.glob("landing/ar/recipes/*.html"))
    if not files:
        raise SystemExit("no generated pages found; run generate.py first")

    bad_json, missing, latin, no_method = [], [], [], []
    for path in files:
        s = open(path, encoding="utf-8").read()
        norm = path.replace(os.sep, "/")
        is_ar = "/ar/" in norm
        is_index = norm.endswith("index.html")

        for block in re.findall(r'<script type="application/ld\+json">(.*?)</script>',
                                s, re.S):
            try:
                json.loads(block)
            except Exception as ex:
                bad_json.append((norm, str(ex)[:70]))

        for tag in REQUIRED:
            if tag not in s:
                missing.append((norm, tag))

        if is_ar and not is_index:
            start = s.find('<ul class="rings">')
            body = s[start:s.find("</ul>", start)] if start != -1 else ""
            for m in re.finditer(r'<span class="rq">([^<]+)</span>', body):
                if LATIN_UNIT.search(m.group(1)):
                    latin.append((os.path.basename(norm), m.group(1).strip()))
                    break

        # The method is withheld on purpose, so every recipe page must say
        # where it is. A page that just stops after the ingredients reads
        # like it is broken rather than like it is pointing somewhere.
        if not is_index and 'class="rmethod"' not in s:
            no_method.append(norm)

    print("pages checked          : %d" % len(files))
    rows = [("invalid JSON-LD", bad_json), ("missing head elements", missing),
            ("Latin units in Arabic", latin), ("no method signpost", no_method)]
    failed = False
    for label, items in rows:
        print("%-23s: %d" % (label, len(items)))
        for x in items[:5]:
            print("      %s" % (x,))
        if items:
            failed = True
    if failed:
        sys.exit(1)
    print("\nall clear")


if __name__ == "__main__":
    main()
