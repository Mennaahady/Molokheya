#!/usr/bin/env python3
"""Build landing/index.html and landing/ar/index.html from one template.

    python tools/landing_page/build_pages.py

Both pages come from page.html and the tables in texts.py, the way the recipe
pages come from tools/recipe_pages/generate.py, so the English and Arabic
homepages cannot drift apart in structure. The first paint is complete without
JavaScript: the default profile card and the five-dish board are rendered here
from landing/calc.js (through Node), so what a visitor sees before the widget
loads is exactly what the widget would have drawn.

Run build_data.py and build_images.py first if the catalog or the art changed.
"""

import argparse
import hashlib
import html
import json
import math
import os
import re
import subprocess

import texts

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
LANDING = os.path.join(ROOT, "landing")
SITE = "https://molokheya-app.com"
LRI, PDI = "⁦", "⁩"   # isolate a signed number so a leading "+" cannot hop in right-to-left text

# Placeholders in page.html that are built here rather than looked up in texts.TEXT.
GENERATED = [
    "lang", "dir_attr", "base", "canonical", "rtl_css", "json_ld", "nav_lang_href",
    "hero_badges", "close_badges", "stickers", "ticker",
    "p_kcal", "p_rest", "p_act", "p_adj", "p_final", "p_gp", "p_gc", "p_gf",
    "chips_allergy", "chips_diet", "b_count", "b_rows", "b_avg", "b_total", "b_fit", "tray_tiles",
    "tickets", "phones", "nav_open_item",
    "css_href", "data_src", "calc_src", "text_src", "planner_src", "app_src",
]
SCREENS = ("plan", "list", "recipe")   # landing/assets/screens/<name>.jpg, the real phone screenshots
ALLERGY_ORDER = ["lactose", "milk", "gluten", "wheat", "egg", "peanuts", "tree_nuts", "sesame", "soy", "fish", "shellfish"]
DIET_ORDER = ["vegetarian", "vegan", "no_red", "no_poultry"]
PAGE = {
    "en": {"canonical": SITE + "/", "base": "", "href": "ar/", "path": os.path.join(LANDING, "index.html")},
    "ar": {"canonical": SITE + "/ar/", "base": "../", "href": "../", "path": os.path.join(LANDING, "ar", "index.html")},
}


def render(template, values):
    return re.sub(r"\{\{(\w+)\}\}", lambda m: values[m.group(1)], template)


def esc(s):
    return html.escape(s, quote=True)


def js_round(x):
    return math.floor(x + 0.5)


def num(x):
    return "{:,}".format(js_round(x))


def load_defaults():
    out = subprocess.run(["node", os.path.join(HERE, "render_defaults.js")],
                         capture_output=True, check=True, cwd=ROOT)
    return json.loads(out.stdout.decode("utf-8"))


def load_dishes():
    src = open(os.path.join(LANDING, "assets", "planner-data.js"), encoding="utf-8").read()
    return json.loads(src[src.index("["):src.rindex("]") + 1])


def versioned(rel):
    """rel plus ?v=<hash of the file>: a returning visitor never pairs the new HTML with a cached old stylesheet or script."""
    with open(os.path.join(LANDING, rel), "rb") as f:
        return "%s?v=%s" % (os.path.basename(rel), hashlib.md5(f.read()).hexdigest()[:8])


def nav_open(lang, stores):
    if not stores.get("web"):
        return ""
    return '<li><a class="pill open" href="%s" data-cta="nav">%s</a></li>' % (esc(stores["web"]), texts.BADGES[lang]["web"])


def badges(lang, stores):
    parts = []
    if stores.get("app_store"):
        parts.append('<a class="btn" href="%s" data-cta="app-store">%s</a>'
                     % (esc(stores["app_store"]), texts.BADGES[lang]["app_store"]))
    if stores.get("play"):
        parts.append('<a class="btn alt" href="%s" data-cta="play-store">%s</a>'
                     % (esc(stores["play"]), texts.BADGES[lang]["play"]))
    return "".join(parts)


def stickers(lang, base):
    out = []
    for i, s in enumerate(texts.STICKERS[lang]):
        small = '<small class="ltr">%s</small>' if s["sub"] == "Molokheya+" else "<small>%s</small>"
        out.append(
            '      <figure class="sticker" style="--r:%s;--i:%d"><div class="pic">'
            '<img src="%sassets/anime/%s.jpg" alt="%s" width="720" height="720"%s></div>'
            '<figcaption class="tagp%s">%s%s</figcaption></figure>'
            % (s["r"], i, base, s["id"], esc(s["alt"]), "" if i < 3 else ' loading="lazy"',
               " gold" if s.get("plus") else "", esc(s["tag"]), small % esc(s["sub"])))
    return "\n".join(out)


def ticker(lang):
    items = texts.TICKER[lang]
    return "\n".join(["      " + "".join("<span>%s</span>" % t for t in items),
                      "      " + "".join('<span class="dup" aria-hidden="true">%s</span>' % t for t in items)])


def tickets(lang):
    out = []
    for t in texts.TICKETS[lang]:
        ex = "".join("<span>%s <b>%s</b></span>" % (esc(a), esc(b)) for a, b in t["ex"])
        out.append(
            '      <article class="ticket">\n        <div class="top"><span>%s</span><span>%s</span></div>\n'
            '        <h3>%s</h3>\n        <p>%s</p>\n        <div class="ex">%s</div>\n      </article>'
            % (esc(t["a"]), esc(t["b"]), esc(t["h"]), esc(t["p"]), ex))
    return "\n".join(out)


def real_screens(landing_dir):
    """True only when all three real phone screenshots exist; a partial set keeps the mock screens."""
    return all(os.path.exists(os.path.join(landing_dir, "assets", "screens", n + ".jpg")) for n in SCREENS)


def phones(lang, base, real=False):
    out = []
    for p in texts.PHONES[lang]:
        if real:
            out.append('        <div>\n          <div class="phone"><img class="shot" src="%sassets/screens/%s.jpg" alt="%s" loading="lazy"></div>\n'
                       '          <p class="slot">%s</p>\n        </div>' % (base, p["shot"], esc(p["bar"]), esc(p["slot"])))
            continue
        lines = "".join('<div class="ln"><span>%s</span><span>%s</span></div>' % (esc(a), esc(b)) for a, b in p["lines"])
        out.append(
            '        <div>\n          <div class="phone"><div class="screen">\n'
            '            <div class="bar">%s</div>\n            <img src="%sassets/anime/%s.jpg" alt="" loading="lazy">\n'
            '            <div class="in"><h4>%s</h4><span class="chip">%s</span>%s</div>\n'
            '          </div></div>\n          <p class="slot">%s</p>\n        </div>'
            % (esc(p["bar"]), base, p["img"], esc(p["h"]), esc(p["chip"]), lines, esc(p["slot"])))
    return "\n".join(out)


def chips(keys, labels):
    return "".join('<button type="button" class="pchip" data-key="%s" aria-pressed="false">%s</button>'
                   % (k, esc(labels[k])) for k in keys)


def board(lang, base, dishes, defaults):
    by_id = {d["id"]: d for d in dishes}
    names, days, unit = texts.DISH_NAMES[lang], texts.DAYS[lang], texts.UNITS[lang]["kcal"]
    picked = defaults["picked"]
    rows = "\n".join(
        '            <li class="row"><span class="day">%s</span><img src="%sassets/anime/%s-360.jpg" alt="" width="38" height="38">'
        '<span class="nm"><span>%s</span><i></i></span><span class="kc">%d %s</span><span class="pr">%d</span></li>'
        % (esc(days[i]), base, d, esc(names[d]), by_id[d]["kcal"], unit, by_id[d]["cost"])
        for i, d in enumerate(picked))
    tiles = "\n".join(
        '            <button type="button" class="tile" data-id="%s" aria-pressed="%s">'
        '<img src="%sassets/anime/%s-360.jpg" alt="" width="360" height="360" loading="lazy">'
        '<span class="cap"><span>%s</span><b>%d</b></span><span class="why" hidden></span></button>'
        % (d["id"], "true" if d["id"] in picked else "false", base, d["id"], esc(names[d["id"]]), d["cost"])
        for d in dishes)
    b = defaults["board"]
    return {
        "b_count": texts.count(lang, b["count"]),
        "b_rows": rows,
        "b_avg": texts.avg_line(lang, "%.1f" % b["avgEgp"]),
        "b_total": str(b["totalEgp"]),
        "b_fit": texts.fit_line(lang, num(b["dinnerKcal"]), num(b["avgKcal"])),
        "tray_tiles": tiles,
    }


def profile(lang, defaults):
    t, u = defaults["target"], texts.UNITS[lang]
    sign = "+" if t["adj"] >= 0 else ""
    return {
        "p_kcal": num(t["final"]),
        "p_rest": "%s %s" % (num(t["rmr"]), u["kcal"]),
        "p_act": "%s %s" % (num(t["tdee"]), u["kcal"]),
        "p_adj": "%s%s%d%s %s" % (LRI, sign, t["adj"], PDI, u["kcal"]),
        "p_final": "%s %s" % (num(t["final"]), u["kcal"]),
        "p_gp": "%s %s" % (num(t["proteinG"]), u["g"]),
        "p_gc": "%s %s" % (num(t["carbsG"]), u["g"]),
        "p_gf": "%s %s" % (num(t["fatG"]), u["g"]),
    }


def json_ld(lang, stores):
    installs = [u for u in (stores.get("play"), stores.get("app_store")) if u]
    install = {} if not installs else {"installUrl": installs[0] if len(installs) == 1 else installs}
    if lang == "ar":
        node = {
            "@context": "https://schema.org", "@type": "WebApplication",
            "name": "ملوخية", "alternateName": "Molokheya", "url": SITE + "/ar/", "inLanguage": "ar-EG",
            "applicationCategory": "LifestyleApplication", "operatingSystem": "Android, iOS, Web",
            "description": "تطبيق مصري لتخطيط الأكل: وصفات مصرية حقيقية، خطة أسبوعية، قائمة تسوق بتتعمل لوحدها، وتكلفة كل طبق.",
            "offers": {"@type": "Offer", "price": "0", "priceCurrency": "EGP",
                       "description": "ابدأ مجانا. ملوخية+ اشتراك اختياري مدفوع."},
        }
        node.update(install)
        return json.dumps(node, ensure_ascii=False, indent=2)
    app = {
        "@type": "WebApplication", "@id": SITE + "/#app", "name": "Molokheya", "alternateName": "ملوخية",
        "url": SITE + "/", "applicationCategory": "LifestyleApplication", "applicationSubCategory": "Meal planning",
        "operatingSystem": "Web, Android, iOS", "browserRequirements": "Requires JavaScript.",
        "inLanguage": ["en", "ar-EG"],
        "description": "Plan your week around real Egyptian recipes. Weekly meal plans, automatic shopping lists, nutrition and cost estimates. Free to start and bilingual.",
        "image": SITE + "/assets/og-card.png",
        "featureList": [
            "Curated catalog of real Egyptian home recipes", "Weekly meal plans",
            "Shopping lists generated from your plan, scaled to your servings",
            "Personalized calorie and macro targets", "Cost estimates and budget-aware meal search",
            "Arabic and English"],
        "offers": {"@type": "Offer", "name": "Molokheya", "price": "0", "priceCurrency": "EGP",
                   "availability": "https://schema.org/InStock",
                   "description": "Free to start. Molokheya+ is an optional paid upgrade."},
        "publisher": {"@id": SITE + "/#org"},
    }
    app.update(install)
    graph = [
        {"@type": "Organization", "@id": SITE + "/#org", "name": "Molokheya", "alternateName": "ملوخية",
         "url": SITE + "/",
         "logo": {"@type": "ImageObject", "url": SITE + "/assets/icon.png", "width": 512, "height": 512}},
        {"@type": "WebSite", "@id": SITE + "/#website", "url": SITE + "/", "name": "Molokheya",
         "inLanguage": ["en", "ar-EG"], "publisher": {"@id": SITE + "/#org"}},
        app,
    ]
    return json.dumps({"@context": "https://schema.org", "@graph": graph}, ensure_ascii=False, indent=2)


def check_launch(stores, landing_dir=LANDING):
    """What still blocks launch day: a store badge without a live listing, or missing real screenshots.

    A dead store link costs more trust than no link, so a badge ships only when its listing is live."""
    problems = []
    for key, label in (("app_store", "App Store"), ("play", "Google Play")):
        if not stores.get(key):
            problems.append("stores.json: %s has no URL (%s listing not live yet)" % (key, label))
    for name in SCREENS:
        path = os.path.join("assets", "screens", name + ".jpg")
        if not os.path.exists(os.path.join(landing_dir, path)):
            problems.append("landing/%s is missing (real phone screenshot for the %s frame)" % (path.replace(os.sep, "/"), name))
    return problems


def build(lang, stores, defaults, landing_dir=LANDING):
    page = PAGE[lang]
    values = dict(texts.TEXT[lang])
    values.update({
        "lang": lang,
        "dir_attr": ' dir="rtl"' if lang == "ar" else "",
        "base": page["base"],
        "canonical": page["canonical"],
        "rtl_css": '\n  <link rel="stylesheet" href="%s">' % versioned(os.path.join("ar", "rtl.css")) if lang == "ar" else "",
        "css_href": page["base"] + versioned("home.css"),
        "data_src": page["base"] + "assets/" + versioned(os.path.join("assets", "planner-data.js")),
        "calc_src": page["base"] + versioned("calc.js"),
        "text_src": page["base"] + versioned("planner-text-%s.js" % lang),
        "planner_src": page["base"] + versioned("planner.js"),
        "app_src": page["base"] + versioned("app.js"),
        "nav_open_item": nav_open(lang, stores),
        "json_ld": json_ld(lang, stores),
        "nav_lang_href": page["href"],
        "hero_badges": badges(lang, stores),
        "close_badges": badges(lang, stores),
        "stickers": stickers(lang, page["base"]),
        "ticker": ticker(lang),
        "chips_allergy": chips(ALLERGY_ORDER, texts.ALLERGY_LABELS[lang]),
        "chips_diet": chips(DIET_ORDER, texts.DIET_LABELS[lang]),
        "tickets": tickets(lang),
        "phones": phones(lang, page["base"], real_screens(landing_dir)),
    })
    values.update(profile(lang, defaults))
    values.update(board(lang, page["base"], load_dishes(), defaults))
    if not real_screens(landing_dir):
        values["app_p"] = texts.APP_P_MOCK[lang]      # a drawing is never captioned as screens from the app
    template = open(os.path.join(HERE, "page.html"), encoding="utf-8").read()
    return render(template, values)


def main(argv=None):
    parser = argparse.ArgumentParser(description="Build the landing pages.")
    parser.add_argument("--launch", action="store_true",
                        help="refuse to build until both store URLs and the real screenshots exist")
    args = parser.parse_args(argv)
    with open(os.path.join(HERE, "stores.json"), encoding="utf-8") as f:
        stores = json.load(f)
    if args.launch:
        problems = check_launch(stores)
        if problems:
            print("Not ready to launch:\n  - " + "\n  - ".join(problems))
            return 1
    defaults = load_defaults()
    for lang in ("en", "ar"):
        with open(PAGE[lang]["path"], "w", encoding="utf-8", newline="\n") as f:
            f.write(build(lang, stores, defaults))
        print("%s -> %s" % (lang, os.path.relpath(PAGE[lang]["path"], ROOT)))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
