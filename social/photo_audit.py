#!/usr/bin/env python3
"""Which of the 95 dishes have a photograph we may actually use.

Wikimedia Commons only, and CC0 or public domain only. That restriction is the
whole point of the script. Commons is mostly CC BY-SA, which requires attribution
and, worse, can push share-alike onto whatever you put the photo into. That is a
bad thing to attach to a brand asset, so those files are reported separately and
never counted as usable.

**A hit is a candidate, not an answer.** Nothing here can tell whether the photo
is of the right dish. A search for Bessara returned a French-labelled Moroccan
split-pea purée, and Fiteer Meshaltet came back as `Egyptian-food-16.jpg`. Every
row in the report carries its Commons page URL precisely so a person who knows
the food opens it and decides. Publishing a photo of a different country's dish
would be the same failure as generating one, just with a licence attached.

    python social/photo_audit.py
    python social/photo_audit.py --limit 20      # a quick sample

Writes social/out/photo-audit.md and photo-audit.json.
"""

import argparse
import json
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
SEED = os.path.join(ROOT, "seed", "seed_data")
OUT = os.path.join(HERE, "out")

API = "https://commons.wikimedia.org/w/api.php"
# Wikimedia asks for a descriptive User-Agent and rate-limits anonymous clients
# hard. A plain urllib default agent gets 429s within a dozen requests.
UA = "Molokheya-photo-audit/1.0 (https://molokheya-landing.web.app; recipe app)"

# Licences that need no attribution and impose nothing on the work they go into.
FREE = {"cc0", "public domain", "pd", "cc pdm 1.0", "no restrictions"}

for _stream in (sys.stdout, sys.stderr):
    try:
        _stream.reconfigure(encoding="utf-8", errors="replace")
    except (AttributeError, ValueError):
        pass


def call(params, tries=4):
    """One API call, backing off on 429 rather than giving up on it."""
    url = API + "?" + urllib.parse.urlencode(params)
    for attempt in range(tries):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": UA})
            with urllib.request.urlopen(req, timeout=30) as r:
                return json.loads(r.read().decode())
        except urllib.error.HTTPError as exc:
            if exc.code == 429 and attempt < tries - 1:
                time.sleep(4 * (attempt + 1))
                continue
            raise
        except Exception:
            if attempt < tries - 1:
                time.sleep(2)
                continue
            raise
    return {}


def candidates(meal, per_term=4):
    """Files that might show this dish, from a few spellings of its name.

    Several variants because Commons indexes Egyptian dishes inconsistently:
    Ta'meya, Taameya and طعمية are three different searches, and the apostrophe
    alone is enough to return nothing.
    """
    en = meal["name_en"].split("(")[0].strip()
    terms = [en, en.replace("'", ""), meal["name_ar"]]
    seen, out = set(), []
    for term in terms:
        res = call({"action": "query", "format": "json", "list": "search",
                    "srsearch": "filetype:bitmap %s" % term,
                    "srnamespace": "6", "srlimit": per_term})
        for row in res.get("query", {}).get("search", []):
            if row["title"] not in seen:
                seen.add(row["title"])
                out.append(row["title"])
        time.sleep(0.4)
        if out:
            break
    return out


def licences(titles):
    """Licence, author and size for up to 50 files in one call."""
    info = {}
    for i in range(0, len(titles), 50):
        batch = titles[i:i + 50]
        res = call({"action": "query", "format": "json", "prop": "imageinfo",
                    "iiprop": "extmetadata|size|url", "titles": "|".join(batch),
                    "iiextmetadatafilter": "LicenseShortName|Artist"})
        for _, page in res.get("query", {}).get("pages", {}).items():
            if "imageinfo" not in page:
                continue
            ii = page["imageinfo"][0]
            md = ii.get("extmetadata", {})
            info[page["title"]] = {
                "licence": md.get("LicenseShortName", {}).get("value", "?"),
                "author": re.sub(r"<[^>]+>", "",
                                 md.get("Artist", {}).get("value", "")).strip()[:40],
                "width": ii.get("width", 0),
                "height": ii.get("height", 0),
                "page": ii.get("descriptionurl", ""),
            }
        time.sleep(1.0)
    return info


def is_free(licence):
    low = licence.lower()
    return any(tag in low for tag in FREE)


def main():
    ap = argparse.ArgumentParser(description="CC0-only photo audit for the catalogue.")
    ap.add_argument("--limit", type=int, help="only the first N dishes, for a sample")
    args = ap.parse_args()

    with open(os.path.join(SEED, "meals.json"), encoding="utf-8") as fh:
        meals = json.load(fh)
    if args.limit:
        meals = meals[:args.limit]

    found, every_title = {}, []
    for i, meal in enumerate(meals, 1):
        try:
            titles = candidates(meal)
        except Exception as exc:
            print("  %-26s error: %s" % (meal["id"], exc))
            titles = []
        found[meal["id"]] = titles
        every_title.extend(titles)
        if i % 10 == 0:
            print("  searched %d/%d" % (i, len(meals)))

    print("resolving licences for %d files" % len(set(every_title)))
    info = licences(sorted(set(every_title)))

    usable, restricted, nothing = [], [], []
    for meal in meals:
        rows = [(t, info[t]) for t in found[meal["id"]] if t in info]
        free = [(t, d) for t, d in rows if is_free(d["licence"])]
        if free:
            usable.append((meal, free))
        elif rows:
            restricted.append((meal, rows))
        else:
            nothing.append(meal)

    # ---------------------------------------------------------------- report ---
    os.makedirs(OUT, exist_ok=True)
    L = ["# Photo audit: what we may actually use", "",
         "Wikimedia Commons, **CC0 and public domain only**. Anything under",
         "CC BY-SA is listed separately and is not usable for a brand asset:",
         "attribution is awkward on a card, and share-alike can propagate to the",
         "card itself.", "",
         "**Every row below is a candidate, not an answer.** Nothing here knows",
         "whether the photo shows the right dish. A Bessara search returned a",
         "Moroccan split-pea purée. Open the link and look before using any of it.",
         "",
         "| | Dishes |", "|---|---|",
         "| Free photo available | **%d** |" % len(usable),
         "| Only under a restrictive licence | %d |" % len(restricted),
         "| Nothing found at all | %d |" % len(nothing),
         "| Total | %d |" % len(meals),
         "", "", "## Usable: CC0 or public domain", ""]
    if usable:
        L += ["| Dish | File | Licence | Size | Look at it |", "|---|---|---|---|---|"]
        for meal, free in usable:
            t, d = free[0]
            L.append("| %s | `%s` | %s | %dx%d | [open](%s) |"
                     % (meal["name_en"], t[5:], d["licence"], d["width"],
                        d["height"], d["page"]))
    else:
        L.append("Nothing.")

    L += ["", "", "## Restricted: attribution and share-alike, do not use", ""]
    if restricted:
        L += ["| Dish | File | Licence |", "|---|---|---|"]
        for meal, rows in restricted:
            t, d = rows[0]
            L.append("| %s | `%s` | %s |" % (meal["name_en"], t[5:], d["licence"]))
    else:
        L.append("None.")

    L += ["", "", "## Nothing found", "",
          ", ".join("`%s`" % m["id"] for m in nothing) or "None.", ""]

    md = os.path.join(OUT, "photo-audit.md")
    with open(md, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(L))

    with open(os.path.join(OUT, "photo-audit.json"), "w", encoding="utf-8") as fh:
        json.dump({"usable": {m["id"]: [{"file": t, **d} for t, d in f]
                              for m, f in usable},
                   "restricted": [m["id"] for m, _ in restricted],
                   "nothing": [m["id"] for m in nothing]},
                  fh, ensure_ascii=False, indent=2)

    print("\nusable (CC0/PD): %d   restricted: %d   nothing: %d   of %d"
          % (len(usable), len(restricted), len(nothing), len(meals)))
    print("report: %s" % md)


if __name__ == "__main__":
    main()
