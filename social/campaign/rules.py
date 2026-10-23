"""The rules every campaign post must pass before anything is rendered.

A post on the brand account can't be taken back once someone has screenshotted it, so
the checks are tests rather than a style guide: each problem is a sentence naming the
post, the language and the rule, and an empty list means the campaign is clean.

    python social/campaign/cli.py check
"""

import functools
import re

import paths  # noqa: F401

import captions
import figures
import plan
import posts_copy
import render_cards

DRAWN = ("head", "support")             # painted onto the image, so held to the strictest rules
FIELDS = ("head", "support", "caption", "tags")
LANGS = ("en", "ar")
EM_DASH = "—"
DIACRITICS = re.compile("[ً-ٰٟ]")
CAPTION_LIMIT = 600
MAX_HEAD_LINES = 3
# The rotation deals out taameya, ful, om ali and basbousa as well as dinners, so no post may
# call what it shows "dinner" ("Taameya is not dinner"), nor lunch (الغدا, غدا, which also reads as "tomorrow").
DINNER = {"en": re.compile(r"\bdinners?\b", re.I), "ar": re.compile(r"عشاء|عشا(?!ن)|غدا")}


@functools.lru_cache(maxsize=1)
def _font_cmap():
    """Codepoints present in every weight of IBM Plex Sans Arabic, as the recipe cards' check does.

    The posts are shaped by the browser, which uses the font's own shaping tables, so the base
    characters are what has to be present; a glyph missing from one weight would only show on
    the one slide that uses it."""
    from fontTools.ttLib import TTFont
    import brand
    return set.intersection(*(set(TTFont(p).getBestCmap()) for p in brand.font_paths()))


def _caption(post, lang, dishes, copy, stores=None):
    """The caption as it will be posted. Recipe posts use the carousel caption builder."""
    if post.kind == "recipe":
        body, tags = posts_copy.recipe_caption(post, lang, stores)
        return body + "\n\n" + tags
    return posts_copy.render_text(post, lang, "caption", dishes, copy=copy, stores=stores)


def check_copy(campaign, dishes, copy=None, stores=None):
    copy = copy or posts_copy.COPY
    problems = []
    stores = posts_copy.load_stores() if stores is None else stores
    cmap = _font_cmap()
    for post in campaign.posts:
        for lang in LANGS:
            where = "%s %s" % (post.id, lang)
            entry = copy.get(post.id, {}).get(lang)
            if entry is None:
                problems.append("%s: missing copy for this language" % where)
                continue
            needed = ("head", "support", "tags") + (() if post.kind == "recipe" else ("caption",))
            for field in needed:
                if field not in entry:
                    problems.append("%s: missing field %s" % (where, field))
            text = {}
            for field in FIELDS:
                if field == "caption" and post.kind == "recipe":
                    text[field] = _caption(post, lang, dishes, copy, stores)
                elif field in entry:
                    try:
                        text[field] = posts_copy.render_text(post, lang, field, dishes, copy=copy, stores=stores)
                    except (KeyError, IndexError) as error:
                        problems.append("%s: %s has an unresolved placeholder (%s)" % (where, field, error))
            for field, value in text.items():
                if EM_DASH in value:
                    problems.append("%s: %s has an em dash" % (where, field))
                if re.search(r"[{}]", value):
                    problems.append("%s: %s has an unresolved placeholder" % (where, field))
            for field in DRAWN:
                value = text.get(field, "")
                if DIACRITICS.search(value):
                    problems.append("%s: %s has Arabic diacritics, which collide with letters at display size" % (where, field))
                gaps = sorted({c for c in value if not c.isspace() and ord(c) not in cmap})
                if gaps:
                    problems.append("%s: %s has glyphs IBM Plex Sans Arabic lacks: %s" % (where, field, " ".join(gaps)))
                if len(value.split("\n")) > MAX_HEAD_LINES:
                    problems.append("%s: %s runs over %d lines" % (where, field, MAX_HEAD_LINES))
            for field, value in text.items():
                if DINNER[lang].search(value):
                    problems.append("%s: %s says dinner, but the dishes include breakfast and dessert; say meal" % (where, field))
            if lang == "en":
                for field, value in text.items():
                    for m in re.finditer(r"\bfree\b", value, re.I):
                        if value[m.start():m.start() + 13].lower() != "free to start":
                            problems.append("%s: %s says \"free\"; the house rule is \"free to start\"" % (where, field))
            everything = " ".join(text.values()).lower()
            for claim in posts_copy.INSTALL_CLAIMS[lang]:
                if claim in everything:
                    problems.append("%s: claims there is nothing to install (%r)" % (where, claim))
            caption = text.get("caption", "")
            if post.kind != "recipe" and len(caption) > CAPTION_LIMIT:
                problems.append("%s: caption is %d characters, over the %d limit" % (where, len(caption), CAPTION_LIMIT))
            problems.extend(_phase_problems(post, lang, where, everything, caption.lower()))
            allowed = posts_copy.ALLOWED_NOT_LIVE.get(post.id, set())
            for word in posts_copy.NOT_LIVE_WORDS[lang]:
                if word in everything and word not in allowed:
                    problems.append("%s: mentions %r, which is not live" % (where, word))
            for word in posts_copy.NEVER_WORDS[lang]:
                if word in everything:
                    problems.append("%s: claims calories are counted from a photo (%r); the camera only finds the dish in our catalog" % (where, word))
            if post.kind == "teaser":
                if not any(w in everything for w in posts_copy.SOON_WORDS[lang]):
                    problems.append("%s: a teaser must say coming soon" % where)
                for word in posts_copy.VERSION_WORDS[lang]:
                    if word in everything:
                        problems.append("%s: a teaser must not name a version or a date (%r)" % (where, word))
    return problems


def _phase_problems(post, lang, where, everything, caption):
    problems = []
    if post.phase == "countdown":
        for word in posts_copy.STORE_WORDS[lang]:
            if word.lower() in everything:
                problems.append("%s: store or download word %r before launch" % (where, word))
        if not any(w in caption for w in posts_copy.WAITLIST_WORDS[lang]):
            problems.append("%s: a countdown caption must ask for the waitlist" % where)
    else:
        for word in posts_copy.WAITLIST_WORDS[lang]:
            if word in everything:
                problems.append("%s: waitlist word %r from launch day on" % (where, word))
        for word in posts_copy.OFFER_WORDS[lang]:
            if word in everything:
                problems.append("%s: the 90 day offer (%r) is for the waitlist only, not from launch day on" % (where, word))
        if post.phase == "launch" and post.offset == 0:
            if not any(w in caption for w in ("app store", "google play", "download", "حمل")):
                problems.append("%s: the launch day caption must ask to download" % where)
    return problems


def _shared_strings(shared):
    """(name, lang, text) for every string in SHARED, flattened."""
    out = []
    for name, by_lang in shared.items():
        for lang, value in by_lang.items():
            items = value.values() if isinstance(value, dict) else value if isinstance(value, list) else [value]
            for item in items:
                for text in (item if isinstance(item, tuple) else (item,)):
                    out.append((name, lang, text))
    return out


def check_shared(dishes, shared=None, chips=None):
    """The footers, sticker tags, example list and badge labels, held to the same rules."""
    shared = dict(shared or posts_copy.SHARED)
    chips = chips or posts_copy.TEASER_CHIPS
    for post_id, per_lang in chips.items():
        shared["teaser chips %s" % post_id] = {lang: list(per_lang[lang]) for lang in LANGS}
    cmap = _font_cmap()
    problems = []
    for name, lang, text in _shared_strings(shared):
        where = "shared %s %s" % (name, lang)
        text = text.replace("{p1}", "21 EGP")
        if EM_DASH in text:
            problems.append("%s: has an em dash" % where)
        if DIACRITICS.search(text):
            problems.append("%s: has Arabic diacritics" % where)
        gaps = sorted({c for c in text if not c.isspace() and ord(c) not in cmap})
        if gaps:
            problems.append("%s: glyphs IBM Plex Sans Arabic lacks: %s" % (where, " ".join(gaps)))
        if DINNER[lang].search(text):
            problems.append("%s: says dinner, but the dishes include breakfast and dessert; say meal" % where)
        if lang == "en":
            for m in re.finditer(r"\bfree\b", text, re.I):
                if text[m.start():m.start() + 13].lower() != "free to start":
                    problems.append("%s: says \"free\"; the house rule is \"free to start\"" % where)
        low = text.lower()
        allowed = posts_copy.ALLOWED_NOT_LIVE.get(name.rsplit(" ", 1)[-1], set()) if name.startswith("teaser chips") else set()
        for word in posts_copy.NOT_LIVE_WORDS[lang]:
            if word in low and word not in allowed:
                problems.append("%s: mentions %r, which is not live" % (where, word))
        for word in posts_copy.NEVER_WORDS[lang]:
            if word in low:
                problems.append("%s: claims calories are counted from a photo (%r)" % (where, word))
        if name.startswith("teaser chips") or name == "soon":
            for word in posts_copy.VERSION_WORDS[lang]:
                if word in low:
                    problems.append("%s: names a version or a date (%r)" % (where, word))
        for claim in posts_copy.INSTALL_CLAIMS[lang]:
            if claim in low:
                problems.append("%s: claims there is nothing to install" % where)
        if name != "badges" and name != "recipe_cta":
            for word in posts_copy.STORE_WORDS[lang]:
                if word.lower() in low and name in ("footer_countdown", "footer_free"):
                    problems.append("%s: store or download word %r" % (where, word))
        if name == "footer_countdown":
            if not any(w in low for w in posts_copy.WAITLIST_WORDS[lang]):
                problems.append("%s: the countdown footer must ask for the waitlist" % where)
        elif name in ("footer_free", "stickers", "list_lines", "steps", "recipe_cta", "badges"):
            for word in posts_copy.WAITLIST_WORDS[lang]:
                if word in low:
                    problems.append("%s: waitlist word %r on a post that can run from launch day" % (where, word))
            for word in posts_copy.OFFER_WORDS[lang]:
                if word in low:
                    problems.append("%s: the 90 day offer is waitlist only, and this can run from launch day" % where)
    return problems


def check_all(campaign, dishes, copy=None, stores=None):
    return (plan.check_shape(campaign) + plan.check_rotation(campaign)
            + figures.check_figures(campaign, dishes) + check_copy(campaign, dishes, copy=copy, stores=stores)
            + check_shared(dishes))
