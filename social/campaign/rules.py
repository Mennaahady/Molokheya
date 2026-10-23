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


@functools.lru_cache(maxsize=1)
def _font_cmap():
    """Codepoints present in every weight of IBM Plex Sans Arabic, as the recipe cards' check does.

    The posts are shaped by the browser, which uses the font's own shaping tables, so the base
    characters are what has to be present; a glyph missing from one weight would only show on
    the one slide that uses it."""
    from fontTools.ttLib import TTFont
    import brand
    return set.intersection(*(set(TTFont(p).getBestCmap()) for p in brand.font_paths()))


def _caption(post, lang, dishes, copy):
    """The caption as it will be posted. Recipe posts use the carousel caption builder."""
    if post.kind == "recipe":
        meals, _ = render_cards.load()
        meal = next(m for m in meals if m["id"] == post.dishes[0])
        return captions.build(meal, lang)["caption"]
    return posts_copy.render_text(post, lang, "caption", dishes, copy=copy)


def check_copy(campaign, dishes, copy=None):
    copy = copy or posts_copy.COPY
    problems = []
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
                    text[field] = _caption(post, lang, dishes, copy)
                elif field in entry:
                    try:
                        text[field] = posts_copy.render_text(post, lang, field, dishes, copy=copy)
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
        if post.phase == "launch" and post.offset == 0:
            if not any(w in caption for w in ("app store", "google play")):
                problems.append("%s: the launch day caption must ask to download and name a store" % where)
    return problems


def check_all(campaign, dishes, copy=None):
    return (plan.check_shape(campaign) + plan.check_rotation(campaign)
            + figures.check_figures(campaign, dishes) + check_copy(campaign, dishes, copy=copy))
