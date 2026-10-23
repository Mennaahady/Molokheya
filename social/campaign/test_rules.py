import copy
import unittest

import figures
import plan
import posts_copy
import rules


class Fixture(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.campaign = plan.load_campaign()
        cls.dishes = figures.load_dishes()
        cls.by_id = {p.id: p for p in cls.campaign.posts}

    def broken(self, post_id, lang, field, value):
        """The real copy with one field replaced (or removed when value is None)."""
        c = copy.deepcopy(posts_copy.COPY)
        if value is None:
            del c[post_id][lang][field]
        else:
            c[post_id][lang][field] = value
        return c

    def problems(self, post_id, lang, field, value):
        return rules.check_copy(self.campaign, self.dishes, copy=self.broken(post_id, lang, field, value))

    def assertFlags(self, problems, post_id, lang, word):
        hits = [p for p in problems if post_id in p and lang in p and word.lower() in p.lower()]
        self.assertTrue(hits, "expected a problem naming %s, %s and %r in %s" % (post_id, lang, word, problems))


class Resolving(Fixture):
    def test_prices_and_names_come_from_the_catalog(self):
        post = self.by_id["cd-06"]
        for lang in ("en", "ar"):
            text = posts_copy.render_text(post, lang, "support", self.dishes)
            for dish_id in post.dishes:
                self.assertIn(figures.price(lang, self.dishes[dish_id].cost), text)

    def test_days_to_go_reads_naturally_in_both_languages(self):
        said = {pid: posts_copy.days_phrase(lang, self.by_id[pid])
                for lang in ("en",) for pid in ("cd-07", "cd-01")}
        self.assertEqual(said, {"cd-07": "7 days", "cd-01": "1 day"})
        ar = {pid: posts_copy.days_phrase("ar", self.by_id[pid]) for pid in ("cd-07", "cd-03", "cd-02", "cd-01")}
        self.assertEqual(ar, {"cd-07": "7 أيام", "cd-03": "3 أيام", "cd-02": "يومين", "cd-01": "يوم واحد"})

    def test_an_unknown_placeholder_is_an_error(self):
        c = self.broken("cd-07", "en", "head", "Hello {zzz}")
        with self.assertRaises(KeyError):
            posts_copy.render_text(self.by_id["cd-07"], "en", "head", self.dishes, copy=c)


class SharedStrings(Fixture):
    """Footers, sticker tags and example lists are drawn on posts too, so they obey the same rules."""

    def test_real_shared_strings_pass(self):
        self.assertEqual(rules.check_shared(self.dishes), [])

    def test_shared_strings_are_checked_like_the_rest(self):
        shared = copy.deepcopy(posts_copy.SHARED)
        shared["footer_free"]["en"] = "It is free \u2014 really."
        problems = rules.check_shared(self.dishes, shared=shared)
        self.assertTrue(any("footer_free" in p and "em dash" in p for p in problems), problems)
        self.assertTrue(any("footer_free" in p and "free" in p and "free to start" in p for p in problems), problems)

    def test_the_countdown_footer_must_ask_for_the_waitlist_and_never_for_a_download(self):
        shared = copy.deepcopy(posts_copy.SHARED)
        shared["footer_countdown"]["ar"] = "حمل التطبيق دلوقتي."
        problems = rules.check_shared(self.dishes, shared=shared)
        self.assertTrue(any("footer_countdown" in p and "waitlist" in p for p in problems), problems)
        self.assertTrue(any("footer_countdown" in p and "store" in p for p in problems), problems)

    def test_shared_strings_never_say_dinner(self):
        shared = copy.deepcopy(posts_copy.SHARED)
        shared["footer_free"]["en"] = "Dinner, free to start."
        problems = rules.check_shared(self.dishes, shared=shared)
        self.assertTrue(any("footer_free" in p and "dinner" in p for p in problems), problems)

    def test_sticker_prices_resolve_from_the_catalog(self):
        text = posts_copy.sticker_text("en", 0, self.dishes[self.campaign.circle[0]])
        self.assertIn(figures.price("en", self.dishes[self.campaign.circle[0]].cost), text[0])


class Stores(Fixture):
    """The copy may only name a store that stores.json has a URL for."""
    PLAY = {"play": "https://play.example/app", "app_store": None}
    BOTH = {"play": "https://play.example/app", "app_store": "https://apps.example/app"}

    def text(self, post_id, lang, field, stores):
        return posts_copy.render_text(self.by_id[post_id], lang, field, self.dishes, stores=stores)

    def test_only_google_play_is_named_while_the_app_store_url_is_not_set(self):
        for post_id, field in (("launch-00", "caption"), ("launch-00", "support"), ("lw-03", "caption")):
            for lang in ("en", "ar"):
                text = self.text(post_id, lang, field, self.PLAY)
                self.assertIn("Google Play", text)
                self.assertNotIn("App Store", text, (post_id, lang, field))

    def test_both_stores_are_named_once_both_are_set(self):
        for lang in ("en", "ar"):
            text = self.text("launch-00", lang, "caption", self.BOTH)
            self.assertIn("App Store", text)
            self.assertIn("Google Play", text)

    def test_only_the_app_store_when_play_is_not_set(self):
        text = self.text("lw-03", "en", "caption", {"play": None, "app_store": "https://apps.example/app"})
        self.assertIn("App Store", text)
        self.assertNotIn("Google Play", text)

    def test_with_no_store_set_the_copy_names_none_and_still_passes(self):
        none = {"play": None, "app_store": None}
        for lang in ("en", "ar"):
            for field in ("caption", "support"):
                text = self.text("launch-00", lang, field, none)
                self.assertNotIn("App Store", text)
                self.assertNotIn("Google Play", text)
        self.assertIn("Download Molokheya.", self.text("launch-00", "en", "caption", none))
        self.assertEqual(rules.check_copy(self.campaign, self.dishes, stores=none), [])

    def test_the_real_stores_file_passes(self):
        self.assertEqual(rules.check_copy(self.campaign, self.dishes), [])


class RecipeCaptions(Fixture):
    """Recipe posts used the Instagram card builder's captions, which say "Dinner tonight" and tag #DinnerIdeas."""

    def recipes(self):
        return [p for p in self.campaign.posts if p.kind == "recipe"]

    def test_no_recipe_caption_says_dinner_or_lunch_in_the_words_or_the_tags(self):
        for post in self.recipes():
            for lang in ("en", "ar"):
                body, tags = posts_copy.recipe_caption(post, lang)
                for text in (body, tags):
                    self.assertIsNone(rules.DINNER[lang].search(text), (post.id, lang, text[:80]))

    def test_a_recipe_caption_carries_the_campaign_ask_and_the_dish_facts(self):
        post = self.recipes()[0]
        for lang in ("en", "ar"):
            body, tags = posts_copy.recipe_caption(post, lang)
            self.assertIn(posts_copy.call_text(post, lang), body)
            self.assertTrue(tags.startswith("#"))
            self.assertLessEqual(len(body + "\n\n" + tags), rules.CAPTION_LIMIT + 400)

    def test_the_dinner_rule_now_reaches_recipe_captions(self):
        from unittest import mock
        with mock.patch.object(posts_copy, "recipe_caption", return_value=("Dinner tonight: Koshari. Download.", "#a")):
            problems = rules.check_copy(self.campaign, self.dishes)
        self.assertTrue(any("w2-1" in p and "caption" in p and "dinner" in p for p in problems), problems[:3])


class Teasers(Fixture):
    """Posts about the 1.1 features: only "coming soon", never a version or a date, never what is not built."""

    def test_the_real_teasers_say_coming_soon_in_both_languages(self):
        for pid in ("t-world", "t-log"):
            for lang in ("en", "ar"):
                words = posts_copy.SOON_WORDS[lang]
                for field in ("caption",):
                    text = posts_copy.render_text(self.by_id[pid], lang, field, self.dishes).lower()
                    self.assertTrue(any(w in text for w in words), (pid, lang, field))
                self.assertTrue(any(w in posts_copy.SHARED["soon"][lang].lower() for w in words))

    def test_a_teaser_that_forgets_coming_soon_is_flagged(self):
        self.assertFlags(self.problems("t-log", "en", "caption", "Log what you ate. Download Molokheya."), "t-log", "en", "coming soon")

    def test_a_teaser_with_a_version_or_a_date_is_flagged(self):
        self.assertFlags(self.problems("t-world", "en", "caption", "Coming soon in 1.1. Download Molokheya."), "t-world", "en", "version")
        self.assertFlags(self.problems("t-world", "ar", "caption", "قريبا في الاصدار الجديد. حمل ملوخية."), "t-world", "ar", "version")

    def test_the_assistant_and_the_camera_may_be_teased_only_in_their_own_coming_soon_post(self):
        for pid, lang in (("t-bot", "en"), ("t-bot", "ar"), ("t-photo", "en"), ("t-photo", "ar")):
            problems = [p for p in rules.check_copy(self.campaign, self.dishes) if pid in p and lang in p]
            self.assertEqual(problems, [], (pid, lang))
        self.assertFlags(self.problems("t-log", "en", "caption", "Coming soon. Ask our assistant. Download Molokheya."), "t-log", "en", "not live")
        self.assertFlags(self.problems("t-bot", "en", "caption", "Coming soon. Point the camera at your plate. Download Molokheya."), "t-bot", "en", "not live")
        self.assertFlags(self.problems("t-photo", "en", "caption", "Coming soon. Ask our assistant. Download Molokheya."), "t-photo", "en", "not live")

    def test_nothing_ever_claims_calories_are_counted_from_a_photo(self):
        for pid, lang, claim in (("t-photo", "en", "We count the calories from a photo."), ("t-photo", "en", "Get calories from photos."),
                                 ("t-photo", "ar", "بنعد السعرات من صورة طبقك."), ("t-bot", "en", "It counts calories for you.")):
            self.assertFlags(self.problems(pid, lang, "caption", "Coming soon. " + claim + " Download Molokheya."), pid, lang, "from a photo")

    def test_nothing_that_is_not_built_is_mentioned_anywhere(self):
        self.assertFlags(self.problems("cd-06", "en", "caption", "Ask our assistant. Join the waitlist."), "cd-06", "en", "not live")
        self.assertFlags(self.problems("lw-02", "en", "caption", "Point the camera at your plate. Download"), "lw-02", "en", "not live")
        self.assertFlags(self.problems("lw-02", "ar", "caption", "اسأل المساعد. حمل ملوخية."), "lw-02", "ar", "not live")

    def test_shared_strings_and_chips_also_obey_the_not_live_and_version_rules(self):
        chips = copy.deepcopy(posts_copy.TEASER_CHIPS)
        chips["t-world"]["en"][0] = "Camera"
        self.assertTrue(any("teaser chips" in p and "not live" in p for p in rules.check_shared(self.dishes, chips=chips)))
        shared = copy.deepcopy(posts_copy.SHARED)
        shared["soon"]["en"] = "In 1.1, December"
        self.assertTrue(any("soon" in p and "version" in p for p in rules.check_shared(self.dishes, shared=shared)))
        self.assertEqual(rules.check_shared(self.dishes), [])

    def test_a_head_that_promises_a_photo_calorie_count_is_flagged(self):
        self.assertFlags(self.problems("t-log", "en", "head", "Snap a photo,\nget calories."), "t-log", "en", "not live")

    def test_teaser_chips_are_checked_like_the_rest(self):
        chips = copy.deepcopy(posts_copy.TEASER_CHIPS)
        chips["t-world"]["en"][0] = "Italy \u2014 pasta"
        problems = rules.check_shared(self.dishes, chips=chips)
        self.assertTrue(any("teaser chips" in p and "em dash" in p for p in problems), problems)


class Rules(Fixture):
    def test_every_post_has_both_languages_and_every_field(self):
        self.assertFlags(self.problems("cd-04", "ar", "support", None), "cd-04", "ar", "support")
        c = copy.deepcopy(posts_copy.COPY)
        del c["cd-05"]["en"]
        problems = rules.check_copy(self.campaign, self.dishes, copy=c)
        self.assertFlags(problems, "cd-05", "en", "missing")

    def test_no_em_dash(self):
        self.assertFlags(self.problems("cd-04", "en", "caption", "One list — made for you. Join the waitlist."), "cd-04", "en", "em dash")

    def test_no_diacritics_in_drawn_text_but_captions_may_carry_them(self):
        self.assertFlags(self.problems("cd-04", "ar", "head", "قايمةً"), "cd-04", "ar", "diacritic")
        ok = posts_copy.COPY["cd-04"]["ar"]["caption"] + " مجانًا"
        self.assertEqual([p for p in self.problems("cd-04", "ar", "caption", ok) if "diacritic" in p], [])

    def test_free_only_as_free_to_start(self):
        self.assertFlags(self.problems("cd-04", "en", "support", "It is free."), "cd-04", "en", "free")
        self.assertEqual([p for p in self.problems("cd-04", "en", "support", "Free to start.") if "free" in p.lower()], [])

    def test_no_dish_is_called_dinner_because_the_rotation_includes_taameya_and_basbousa(self):
        self.assertFlags(self.problems("cd-06", "en", "head", "What does dinner\ncost?"), "cd-06", "en", "dinner")
        self.assertFlags(self.problems("cd-05", "en", "caption", "Pick your dinners. Join the waitlist."), "cd-05", "en", "dinner")
        self.assertFlags(self.problems("cd-06", "ar", "head", "عشا النهاردة"), "cd-06", "ar", "dinner")
        self.assertFlags(self.problems("cd-06", "ar", "head", "الغدا\nبكام؟"), "cd-06", "ar", "dinner")
        self.assertFlags(self.problems("cd-05", "ar", "head", "غدا الأسبوع كله"), "cd-05", "ar", "dinner")
        self.assertEqual([p for p in self.problems("cd-06", "en", "head", "What does a meal\ncost?") if "dinner" in p], [])

    def test_never_nothing_to_install(self):
        self.assertFlags(self.problems("cd-04", "en", "support", "Nothing to install."), "cd-04", "en", "install")

    def test_countdown_posts_have_no_store_words(self):
        for lang, word in (("en", "Download it on the App Store"), ("ar", "حمّل التطبيق")):
            self.assertFlags(self.problems("cd-05", lang, "caption", "x " + word + ". " + posts_copy.WAITLIST_CALL[lang]), "cd-05", lang, "store")

    def test_launch_on_posts_have_no_waitlist_words(self):
        for lang, word in (("en", "waitlist"), ("ar", "قائمة الانتظار")):
            self.assertFlags(self.problems("lw-03", lang, "caption", "Join the " + word + ". Download"), "lw-03", lang, "waitlist")

    def test_the_90_day_offer_is_for_the_waitlist_only(self):
        for lang, offer in (("en", "Get 90 days of Molokheya+ on us."), ("ar", "خد 90 يوم Molokheya+ هدية.")):
            self.assertFlags(self.problems("lw-03", lang, "caption", offer + " Download"), "lw-03", lang, "90")
        self.assertEqual([p for p in self.problems("cd-05", "en", "caption", "Join the waitlist for 90 days of Molokheya+ on us.")
                          if "90" in p], [])

    def test_countdown_posts_ask_for_the_waitlist(self):
        self.assertFlags(self.problems("cd-05", "en", "caption", "Plan your week."), "cd-05", "en", "waitlist")

    def test_launch_day_asks_to_download(self):
        self.assertFlags(self.problems("launch-00", "ar", "caption", "ملوخية وصلت."), "launch-00", "ar", "download")

    def test_glyphs_are_covered(self):
        self.assertFlags(self.problems("cd-04", "en", "head", "One 中 list"), "cd-04", "en", "glyph")

    def test_caption_length(self):
        self.assertFlags(self.problems("cd-04", "en", "caption", "x" * 601 + " waitlist"), "cd-04", "en", "600")

    def test_unresolved_placeholders_are_flagged(self):
        self.assertFlags(self.problems("cd-04", "en", "head", "One {zzz} list"), "cd-04", "en", "placeholder")

    def test_head_is_at_most_three_lines(self):
        self.assertFlags(self.problems("cd-04", "en", "head", "a\nb\nc\nd"), "cd-04", "en", "lines")

    def test_real_copy_passes(self):
        self.assertEqual(rules.check_all(self.campaign, self.dishes), [])


if __name__ == "__main__":
    unittest.main()
