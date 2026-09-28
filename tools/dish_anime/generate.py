#!/usr/bin/env python3
"""Generate the dish art as cel-shaded anime illustration, via Superdesign.

    python tools/dish_anime/generate.py --list
    python tools/dish_anime/generate.py --limit 9
    python tools/dish_anime/generate.py --only koshari,taameya
    python tools/dish_anime/generate.py --all

Writes 2K JPGs to social/out/dishes/anime/, skipping anything already there,
so a run can be stopped and resumed and never pays for the same dish twice.

WHY THIS STYLE
--------------
Four attempts at drawing this food failed before it, and all four failed on
STYLE rather than on the idea: MealMedallion and DishIllustration (deleted in
cea2b83), the procedural motifs (reverted in 72f0cee), and the flat SVG set
in f3ae3e4. The objection each time was that the art looked machine-made and
had no appetite to it.

Menna's brief on 2026-09-28 settled it: "realistic enough to recognize the
meal but anime style cartoonish". That is the whole tension, and it is why
the style block below buys the LIGHT - cel shading, saturated colour, a
specular pop on oil and sauce - while every dish block keeps the real shape,
colour and texture of each component. Stylise the lighting, never the food.

THE STAGING IS THE BRANDING
---------------------------
Top-down, white plate, thin brand-green rim, warm cream linen, light from the
upper left. It carries over unchanged from the photographs, so a photo and an
illustration of the same dish sit on the same table.

ONE GREEN, NEVER A RAMP. app_theme.dart resolves categoryBreakfast through
categoryDessert to primaryGreen, with a comment saying a five-tone scale was
tried and dropped because it read as five different greens on a phone. A ramp
has already been reintroduced here once by mistake and reverted in 03b3b55.
Desserts take the gold rim; that is a two-way split, not a per-category ramp.

Colours are read from app_theme.dart, not restated. The molokheya-food-art
skill lists primaryGreen as #1E4D2B, which is stale - the app says #1E8449
and the app is the source.

COST
----
bytedance/seedream-5.0-lite is 6 credits an image; the two Gemini models are
locked behind a plan upgrade. All 95 is 570 credits. The quote is free and is
checked before confirming, so a price change stops the run instead of
quietly spending more than expected.
"""

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "social", "out", "dishes", "anime")
sys.path.insert(0, os.path.join(ROOT, "tools", "dish_images"))

PROJECT = "dbff54ef-88e7-4986-b95b-d123e642237f"
MODEL = "bytedance/seedream-5.0-lite"
PRICE = 6
_NPX = shutil.which("npx.cmd") or shutil.which("npx")   # Windows needs the .cmd
CLI = [_NPX, "--yes", "@superdesign/cli@latest"]

# The CLI's HTTP client gives up at 30s while the image is still rendering.
# Confirmation is idempotent and the charge has already landed by then, so a
# timeout is NOT a failure: the result is collected from list-generations
# afterwards. Never re-quote after confirming - that would pay twice.
CONFIRM_TIMEOUT = 90


def brand():
    src = open(os.path.join(ROOT, "app/lib/core/theme/app_theme.dart"),
               encoding="utf-8").read()
    out = {}
    for name in ("primaryGreen", "accentGold"):
        m = re.search(r"static const Color %s = Color\(0x[fF]{2}([0-9a-fA-F]{6})\)"
                      % name, src)
        if not m:
            raise SystemExit("could not read %s from app_theme.dart" % name)
        out[name] = "#" + m.group(1).upper()
    return out


P = brand()

STYLE = (
    "Anime-style food illustration, hand-painted Japanese animation look: clean "
    "cel shading with soft gradient transitions, warm saturated colour, crisp "
    "light linework, bright specular highlights on oil and sauce, gentle rim "
    "light, a few soft wisps of steam. Stylised and cartoonish, but every "
    "ingredient keeps its real shape, colour and texture so the dish is "
    "immediately recognisable. NOT photorealistic, NOT flat vector clip art, "
    "NOT a 3D render."
)
TAIL = (" Soft light from the upper left, gentle shadow to the lower right. No "
        "text, no logos, no hands, no people, no brand packaging.")


def plating(category):
    """Dessert takes the gold rim, everything else the brand green. Two ways,
    not five - see the note at the top of this file."""
    if category == "dessert":
        word, hexcode = "warm gold", P["accentGold"]
    else:
        word, hexcode = "deep green", P["primaryGreen"]
    return ("Top-down flat-lay composition on a plain white ceramic plate with a "
            "thin %s rim (%s), on a warm cream linen tablecloth."
            % (word, hexcode))


# Dishes whose FORM or failure mode the ingredient list cannot express. Reuses
# the briefs already corrected against photographs in tools/dish_images, plus
# the corrections this style needed: koshari's lentils came back green, so they
# are now named brown twice.
import auto_prompts as A          # noqa: E402
import generate as photo_briefs   # noqa: E402

HAND = {
    "koshari":
        "Egyptian koshari served in a DEEP ROUND BOWL, not heaped on a flat "
        "plate, showing DISTINCT LAYERS: white "
        "rice and small dark BROWN lentils at the base (brown lentils, not green "
        "peas), a layer of ivory elbow macaroni, pale gold whole chickpeas, "
        "part-covered by a glossy brick-red tomato sauce LADLED OVER the top so "
        "it runs down between the layers, never sitting as a flat pool. Topped "
        "with a generous heaped pile of deep amber, tightly-curled crispy fried "
        "onions - the fried onion is the dish's signature and must be clearly "
        "visible, crisp and separate, never soft or stirred in. The strata must "
        "stay readable against the inside wall of the bowl where the sauce has "
        "not covered them.",
    "molokhia_chicken":
        "Egyptian molokheya: a bowl of SMOOTH, THICK, DEEP DARK GREEN soup of "
        "finely chopped jute mallow leaves, uniformly green and slightly "
        "viscous, almost velvety, like a thick puree. NOT a chunky vegetable "
        "stew, NOT a clear broth, no visible vegetable chunks. Fried garlic and "
        "ground coriander on the surface as small dark flecks. Beside it a small "
        "bowl of plain white rice and pieces of boiled chicken on their own "
        "plate, never mixed into the green.",
    "ful_medames":
        "Egyptian ful medames served as a thick dip, not a soup: a shallow wide "
        "dish of SPLIT DRIED FAVA BEANS, brown-skinned and oval, NOT white "
        "cannellini and NOT chickpeas, coarsely mashed into a dense spreadable "
        "paste with some beans left whole, the surface spread flat and dimpled "
        "into a shallow well holding a pool of olive oil. Thick enough to hold "
        "the dimple, NO broth and nothing to ladle. Scattered with chopped "
        "parsley, diced red tomato and cumin. NO fried onions - that belongs on "
        "koshari. Torn baladi bread and a lemon wedge beside it.",
    "taameya":
        "Egyptian ta'meya, the fava bean falafel: thick domed rounds closer to a "
        "puck than a flat disc, craggy fried crust in deep golden brown and "
        "never near-black, coated in sesame seeds. Two broken open showing a "
        "soft airy VIVID BRIGHT GREEN interior flecked with parsley, dill and "
        "coriander. It is fava bean ta'meya, NOT chickpea falafel - the inside "
        "must be bright green, never beige. A small bowl of tahini and sliced "
        "tomato alongside.",
    "hawawshi":
        "Egyptian hawawshi: spiced minced beef with onion, green pepper and "
        "parsley baked INSIDE a round baladi bread loaf, so it is a STUFFED "
        "BREAD, not meat on a plate. The bread is crisp and blistered with dark "
        "charred patches. Cut into four separated wedges so the cross-section "
        "shows the dark layer of mince pressed between two layers of bread. The "
        "meat is inside the bread, never loose alongside it. Pickles and a green "
        "chilli on the side.",
    "mahshi_wara2_enab":
        "Egyptian mahshi wara2 enab: MANY VERY THIN, TIGHTLY ROLLED dark green "
        "vine leaf cigars, each no thicker than a finger, packed side by side in "
        "neat concentric rows filling a wide shallow dish, glossy with olive oil "
        "and lemon. Thin and tightly wound, NOT fat loose parcels and NOT "
        "swimming in sauce. Lemon slices tucked between them.",
    "mahshi_kromb":
        "Egyptian mahshi kromb: MANY SMALL TIGHT ROLLS of pale green cabbage "
        "leaf, each about the size of a finger, wrapped around a rice and minced "
        "beef filling and packed closely in rows filling a wide shallow pot, "
        "dozens of them, glossy from the light tomato broth. Many small "
        "individual rolls, NOT one large leaf draped over a pile of filling.",
    "bamia_lahma":
        "Egyptian bamia: many SMALL whole okra pods with stem ends trimmed to a "
        "neat cone, each like a little green torpedo, staying distinctly GREEN "
        "and glossy, half-submerged in a loose brothy orange-red tomato and "
        "garlic sauce with tender braised beef chunks. The green pods against "
        "the red sauce is the contrast the dish reads on, so the pods stay whole "
        "and firm, never mushy. Chopped coriander over the top.",
    "fattah":
        "Egyptian fattah: white rice with crisp toasted baladi bread shards "
        "around the edge, a red garlic-and-vinegar tomato sauce poured over the "
        "centre, and glossy braised beef chunks on top, scattered with fried "
        "garlic and parsley. The bread shards stay visibly crisp and separate, "
        "never soggy.",
    "kofta_meshwiya":
        "Egyptian grilled kofta: long fingers of spiced minced beef and lamb "
        "moulded onto flat metal skewers, char-grilled with dark sear marks, "
        "laid in a row over a bed of white rice, with one skewer of grilled "
        "onion and green pepper. Chopped parsley-and-onion salad, a lemon wedge "
        "and baladi bread alongside.",
    "sayadeya":
        "Egyptian sayadeya: a bed of CARAMEL-BROWN rice deeply coloured by fried "
        "onion and fish stock, never white rice, with two whole pan-fried white "
        "fish on top, skin crisp and golden, scattered with more fried onion and "
        "toasted pine nuts. A lemon wedge and a small bowl of tahini sauce.",
    "macarona_bechamel":
        "Egyptian macarona bechamel: a baked pasta tray cut into a square "
        "portion so the CROSS-SECTION is visible, showing three clear layers - "
        "penne at the base, a dark spiced minced beef layer through the middle, "
        "and a thick pale golden bechamel top baked to a blistered brown crust. "
        "The layers must be visible in the cut face, not a uniform white "
        "casserole.",
    "shorbet_ads":
        "Egyptian lentil soup: a deep bowl of SMOOTH, THICK, GOLDEN-ORANGE "
        "pureed red lentil soup, velvety and uniform, with a swirl of cumin oil "
        "and toasted cumin on the surface. NOT a broth with whole lentils "
        "floating in it. A lemon wedge, fried bread croutons and a spoon.",
    "om_ali":
        "Egyptian om ali: a bread-and-pastry milk pudding baked in a shallow "
        "dish. The surface is TORN PUFF PASTRY that has risen into uneven peaks "
        "and ridges with deep shadow between them - deliberately craggy and "
        "three-dimensional, never a flat smooth disc. The raised edges are "
        "blistered and caramelised to a warm golden brown while the hollows stay "
        "pale and milk-soaked. Cream bubbles up between the pieces. Generously "
        "studded with flaked almonds, whole pistachios, raisins and coconut "
        "sitting proud on the surface, not sunk into it. One corner scooped out "
        "to show the soft soaked pastry layers underneath.",
    "basbousa":
        "Egyptian basbousa: a golden semolina cake soaked in sugar syrup, cut "
        "into diamond pieces in a round tray, each diamond topped with a single "
        "blanched almond, the surface glossy with syrup and evenly pale gold, "
        "never dry.",
    "kunafa_bel_ashta":
        "Egyptian kunafa: fine shredded golden-brown pastry threads baked crisp "
        "over a thick pale cream filling, cut into a wedge so the cream layer "
        "shows between the pastry, soaked in syrup and scattered with crushed "
        "pistachios. The threads must read as distinct fine strands, not a solid "
        "crust.",
}

# Order to spend a limited budget in: the dishes carrying the most traffic and
# the most recognition first, so a partial run is still a usable set.
PRIORITY = ["om_ali", "koshari", "molokhia_chicken", "ful_medames", "taameya", "hawawshi",
            "mahshi_wara2_enab", "bamia_lahma", "fattah", "kofta_meshwiya",
            "basbousa", "shorbet_ads", "sayadeya", "mahshi_kromb",
            "macarona_bechamel", "kunafa_bel_ashta"]


def prompt_for(meal):
    brief = HAND.get(meal["id"])
    if not brief:
        # Assembled from the dish's own ingredients, the same second-best the
        # photo pipeline used. Weaker than a hand brief and should be reviewed.
        brief = A.build(meal).split(" Photorealistic")[0].split(" Served in")[0]
        brief = brief.strip()
    return brief + " " + plating(meal["category"]) + " " + STYLE + TAIL


def run(args, timeout=180):
    try:
        p = subprocess.run(CLI + args, capture_output=True, text=True,
                           timeout=timeout, shell=False)
        return (p.stdout or "") + (p.stderr or "")
    except subprocess.TimeoutExpired:
        return "<<TIMEOUT>>"


def urls_by_id():
    out = run(["list-generations", "--project-id", PROJECT, "--full"], timeout=180)
    found = {}
    for line in out.splitlines():
        m = re.search(r"([0-9a-f-]{36})", line)
        u = re.search(r"(https://\S+?\.jpg)", line)
        if m and u:
            found[m.group(1)] = u.group(1)
    return found


def ordered(meals):
    dupes = sorted({d for d in PRIORITY if PRIORITY.count(d) > 1})
    if dupes:
        raise SystemExit("PRIORITY lists these twice, which silently moves them "
                         "to the BACK of the queue: %s" % ", ".join(dupes))
    ghosts = sorted(set(PRIORITY) - {m["id"] for m in A.MEALS})
    if ghosts:
        raise SystemExit("PRIORITY ids not in the seed: %s" % ", ".join(ghosts))
    rank = {d: i for i, d in enumerate(PRIORITY)}
    return sorted(meals, key=lambda m: (rank.get(m["id"], 999), m["id"]))


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--only", help="comma-separated meal ids")
    ap.add_argument("--limit", type=int, help="stop after N new images")
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--redo", help="comma-separated ids to regenerate even if present")
    ap.add_argument("--list", action="store_true", help="print what a run would do")
    a = ap.parse_args()

    meals = ordered(A.MEALS)
    if a.only:
        want = {x.strip() for x in a.only.split(",")}
        meals = [m for m in meals if m["id"] in want]
        missing = want - {m["id"] for m in meals}
        if missing:
            raise SystemExit("unknown meal ids: %s" % ", ".join(sorted(missing)))
    elif not (a.all or a.limit or a.list):
        raise SystemExit("pass --all, --limit N, --only <ids> or --list")

    os.makedirs(OUT, exist_ok=True)
    redo = {x.strip() for x in a.redo.split(",")} if a.redo else set()
    unknown = redo - {m["id"] for m in A.MEALS}
    if unknown:
        raise SystemExit("unknown --redo ids: %s" % ", ".join(sorted(unknown)))
    todo = [m for m in meals
            if m["id"] in redo
            or not os.path.exists(os.path.join(OUT, "%s.jpg" % m["id"]))]

    if a.list:
        print("%d dishes, %d already done, %d to go (%d credits)"
              % (len(meals), len(meals) - len(todo), len(todo), len(todo) * PRICE))
        for m in todo[:a.limit or len(todo)]:
            kind = "hand" if m["id"] in HAND else "assembled"
            print("  %-26s %-9s %s" % (m["id"], kind, m["category"]))
        return

    made, pending = 0, {}
    for m in todo:
        if a.limit and made >= a.limit:
            break
        out = run(["generate-image", "--project-id", PROJECT, "--model", MODEL,
                   "--prompt", prompt_for(m)])
        q = re.search(r"quote:\s*([0-9a-f-]{36})", out)
        c = re.search(r"credits:\s*(\d+)", out)
        b = re.search(r"balance:\s*(\d+)", out)
        if not q or not c:
            print("  %-26s QUOTE FAILED %s" % (m["id"], out.strip()[:90]))
            break
        if int(c.group(1)) != PRICE:
            print("  %-26s STOPPED: quoted %s credits, expected %d"
                  % (m["id"], c.group(1), PRICE))
            break
        if b and int(b.group(1)) < PRICE:
            print("  %-26s STOPPED: balance %s, not enough" % (m["id"], b.group(1)))
            break
        conf = run(["confirm-generation", q.group(1), "--credits", str(PRICE)],
                   timeout=CONFIRM_TIMEOUT)
        pending[q.group(1)] = m["id"]
        made += 1
        print("  %-26s %s  %s" % (m["id"], q.group(1)[:8],
                                  "sent" if "<<TIMEOUT>>" in conf else "ok"))
        sys.stdout.flush()

    if not pending:
        print("nothing to do")
        return

    # Collect once at the end: a confirm that timed out is still rendering.
    print("\ncollecting %d..." % len(pending))
    for attempt in range(8):
        found = urls_by_id()
        left = {k: v for k, v in pending.items() if k not in found}
        for gid, dish in list(pending.items()):
            if gid in found:
                path = os.path.join(OUT, "%s.jpg" % dish)
                if not os.path.exists(path) or dish in redo:
                    subprocess.run(["curl", "-sS", "-o", path, found[gid]],
                                   check=False)
                    print("  %-26s %.0f KB" % (dish, os.path.getsize(path) / 1024))
        if not left:
            break
        time.sleep(20)
    have = len([f for f in os.listdir(OUT) if f.endswith(".jpg")])
    print("\n%d of %d dishes now have anime art -> %s" % (have, len(A.MEALS), OUT))


if __name__ == "__main__":
    main()
