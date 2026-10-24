import json
import os
from pathlib import Path
import re
import unittest

import figures
import paths
import plan
import posts_copy
import templates

import render_cards

PLAY = "https://play.google.com/store/apps/details?id=com.molokheya.app"
APPLE = "https://apps.apple.com/app/id1"


def text_of(html):
    html = re.sub(r"<(style|script)\b.*?</\1>", "", html, flags=re.S)
    return re.sub(r"\s+", " ", re.sub(r"<[^>]+>", " ", html)).strip()


class Pages(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.campaign = plan.load_campaign()
        cls.dishes = figures.load_dishes()
        cls.by_id = {p.id: p for p in cls.campaign.posts}
        cls.meals, cls.ing = render_cards.load()

    def build(self, post_id, lang="en", fmt="feed", slide=0, **kw):
        kw.setdefault("stores", {"play": None, "app_store": None})
        return templates.build_html(self.by_id[post_id], lang, fmt, self.dishes, slide=slide, **kw)

    def every_page(self):
        for post in self.campaign.posts:
            for lang in ("en", "ar"):
                for fmt in templates.SIZES:
                    for slide in range(post.slides):
                        yield post, lang, fmt, slide, self.build(post.id, lang, fmt, slide)

    def test_every_kind_builds_in_every_language_and_size(self):
        n = 0
        for post, lang, fmt, slide, html in self.every_page():
            self.assertTrue(html.startswith("<!doctype html>"), (post.id, lang, fmt, slide))
            self.assertGreater(len(text_of(html)), 10, (post.id, lang, fmt, slide))
            n += 1
        self.assertEqual(n, (28 * 1 + 3 * 4) * 2 * 3)

    def test_sizes(self):
        self.assertEqual(templates.SIZES, {"feed": (1080, 1350), "vertical": (1080, 1920), "story": (1080, 1920)})

    def test_direction_and_body_classes(self):
        self.assertIn('<html lang="ar" dir="rtl">', self.build("cd-05", "ar"))
        self.assertIn('<html lang="en" dir="ltr">', self.build("cd-05", "en"))
        html = self.build("cd-05", "en", "vertical")
        self.assertIn('class="f-vertical k-board"', html)

    def test_prices_come_from_the_catalog(self):
        post = self.by_id["cd-06"]
        for lang in ("en", "ar"):
            text = text_of(self.build("cd-06", lang))
            wanted = {figures.price(lang, self.dishes[d].cost) for d in post.dishes}
            for price in wanted:
                self.assertIn(price, text)
            found = set(re.findall(r"\d+ (?:EGP|جنيه)", text))
            self.assertEqual(found, wanted, lang)

    def test_board_total_is_the_sum(self):
        post = self.by_id["cd-05"]
        total = figures.week_total([self.dishes[d] for d in post.dishes])
        for lang in ("en", "ar"):
            self.assertIn(figures.price(lang, total), text_of(self.build("cd-05", lang)))
            self.assertEqual(len(re.findall(r'class="row"', self.build("cd-05", lang))), 5)

    def test_the_card_post_uses_the_landing_default_card(self):
        import build_pages
        target = build_pages.load_defaults()["target"]
        for lang in ("en", "ar"):
            self.assertIn("{:,}".format(round(target["final"])), text_of(self.build("cd-03", lang)))

    def test_fonts_and_images_are_local_files(self):
        seen = 0
        for post, lang, fmt, slide, html in self.every_page():
            self.assertNotRegex(html, r"https?://", (post.id, lang, fmt))
            for url in re.findall(r"file://([^\"')\s]+)", html):
                self.assertTrue(os.path.exists(url.replace("%20", " ")), url)
                seen += 1
        self.assertGreater(seen, 100)
        for url in re.findall(r"file://([^\"')\s]+)", self.build("cd-07")):
            self.assertTrue(os.path.exists(url))

    def test_every_post_carries_the_real_app_logo(self):
        import re
        icon = os.path.join(paths.LANDING, "assets", "icon.png")
        self.assertTrue(os.path.exists(icon))
        for post in self.campaign.posts:
            for lang in ("en", "ar"):
                for fmt in ("feed", "vertical"):
                    html = self.build(post.id, lang, fmt)
                    found = re.findall(r'<img class="brand-logo" src="([^"]+)"', html)
                    self.assertEqual(found, [Path(icon).as_uri()], (post.id, lang, fmt))

    def test_the_logo_is_a_circle_like_the_apps(self):
        css = (Path(paths.HERE) / "posts.css").read_text(encoding="utf-8")
        rule = css.split(".brand-logo {")[1].split("}")[0]
        self.assertIn("border-radius: 50%", rule)

    def test_the_logo_is_in_the_video_beats_too(self):
        self.assertIn('class="brand-logo"', self.build("cd-07", fmt="vertical", beat=1))

    def test_only_ibm_plex_sans_arabic(self):
        with open(os.path.join(paths.HERE, "posts.css"), encoding="utf-8") as fh:
            css = fh.read()
        for blob in (css, self.build("cd-05")):
            for value in re.findall(r"font-family:\s*([^;}]+)", blob):
                self.assertRegex(value.strip(), r"^'IBM Plex Sans Arabic'(, sans-serif)?$", value)

    def test_badges_only_from_day_zero_and_only_when_configured(self):
        for post in self.campaign.posts:
            for lang in ("en", "ar"):
                html = templates.build_html(post, lang, "feed", self.dishes,
                                            stores={"play": PLAY, "app_store": APPLE})
                has_badge = 'class="badge"' in html
                self.assertEqual(has_badge, post.offset >= 0, (post.id, lang))
        late = self.by_id["lw-01"]
        only_play = templates.build_html(late, "en", "feed", self.dishes, stores={"play": PLAY, "app_store": None})
        self.assertIn('data-store="play"', only_play)
        self.assertNotIn('data-store="app_store"', only_play)
        none = templates.build_html(late, "en", "feed", self.dishes, stores={"play": None, "app_store": None})
        self.assertNotIn('class="badge"', none)
        self.assertIn("Free to start", text_of(none))

    def test_pages_obey_the_phase_rule(self):
        for post, lang, fmt, slide, html in self.every_page():
            text = text_of(html).lower()
            if post.phase == "countdown":
                for word in posts_copy.STORE_WORDS[lang]:
                    self.assertNotIn(word.lower(), text, (post.id, lang, word))
                self.assertTrue(any(w in text for w in posts_copy.WAITLIST_WORDS[lang]), (post.id, lang))
            else:
                for word in posts_copy.WAITLIST_WORDS[lang]:
                    self.assertNotIn(word, text, (post.id, lang, word))

    def test_recipe_slides_use_the_apps_quantity_formatting(self):
        post = self.by_id["w2-1"]
        meal = next(m for m in self.meals if m["id"] == post.dishes[0])
        for lang in ("en", "ar"):
            t = render_cards.L10N[lang]
            slide = text_of(self.build("w2-1", lang, "feed", slide=1))
            for item in meal["ingredients"]:
                line = render_cards.qty_text(item["quantity"], item["unit"], t)
                self.assertIn(line, slide, (lang, item["ingredient_id"]))

    def test_the_recipe_cover_nutrition_and_closing_slides(self):
        post = self.by_id["w3-1"]
        meal = next(m for m in self.meals if m["id"] == post.dishes[0])
        for lang in ("en", "ar"):
            cover = text_of(self.build("w3-1", lang, slide=0))
            self.assertIn(meal["name_ar" if lang == "ar" else "name_en"], cover)
            nutrition = text_of(self.build("w3-1", lang, slide=2))
            self.assertIn(str(round(meal["nutrition_per_serving"]["calories"])), nutrition)
            self.assertIn(figures.price(lang, self.dishes[post.dishes[0]].cost), nutrition)
            self.assertNotEqual(self.build("w3-1", lang, slide=3), self.build("w3-1", lang, slide=0))

    def test_no_diacritics_on_any_page(self):
        for post, lang, fmt, slide, html in self.every_page():
            self.assertNotRegex(text_of(html), "[ً-ٰٟ]", (post.id, lang, fmt, slide))

    def test_vertical_keeps_the_same_text_as_feed(self):
        for post in self.campaign.posts:
            for lang in ("en", "ar"):
                for slide in range(post.slides):
                    self.assertEqual(text_of(self.build(post.id, lang, "feed", slide)),
                                     text_of(self.build(post.id, lang, "vertical", slide)), (post.id, lang))

    def test_every_post_has_three_distinct_beats_and_a_silent_one_has_none(self):
        starred = [p for p in self.campaign.posts if p.video]
        self.assertEqual(len(starred), 31)
        for post in starred:
            for lang in ("en", "ar"):
                frames = {self.build(post.id, lang, "vertical", beat=b) for b in (0, 1, 2, 3)}
                self.assertEqual(len(frames), 4, (post.id, lang))
        silent = __import__("dataclasses").replace(self.by_id["lw-02"], video=False)
        with self.assertRaises(ValueError):
            templates.build_html(silent, "en", "vertical", self.dishes, beat=1)

    def test_a_recipe_video_shows_the_cover_then_the_numbers_then_the_closing_card(self):
        one, two, three = (text_of(self.build("w2-1", "en", "vertical", beat=b)) for b in (1, 2, 3))
        self.assertIn("Recipe of the week", one)
        self.assertIn("per serving", two.lower())
        self.assertIn("The full method is in the app", three)

    def test_a_beat_frame_for_a_non_sign_post_shows_the_head_then_the_content_then_the_end_card(self):
        one, two, three = (text_of(self.build("cd-06", "en", "vertical", beat=b)) for b in (1, 2, 3))
        self.assertIn("What does", one)
        self.assertNotIn("EGP", one)
        self.assertIn("EGP", two)
        self.assertIn("Molokheya", three)
        self.assertNotIn("What does", three)

    def test_the_hero_is_a_full_bleed_dish_with_its_price(self):
        html = self.build("w2-4")
        self.assertIn('class="hero-img"', html)
        dish = self.dishes[self.by_id["w2-4"].dishes[0]]
        self.assertIn(figures.price("en", dish.cost), text_of(html))
        self.assertIn(dish.id, html)

    def test_the_teasers_say_coming_soon_and_name_no_version(self):
        for pid, stat in (("t-world", "40"), ("t-log", "")):
            for lang in ("en", "ar"):
                text = text_of(self.build(pid, lang))
                self.assertIn(posts_copy.SHARED["soon"][lang], text)
                if stat:
                    self.assertIn(stat, text)
                for chip in posts_copy.TEASER_CHIPS[pid][lang]:
                    self.assertIn(chip, text)
                self.assertNotRegex(text, r"1\.1|version")
        self.assertIn('class="chip"', self.build("t-world"))

    def test_the_story_size_keeps_the_instagram_safe_zones_clear(self):
        html = self.build("cd-05", "en", "story")
        self.assertIn('class="f-story k-board"', html)
        css = (Path(paths.HERE) / "posts.css").read_text(encoding="utf-8")
        self.assertIn(".f-story .content", css)
        self.assertRegex(css, r"\.f-story \.post \{[^}]*padding-bottom: 3\d\dpx")


if __name__ == "__main__":
    unittest.main()
