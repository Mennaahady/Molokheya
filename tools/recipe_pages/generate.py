#!/usr/bin/env python3
"""Generate static recipe pages from the seed data.

    python tools/recipe_pages/generate.py

Writes landing/recipes/ and landing/ar/recipes/, one page per dish in each
language plus an index, and rewrites landing/sitemap.xml to match.

WHAT THESE PAGES DELIBERATELY DO NOT CONTAIN
--------------------------------------------
**The cooking method.** Ingredients, cost and nutrition are the hook; the
steps are what the app is for. Publishing all 95 methods gives away the part
of the catalogue Molokheya+ sells, and social/render_cards.py already takes
exactly this line for the same reason.

The cost: no `recipeInstructions` means these will not win a recipe rich
result, which normally wants steps. That is an accepted trade rather than an
oversight. These pages are not trying to out-rank a recipe blog on "how to
make koshari". They are trying to own a query nobody serves at all, which is
what a dish costs to cook and what is in it, and the JSON-LD carries the
ingredients and full nutrition that support exactly that.

EVERYTHING IS READ, NOT RESTATED
--------------------------------
Seed data comes from HEAD rather than the working tree: several sessions
share this checkout, and a page claiming a price no shipped build has is the
failure that matters most here.

Arabic unit names are parsed out of app/lib/widgets/format_unit.dart, with
its singular/dual/few/many forms, so a unit renamed in the app renames here
too. Copying them would have been three lines shorter and wrong by the end
of the month.

Quantities follow formatCookingQuantity: quarter-step fractions become
glyphs, but a MIXED fraction in Arabic becomes a decimal, because U+00BC to
U+00BE are bidi class ON and "1½ كوب" lays out reading "½1 كوب".
"""

import html
import json
import os
import re
import subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
LANDING = os.path.join(ROOT, "landing")
SITE = "https://molokheya-app.com"

FRACTIONS = {25: "¼", 50: "½", 75: "¾"}


def seed(name):
    out = subprocess.run(["git", "show", "HEAD:seed/seed_data/%s" % name],
                         cwd=ROOT, capture_output=True, check=True)
    return json.loads(out.stdout.decode("utf-8"))


def arabic_units():
    """Parse _arabicForms out of the app, rather than restating it here."""
    src = open(os.path.join(ROOT, "app/lib/widgets/format_unit.dart"),
               encoding="utf-8").read()
    block = re.search(r"_arabicForms = \{(.*?)\n\};", src, re.S).group(1)
    forms = {}
    for m in re.finditer(r"'([a-z]+)':\s*_ArabicUnit\('([^']+)',\s*'([^']+)',"
                         r"\s*'([^']+)',\s*'([^']+)'\)", block):
        forms[m.group(1)] = m.group(2, 3, 4, 5)
    if not forms:
        raise SystemExit("could not parse _arabicForms from format_unit.dart")
    return forms


AR_UNITS = arabic_units()
EN_UNITS = {"piece": "piece", "tbsp": "tbsp", "tsp": "tsp", "cup": "cup",
            "clove": "clove", "bunch": "bunch", "can": "can", "g": "g"}


def qty(value, rtl):
    """Mirrors formatCookingQuantity in app/lib/widgets/format_quantity.dart."""
    whole = int(value)
    glyph = FRACTIONS.get(round((value - whole) * 100))
    if glyph is None:
        return ("%g" % round(value, 2))
    if whole == 0:
        return glyph
    if rtl:
        return ("%g" % round(value, 2))   # a mixed fraction reorders under RTL
    return "%d%s" % (whole, glyph)


def unit_label(unit, quantity, rtl):
    if not rtl:
        return EN_UNITS.get(unit, unit)
    forms = AR_UNITS.get(unit)
    if not forms:
        return EN_UNITS.get(unit, unit)
    one, two, few, many = forms
    if quantity != int(quantity):
        return one           # a fraction is not a count: "نص كوب"
    n = int(quantity)
    if n == 1:
        return one
    if n == 2:
        return two
    if 3 <= n <= 10:
        return few
    return many


T = {
    "en": dict(
        lang="en", dir="ltr", root="", up="../",
        site="Molokheya", index_title="Egyptian recipes: cost, calories and ingredients",
        index_desc=("What every Egyptian dish costs to cook, with calories, protein and the "
                    "full ingredient list. %d recipes, priced per serving."),
        index_h1="Egyptian recipes, priced per serving",
        index_lede=("Nobody publishes what an Egyptian dish actually costs to make. "
                    "These pages do, for every recipe in Molokheya, with the nutrition "
                    "beside it."),
        cost="Cost per serving", egp="EGP", calories="Calories", protein="Protein",
        carbs="Carbs", fat="Fat", fibre="Fibre", ingredients="Ingredients",
        serves="Serves", time="Total time", minutes="min", per_serving="per serving",
        grams="g", method_h="Where are the steps?",
        method_p=("The method is in the app, with the quantities scaled to however many "
                  "people you are cooking for and a shopping list built from your week. "
                  "Free to start."),
        cta="Open Molokheya", back="All recipes", other="عربي",
        cats=dict(breakfast="Breakfast", mainDish="Main dishes", soupStew="Soups and stews",
                  side="Sides", dessert="Desserts"),
        vegan="Vegan", vegetarian="Vegetarian",
    ),
    "ar": dict(
        lang="ar", dir="rtl", root="ar/", up="../../",
        site="ملوخية",
        index_title="أكلات مصرية: "
                    "التكلفة والسعرات "
                    "والمكونات",
        index_desc="كل أكلة مصرية بتكلف كام، وسعراتها وبروتينها ومكوناتها بالكامل. %d وصفة، بسعر الطبق.",
        index_h1="أكلات مصرية، بسعر الطبق",
        index_lede=("محدش بينشر الأكلة المصرية بتكلف كام فعلا. الصفحات دي بتعمل كده، "
                    "لكل وصفة في ملوخية، وجنبها التغذية."),
        cost="تكلفة الطبق", egp="جنيه", calories="السعرات", protein="البروتين",
        carbs="الكربوهيدرات", fat="الدهون", fibre="الألياف", ingredients="المكونات",
        serves="بتكفي", time="الوقت الكلي", minutes="دقيقة", per_serving="للطبق",
        grams="جم", method_h="والخطوات فين؟",
        method_p=("طريقة العمل جوه التطبيق، والكميات بتتظبط على عدد الأطباق اللي هتطبخها، "
                  "وقائمة التسوق بتتعمل من أسبوعك. ابدأ مجانا."),
        cta="افتح ملوخية", back="كل الوصفات", other="English",
        cats=dict(breakfast="فطار", mainDish="أطباق رئيسية", soupStew="شوربة ويخني",
                  side="أطباق جانبية", dessert="حلويات"),
        vegan="نباتي بالكامل", vegetarian="نباتي",
    ),
}

CAT_ORDER = ["breakfast", "mainDish", "soupStew", "side", "dessert"]


def e(s):
    return html.escape(str(s), quote=True)


def head(t, title, desc, canon_path, alt_path, extra_css="recipe.css"):
    up = t["up"]
    return """<!DOCTYPE html>
<html lang="{lang}" dir="{dir}">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>{title}</title>
  <meta name="description" content="{desc}">
  <link rel="canonical" href="{site}{canon}">
  <link rel="alternate" hreflang="en" href="{site}{en_path}">
  <link rel="alternate" hreflang="ar" href="{site}{ar_path}">
  <link rel="alternate" hreflang="x-default" href="{site}{en_path}">
  <link rel="icon" type="image/png" href="{up}assets/favicon.png">
  <meta name="theme-color" content="#1E8449">
  <meta property="og:type" content="article">
  <meta property="og:site_name" content="{sitename}">
  <meta property="og:locale" content="{locale}">
  <meta property="og:url" content="{site}{canon}">
  <meta property="og:title" content="{title}">
  <meta property="og:description" content="{desc}">
  <meta property="og:image" content="{site}/assets/og-card.png">
  <script async src="https://www.googletagmanager.com/gtag/js?id=G-KWGSL5C8GG"></script>
  <script>
    window.dataLayer = window.dataLayer || [];
    function gtag(){{dataLayer.push(arguments);}}
    gtag('js', new Date());
    gtag('config', 'G-KWGSL5C8GG');
  </script>
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Sans+Arabic:wght@400;500;600;700&display=swap" rel="stylesheet">
  <link rel="stylesheet" href="{up}{css}">
""".format(lang=t["lang"], dir=t["dir"], title=e(title), desc=e(desc), site=SITE,
           canon=canon_path, en_path=alt_path["en"], ar_path=alt_path["ar"],
           up=up, sitename=e(t["site"]),
           locale="ar_EG" if t["lang"] == "ar" else "en_US",
           css=extra_css)


def recipe_jsonld(m, t, rtl):
    n = m["nutrition_per_serving"]
    total = m.get("prep_time_min", 0) + m.get("cook_time_min", 0)
    ings = []
    for r in m["ingredients"]:
        name = ING[r["ingredient_id"]]["name_ar" if rtl else "name_en"]
        ings.append("%s %s %s" % (qty(r["quantity"], rtl),
                                  unit_label(r["unit"], r["quantity"], rtl), name))
    data = {
        "@context": "https://schema.org",
        "@type": "Recipe",
        "name": m["name_ar"] if rtl else m["name_en"],
        "inLanguage": "ar-EG" if rtl else "en",
        "description": m["description_ar"] if rtl else m["description_en"],
        "recipeCategory": t["cats"].get(m["category"], m["category"]),
        "recipeCuisine": "مصري" if rtl else "Egyptian",
        "recipeYield": "%d" % m["servings_default"],
        "totalTime": "PT%dM" % total,
        "prepTime": "PT%dM" % m.get("prep_time_min", 0),
        "cookTime": "PT%dM" % m.get("cook_time_min", 0),
        "recipeIngredient": ings,
        "nutrition": {
            "@type": "NutritionInformation",
            "servingSize": "1 %s" % ("طبق" if rtl else "serving"),
            "calories": "%d kcal" % round(n["calories"]),
            "proteinContent": "%d g" % round(n["protein_g"]),
            "carbohydrateContent": "%d g" % round(n["carbs_g"]),
            "fatContent": "%d g" % round(n["fat_g"]),
            "fiberContent": "%d g" % round(n["fiber_g"]),
            "sodiumContent": "%d mg" % round(n["sodium_mg"]),
        },
    }
    tags = m.get("tags", {})
    if tags.get("is_vegan"):
        data["suitableForDiet"] = "https://schema.org/VeganDiet"
    elif tags.get("is_vegetarian"):
        data["suitableForDiet"] = "https://schema.org/VegetarianDiet"
    # No recipeInstructions: see the module docstring. Deliberate, not missing.
    return json.dumps(data, ensure_ascii=False, indent=2)


def recipe_page(m, lang):
    t = T[lang]
    rtl = lang == "ar"
    name = m["name_ar"] if rtl else m["name_en"]
    other = m["name_en"] if rtl else m["name_ar"]
    desc_src = m["description_ar"] if rtl else m["description_en"]
    n = m["nutrition_per_serving"]
    cost = round(m["cost_per_serving"]["egp"])
    total = m.get("prep_time_min", 0) + m.get("cook_time_min", 0)

    if rtl:
        title = "%s: بتكلف كام وسعراتها كام" % name
        desc = "%s بتكلف %d %s للطبق، و%d سعرة و%d %s بروتين. المكونات كاملة والتغذية." % (
            name, cost, t["egp"], round(n["calories"]), round(n["protein_g"]), t["grams"])
    else:
        title = "%s: cost per serving, calories and ingredients" % name
        desc = "%s costs %d %s a serving, with %d calories and %d%s of protein. Full ingredients and nutrition." % (
            name, cost, t["egp"], round(n["calories"]), round(n["protein_g"]), t["grams"])

    alt = {"en": "/recipes/%s.html" % m["id"], "ar": "/ar/recipes/%s.html" % m["id"]}
    out = [head(t, title, desc, alt[lang], alt)]
    out.append('  <script type="application/ld+json">\n%s\n  </script>\n</head>\n<body class="recipe">\n'
               % recipe_jsonld(m, t, rtl))

    out.append('<nav class="rnav"><a href="index.html">&larr; %s</a>'
               '<a href="%s" lang="%s" hreflang="%s">%s</a></nav>\n'
               % (e(t["back"]), "/ar/recipes/%s.html" % m["id"] if not rtl else "/recipes/%s.html" % m["id"],
                  "ar" if not rtl else "en", "ar" if not rtl else "en", e(t["other"])))

    out.append('<main class="rwrap">\n')
    out.append('  <p class="reyebrow">%s</p>\n' % e(t["cats"].get(m["category"], "")))
    out.append('  <h1>%s</h1>\n  <p class="ralt" %s>%s</p>\n'
               % (e(name), 'lang="en" dir="ltr"' if rtl else 'lang="ar" dir="rtl"', e(other)))
    out.append('  <p class="rdesc">%s</p>\n' % e(desc_src))

    out.append('  <div class="rcost"><span class="rcost-n">%d</span>'
               '<span class="rcost-u">%s %s</span></div>\n'
               % (cost, e(t["egp"]), e(t["per_serving"])))

    out.append('  <ul class="rfacts">\n')
    for label, value in ((t["serves"], "%d" % m["servings_default"]),
                         (t["time"], "%d %s" % (total, t["minutes"])),
                         (t["calories"], "%d" % round(n["calories"]))):
        out.append('    <li><span>%s</span><strong>%s</strong></li>\n' % (e(label), e(value)))
    out.append('  </ul>\n')

    out.append('  <h2>%s</h2>\n  <table class="rnut"><tbody>\n' % e(t["calories"]))
    for label, value, unit in ((t["calories"], round(n["calories"]), ""),
                               (t["protein"], round(n["protein_g"]), t["grams"]),
                               (t["carbs"], round(n["carbs_g"]), t["grams"]),
                               (t["fat"], round(n["fat_g"]), t["grams"]),
                               (t["fibre"], round(n["fiber_g"]), t["grams"])):
        out.append('    <tr><th scope="row">%s</th><td>%d%s</td></tr>\n'
                   % (e(label), value, (" " + unit) if unit else ""))
    out.append('  </tbody></table>\n')

    out.append('  <h2>%s</h2>\n  <ul class="rings">\n' % e(t["ingredients"]))
    for r in m["ingredients"]:
        ing = ING[r["ingredient_id"]]
        out.append('    <li><span class="rq">%s %s</span> %s</li>\n'
                   % (e(qty(r["quantity"], rtl)),
                      e(unit_label(r["unit"], r["quantity"], rtl)),
                      e(ing["name_ar" if rtl else "name_en"])))
    out.append('  </ul>\n')

    tags = m.get("tags", {})
    chips = []
    if tags.get("is_vegan"):
        chips.append(t["vegan"])
    elif tags.get("is_vegetarian"):
        chips.append(t["vegetarian"])
    if chips:
        out.append('  <p class="rchips">%s</p>\n'
                   % "".join('<span>%s</span>' % e(c) for c in chips))

    out.append('  <section class="rmethod">\n    <h2>%s</h2>\n    <p>%s</p>\n'
               '    <a class="btn btn-primary" href="%s/" data-cta="recipe">%s</a>\n  </section>\n'
               % (e(t["method_h"]), e(t["method_p"]),
                  ("/ar" if rtl else ""), e(t["cta"])))
    out.append('</main>\n<footer class="rfoot"><p>&copy; 2026 %s</p></footer>\n</body>\n</html>\n'
               % e(t["site"]))
    return "".join(out)


def index_page(meals, lang):
    t = T[lang]
    rtl = lang == "ar"
    alt = {"en": "/recipes/", "ar": "/ar/recipes/"}
    title = "%s | %s" % (t["index_title"], t["site"])
    desc = t["index_desc"] % len(meals)
    out = [head(t, title, desc, alt[lang], alt)]

    items = []
    for i, m in enumerate(sorted(meals, key=lambda x: x["cost_per_serving"]["egp"]), 1):
        items.append({"@type": "ListItem", "position": i,
                      "url": "%s/%srecipes/%s.html" % (SITE, t["root"], m["id"]),
                      "name": m["name_ar"] if rtl else m["name_en"]})
    out.append('  <script type="application/ld+json">\n%s\n  </script>\n</head>\n<body class="recipe">\n'
               % json.dumps({"@context": "https://schema.org", "@type": "ItemList",
                             "numberOfItems": len(items), "itemListElement": items},
                            ensure_ascii=False, indent=2))

    out.append('<nav class="rnav"><a href="%s">&larr; %s</a>'
               '<a href="%s" hreflang="%s">%s</a></nav>\n'
               % (t["up"], e(t["site"]),
                  "/ar/recipes/" if not rtl else "/recipes/",
                  "ar" if not rtl else "en", e(t["other"])))

    out.append('<main class="rwrap">\n  <h1>%s</h1>\n  <p class="rlede">%s</p>\n'
               % (e(t["index_h1"]), e(t["index_lede"])))

    by_cat = {}
    for m in meals:
        by_cat.setdefault(m["category"], []).append(m)
    for cat in CAT_ORDER:
        group = sorted(by_cat.get(cat, []), key=lambda x: x["cost_per_serving"]["egp"])
        if not group:
            continue
        out.append('  <h2>%s</h2>\n  <ul class="rlist">\n' % e(t["cats"][cat]))
        for m in group:
            n = m["nutrition_per_serving"]
            out.append('    <li><a href="%s.html"><span class="rl-name">%s</span>'
                       '<span class="rl-meta">%d %s &middot; %d %s</span></a></li>\n'
                       % (m["id"], e(m["name_ar"] if rtl else m["name_en"]),
                          round(m["cost_per_serving"]["egp"]), e(t["egp"]),
                          round(n["calories"]), e(t["calories"])))
        out.append('  </ul>\n')
    out.append('</main>\n<footer class="rfoot"><p>&copy; 2026 %s</p></footer>\n</body>\n</html>\n'
               % e(t["site"]))
    return "".join(out)


def write_sitemap(meals):
    """Rewrite the sitemap with the static pages plus every recipe pair."""
    rows = []

    def url(path, pri, freq, en, ar):
        rows.append("""  <url>
    <loc>%s%s</loc>
    <lastmod>2026-09-27</lastmod>
    <changefreq>%s</changefreq>
    <priority>%s</priority>
    <xhtml:link rel="alternate" hreflang="en" href="%s%s"/>
    <xhtml:link rel="alternate" hreflang="ar" href="%s%s"/>
    <xhtml:link rel="alternate" hreflang="x-default" href="%s%s"/>
  </url>""" % (SITE, path, freq, pri, SITE, en, SITE, ar, SITE, en))

    url("/", "1.0", "weekly", "/", "/ar/")
    url("/ar/", "1.0", "weekly", "/", "/ar/")
    url("/recipes/", "0.9", "weekly", "/recipes/", "/ar/recipes/")
    url("/ar/recipes/", "0.9", "weekly", "/recipes/", "/ar/recipes/")
    for m in sorted(meals, key=lambda x: x["id"]):
        en, ar = "/recipes/%s.html" % m["id"], "/ar/recipes/%s.html" % m["id"]
        url(en, "0.8", "monthly", en, ar)
        url(ar, "0.8", "monthly", en, ar)
    for p in ("/privacy.html", "/terms.html", "/delete-account.html"):
        ar = "/ar" + p
        url(p, "0.3", "yearly", p, ar)
        url(ar, "0.3", "yearly", p, ar)

    xml = ('<?xml version="1.0" encoding="UTF-8"?>\n'
           '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9"\n'
           '        xmlns:xhtml="http://www.w3.org/1999/xhtml">\n'
           + "\n".join(rows) + "\n</urlset>\n")
    open(os.path.join(LANDING, "sitemap.xml"), "w", encoding="utf-8",
         newline="\n").write(xml)
    return len(rows)


MEALS = [m for m in seed("meals.json")
         if m.get("cost_data_complete") and m.get("nutrition_data_complete")]
ING = {i["id"]: i for i in seed("ingredients.json")}


def main():
    for lang in ("en", "ar"):
        d = os.path.join(LANDING, T[lang]["root"], "recipes")
        os.makedirs(d, exist_ok=True)
        open(os.path.join(d, "index.html"), "w", encoding="utf-8",
             newline="\n").write(index_page(MEALS, lang))
        for m in MEALS:
            open(os.path.join(d, "%s.html" % m["id"]), "w", encoding="utf-8",
                 newline="\n").write(recipe_page(m, lang))
        print("  %s: %d pages -> landing/%srecipes/" % (lang, len(MEALS) + 1, T[lang]["root"]))
    print("  sitemap: %d URLs" % write_sitemap(MEALS))


if __name__ == "__main__":
    main()
