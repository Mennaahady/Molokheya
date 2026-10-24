"""HTML for every campaign post, in the Shopfront look.

A post is a small page that loads the landing page's own home.css (the sign, awning,
stickers, board, ticket and result card) plus posts.css for what a post needs on top. It is
rendered to a PNG by render.py. Fonts, the stylesheets and the anime plates are all local
files addressed by file:// URL, so a render never touches the network and always looks the
same.

Eleven kinds of post, each built by one function below: sign, prices, board, ticket, card,
collage, dish, recipe (four slides) and statement. Every figure comes from the catalog
through figures.py and every word from posts_copy.py; this file decides only where they go.
"""

import functools
import html
import json
import os
from pathlib import Path

import paths

import brand
import build_pages as landing_pages
import figures
import plan
import posts_copy
import render_cards
import texts as landing_texts

SIZES = {"feed": (1080, 1350), "vertical": (1080, 1920), "story": (1080, 1920)}
POSTS_CSS = os.path.join(paths.HERE, "posts.css")
HOME_CSS = os.path.join(paths.LANDING, "home.css")
LOGO = os.path.join(paths.LANDING, "assets", "icon.png")      # the app's own icon, the same file the stores use
ANIME = os.path.join(paths.LANDING, "assets", "anime")
STORES_JSON = os.path.join(paths.ROOT, "tools", "landing_page", "stores.json")
TILTS = ["-4deg", "3deg", "-2deg", "3.5deg", "-3deg", "2.5deg"]
LATIN_RUNS = ("Molokheya+", "App Store", "Google Play")


def uri(path):
    return Path(path).as_uri()


def esc(text):
    return html.escape(text, quote=True)


def rich(text):
    """Escape, keep line breaks, and isolate Latin names so a trailing + or . stays put in Arabic."""
    out = esc(text).replace("\n", "<br>")
    for run in LATIN_RUNS:
        out = out.replace(run, '<bdi dir="ltr">%s</bdi>' % run)
    return out


def load_stores():
    with open(STORES_JSON, encoding="utf-8") as f:
        return json.load(f)


@functools.lru_cache(maxsize=1)
def _catalog():
    return render_cards.load()


def font_faces():
    return "".join("@font-face{font-family:'IBM Plex Sans Arabic';font-weight:%d;src:url('%s');}"
                   % (weight, uri(os.path.join(brand.FONT_DIR, name))) for weight, name in brand.FONT_FILES.items())


class Ctx:
    """What a kind builder needs: the post, language, size, dishes and its resolved text."""

    def __init__(self, post, lang, fmt, dishes, copy, slide, catalog, beat):
        self.post, self.lang, self.fmt, self.slide, self.beat = post, lang, fmt, slide, beat
        self.all_dishes, self.copy, self.catalog = dishes, copy, catalog
        self.dishes = [dishes[i] for i in post.dishes]
        self.landing = landing_texts.TEXT[lang]
        self.rtl = lang == "ar"

    def t(self, field):
        return rich(posts_copy.render_text(self.post, self.lang, field, self.all_dishes, copy=self.copy))

    def short(self, dish):
        return landing_texts.DISH_NAMES[self.lang][dish.id]

    def price(self, dish):
        return figures.price(self.lang, dish.cost)


def art(dish_id, size=""):
    return uri(os.path.join(ANIME, "%s%s.jpg" % (dish_id, size)))


def sticker(c, dish, index, tag, sub="", gold=False):
    sub_html = "<small>%s</small>" % rich(sub) if sub else ""
    return ('<figure class="sticker" style="--r:%s"><div class="pic"><img src="%s" alt=""></div>'
            '<figcaption class="tagp%s">%s%s</figcaption></figure>'
            % (TILTS[index % len(TILTS)], art(dish.id), " gold" if gold else "", rich(tag), sub_html))


def head_block(c):
    return '<h1 class="head">%s</h1>' % c.t("head")


def support_block(c):
    return '<p class="support">%s</p>' % c.t("support")


def sign_block(lang):
    if lang == "en":
        return ('<div class="signboard"><span class="big latin">Molokheya</span>'
                '<span class="small arabic" lang="ar">ملوخية</span></div>')
    return ('<div class="signboard"><span class="big arabic">ملوخية</span>'
            '<span class="small latin" lang="en" dir="ltr">Molokheya</span></div>')


# ------------------------------------------------------------------------ kinds ---

def k_sign(c):
    stickers = ""
    if c.post.id == "cd-07":
        stickers = '<div class="collage">%s</div>' % "".join(
            sticker(c, d, i, *posts_copy.sticker_text(c.lang, i, d), gold=(i == 5)) for i, d in enumerate(c.dishes))
    if c.beat == 1:
        return '<section class="stage">%s</section>' % sign_block(c.lang)
    if c.beat == 2:
        return '<section class="stage">%s%s</section>' % (sign_block(c.lang), stickers or support_block(c))
    if c.beat == 3:
        return '<section class="stage">%s%s</section>' % (head_block(c), support_block(c))
    return '<section class="stage">%s%s%s%s</section>' % (sign_block(c.lang), head_block(c), support_block(c), stickers)


def k_prices(c):
    plates = "".join(sticker(c, d, i, c.price(d), c.short(d)) for i, d in enumerate(c.dishes))
    return '<section class="stage">%s<div class="trio">%s</div>%s</section>' % (head_block(c), plates, support_block(c))


def board_html(c):
    unit = landing_texts.UNITS[c.lang]["kcal"]
    days = landing_texts.DAYS[c.lang]
    rows = "".join(
        '<li class="row"><span class="day">%s</span><img src="%s" alt=""><span class="nm"><span>%s</span><i></i></span>'
        '<span class="kc">%d %s</span><span class="pr">%d</span></li>'
        % (esc(days[i]), art(d.id, "-360"), esc(c.short(d)), d.kcal, esc(unit), d.cost) for i, d in enumerate(c.dishes))
    total = figures.price(c.lang, figures.week_total(c.dishes))
    return ('<div class="board"><div class="board-head"><b>%s</b></div><ul class="rows">%s</ul>'
            '<div class="sum"><div class="lbl">%s</div><div class="total">%s</div></div></div>'
            % (esc(c.landing["board_title"]), rows, esc(c.landing["total_label"]), esc(total)))


def k_board(c):
    return '<section class="stage">%s%s%s</section>' % (head_block(c), board_html(c), support_block(c))


def k_ticket(c):
    shared = posts_copy.SHARED
    if posts_copy.TICKET_VARIANT[c.post.id] == "list":
        lines = "".join('<li><span>%s</span><i></i><b>%s</b></li>' % (esc(a), esc(b)) for a, b in shared["list_lines"][c.lang])
        body = ('<div class="ticket single"><div class="top"><span>%s</span><span>%s</span></div>'
                '<ul class="lines">%s</ul></div>' % (esc(shared["list_title"][c.lang]), esc(shared["example"][c.lang]), lines))
    else:
        body = '<div class="steps">%s</div>' % "".join(
            '<article class="ticket"><div class="top"><span>%d</span><span>%s</span></div><h3>%s</h3><p>%s</p></article>'
            % (i, esc(label), esc(title), esc(text)) for i, (label, title, text) in enumerate(shared["steps"][c.lang], 1))
    return '<section class="stage">%s%s%s</section>' % (head_block(c), body, support_block(c))


def k_card(c):
    tx = c.landing
    p = landing_pages.profile(c.lang, posts_copy._landing_defaults())
    macros = "".join(
        '<div class="mac"><span>%s</span><div class="bar"><i style="width:%d%%;background:%s"></i></div><b>%s</b></div>'
        % (esc(tx[label]), pct, color, esc(p[key]))
        for label, pct, color, key in (("mac_protein", 25, "var(--accent-gold)", "p_gp"),
                                       ("mac_carbs", 45, "var(--cream)", "p_gc"),
                                       ("mac_fat", 30, "var(--primary-green)", "p_gf")))
    card = ('<div class="result"><div class="top"><p>%s</p><div class="kcal"><span>%s</span><small>%s</small></div></div>'
            '<ul class="calc"><li>%s<i></i><b>%s</b></li><li>%s<i></i><b>%s</b></li><li>%s<i></i><b>%s</b></li>'
            '<li>%s<i></i><b>%s</b></li></ul><div class="macros">%s</div><p class="disclaimer">%s</p></div>'
            % (esc(tx["result_intro"]), esc(p["p_kcal"]), esc(tx["unit_kcal"]),
               esc(tx["calc_rest"]), esc(p["p_rest"]), esc(tx["calc_act"]), esc(p["p_act"]),
               esc(tx["calc_adj"]), esc(p["p_adj"]), esc(tx["calc_final"]), esc(p["p_final"]), macros, esc(tx["disclaimer"])))
    return ('<section class="stage">%s%s<span class="mark ltr">Molokheya+</span>%s</section>'
            % (head_block(c), card, support_block(c)))


def k_collage(c):
    plates = "".join(sticker(c, d, i, c.short(d)) for i, d in enumerate(c.dishes))
    return '<section class="stage">%s<div class="quad">%s</div>%s</section>' % (head_block(c), plates, support_block(c))


def k_dish(c):
    dish = c.dishes[0]
    unit = landing_texts.UNITS[c.lang]["kcal"]
    return ('<section class="stage">%s<div class="solo">%s</div>%s<p class="chip">%d %s</p></section>'
            % (head_block(c), sticker(c, dish, 0, c.price(dish)), support_block(c), dish.kcal, esc(unit)))


def k_statement(c):
    mark = '<span class="mark ltr">Molokheya+</span>' if c.post.id == "lw-05" else ""
    return '<section class="stage statement">%s%s%s</section>' % (head_block(c), support_block(c), mark)


def k_recipe(c):
    meals, ing_index = c.catalog
    dish = c.dishes[0]
    meal = next(m for m in meals if m["id"] == dish.id)
    t = render_cards.L10N[c.lang]
    name = meal["name_ar"] if c.rtl else meal["name_en"]
    n = meal["nutrition_per_serving"]
    if c.slide == 0:
        minutes = meal["prep_time_min"] + meal["cook_time_min"]
        chips = "".join('<span class="chip">%s</span>' % esc(x) for x in (
            "%s %d %s" % (t["time"], minutes, t["min"]), "%s %d" % (t["serves"], meal["servings_default"]),
            t["categories"][meal["category"]]))
        return ('<section class="stage">%s<div class="solo">%s</div><h2 class="dishname">%s</h2><div class="chips">%s</div></section>'
                % (head_block(c), sticker(c, dish, 0, c.price(dish)), esc(name), chips))
    if c.slide == 1:
        items = "".join('<li><span>%s</span><i></i><b>%s</b></li>' % (
            esc(ing_index[i["ingredient_id"]]["name_ar" if c.rtl else "name_en"]), esc(render_cards.qty_text(i["quantity"], i["unit"], t)))
            for i in meal["ingredients"])
        many = " many" if len(meal["ingredients"]) > 9 else ""
        return ('<section class="stage"><h2 class="dishname">%s</h2><p class="support">%s</p><ul class="ing%s">%s</ul></section>'
                % (esc(t["ingredients"]), esc(t["for_servings"].format(n=meal["servings_default"])), many, items))
    if c.slide == 2:
        macros = "".join('<div class="mac"><span>%s</span><div class="bar"><i style="width:%d%%;background:%s"></i></div><b>%d %s</b></div>'
                         % (esc(t[key]), pct, color, round(n[field]), esc(landing_texts.UNITS[c.lang]["g"]))
                         for key, field, pct, color in (("protein", "protein_g", 25, "var(--accent-gold)"),
                                                        ("carbs", "carbs_g", 45, "var(--cream)"),
                                                        ("fat", "fat_g", 30, "var(--primary-green)")))
        chips = "".join('<span class="chip">%s</span>' % esc(x) for x in render_cards.dietary_chips(meal, t))
        return ('<section class="stage"><h2 class="dishname">%s</h2><div class="result"><div class="top"><div class="kcal"><span>%d</span>'
                '<small>%s</small></div></div><div class="macros">%s</div><p class="support">%s: %s</p></div><div class="chips">%s</div></section>'
                % (esc(t["per_serving"]), round(n["calories"]), esc(t["calories"]), macros, esc(t["cost"]), esc(c.price(dish)), chips))
    return '<section class="stage">%s<h2 class="dishname">%s</h2></section>' % (sign_block(c.lang), esc(posts_copy.SHARED["recipe_cta"][c.lang]))


def k_hero(c):
    """A different look: the plate runs edge to edge, with its price on a gold tag."""
    dish = c.dishes[0]
    return ('<section class="stage hero-post"><figure class="hero-fig"><img class="hero-img" src="%s" alt="">'
            '<figcaption class="hero-tag">%s</figcaption></figure>%s%s</section>'
            % (art(dish.id), rich(c.price(dish)), head_block(c), support_block(c)))


def k_teaser(c):
    """A feature that is coming, not here: a board with the figure (or the plus mark), the chips and the words."""
    stat = posts_copy.TEASER_STAT[c.post.id]
    big = '<span class="big latin">%s</span>' % esc(stat or "Molokheya+")
    chips = "".join('<span class="chip">%s</span>' % rich(x) for x in posts_copy.TEASER_CHIPS[c.post.id][c.lang])
    soon = '<span class="mark soon">%s</span>' % esc(posts_copy.SHARED["soon"][c.lang])
    board = "signboard teaser-board" + ("" if stat else " word")
    return ('<section class="stage">%s<div class="%s">%s</div><div class="chips">%s</div>%s%s</section>'
            % (head_block(c), board, big, chips, support_block(c), soon))


KINDS = {"sign": k_sign, "prices": k_prices, "board": k_board, "ticket": k_ticket, "card": k_card,
         "collage": k_collage, "dish": k_dish, "statement": k_statement, "recipe": k_recipe,
         "hero": k_hero, "teaser": k_teaser}
assert set(KINDS) == plan.KINDS


def footer(post, lang, stores):
    shared = posts_copy.SHARED
    if post.phase == "countdown":
        return '<p class="ask">%s</p>' % esc(shared["footer_countdown"][lang])
    badges = "".join('<span class="badge" data-store="%s">%s</span>' % (key, rich(shared["badges"][lang][key]))
                     for key in ("app_store", "play") if stores.get(key))
    if badges:
        return '<div class="badges">%s</div>' % badges
    return '<p class="ask">%s</p>' % esc(shared["footer_free"][lang])


RECIPE_BEAT_SLIDES = {1: 0, 2: 2, 3: 3}     # beat -> carousel slide (the ingredient list is too long for a video frame)


def _generic_beat(c, inner):
    """Video frames for every kind but the sign (which has its own): the head alone, then the whole
    post, then the end card with the sign and the support line."""
    if c.beat == 1:
        return '<section class="stage">%s</section>' % head_block(c)
    if c.beat == 3:
        return '<section class="stage">%s%s</section>' % (sign_block(c.lang), support_block(c))
    return inner


def build_html(post, lang, fmt, dishes, copy=None, slide=0, meals=None, beat=0, stores=None):
    """One post, language, size and slide as a complete HTML document.

    `meals` is (meals, ingredient_index) as render_cards.load() returns it; `stores` is the dict
    tools/landing_page/stores.json holds. Both default to the real files. `beat` is 0 for a normal
    post; every post has beats 1 to 3 for its video frames (a recipe's beats are its cover, its numbers and its closing card)."""
    if beat and not post.video:
        raise ValueError("%s has no video beats" % post.id)
    stores = load_stores() if stores is None else stores
    if beat and post.kind == "recipe":
        slide = RECIPE_BEAT_SLIDES[beat]        # the video shows the cover, the numbers, then the closing card
    ctx = Ctx(post, lang, fmt, dishes, copy, slide, meals or _catalog(), beat)
    inner = KINDS[post.kind](ctx)
    if beat and post.kind not in ("sign", "recipe"):
        inner = _generic_beat(ctx, inner)
    body = ('<div class="post"><div class="awning" aria-hidden="true"></div>'
            '<img class="brand-logo" src="%s" alt="" aria-hidden="true">'
            '<main class="content">%s</main><footer class="foot">%s</footer></div>'
            % (uri(LOGO), inner, footer(post, lang, stores)))
    return ('<!doctype html>\n<html lang="%s" dir="%s">\n<head>\n<meta charset="utf-8">\n<style>%s</style>\n'
            '<link rel="stylesheet" href="%s">\n<link rel="stylesheet" href="%s">\n</head>\n'
            '<body class="f-%s k-%s%s">\n%s\n</body>\n</html>\n'
            % (lang, "rtl" if lang == "ar" else "ltr", font_faces(), uri(HOME_CSS), uri(POSTS_CSS), fmt, post.kind, (" b%d" % beat) if beat else "", body))
