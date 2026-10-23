import os
import stat
import tempfile
import unittest
from pathlib import Path

import figures
import plan
import render


def _chrome_or_none():
    try:
        return render.find_chrome()
    except SystemExit:
        return None


CHROME = _chrome_or_none()
NO_CHROME = "no Chrome or Edge found (set CHROME to run the smoke renders)"


class Fixture(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.campaign = plan.load_campaign()
        cls.dishes = figures.load_dishes()
        cls.by_id = {p.id: p for p in cls.campaign.posts}


class Guards(Fixture):
    def test_render_refuses_without_a_launch_date(self):
        self.assertIsNone(self.campaign.launch)
        with tempfile.TemporaryDirectory() as out:
            with self.assertRaises(plan.LaunchDateMissing):
                render.render_all(self.campaign, Path(out), self.dishes)

    def test_find_chrome_honours_the_environment_variable(self):
        with tempfile.NamedTemporaryFile() as fake:
            old = os.environ.get("CHROME")
            os.environ["CHROME"] = fake.name
            try:
                self.assertEqual(render.find_chrome(), fake.name)
            finally:
                restore(old)

    def test_missing_chrome_gives_a_clear_message(self):
        old = os.environ.get("CHROME")
        os.environ["CHROME"] = "/nowhere/chrome"
        saved = render.candidate_paths
        render.candidate_paths = lambda: []
        try:
            with self.assertRaises(SystemExit) as raised:
                render.find_chrome()
            self.assertIn("CHROME", str(raised.exception))
        finally:
            render.candidate_paths = saved
            restore(old)

    def test_a_chrome_variable_that_points_nowhere_is_an_error_not_a_silent_other_browser(self):
        old = os.environ.get("CHROME")
        os.environ["CHROME"] = "/nowhere/chrome"
        try:
            with self.assertRaises(SystemExit) as raised:
                render.find_chrome()
            self.assertIn("CHROME", str(raised.exception))
        finally:
            restore(old)

    def test_a_failed_render_leaves_no_png(self):
        with tempfile.TemporaryDirectory() as tmp:
            script = Path(tmp) / "fail.sh"
            script.write_text("#!/bin/sh\nexit 1\n")
            script.chmod(script.stat().st_mode | stat.S_IEXEC)
            out = Path(tmp) / "out"
            with self.assertRaises(render.RenderError):
                render.render_post(self.by_id["cd-07"], "en", "feed", out, self.dishes, chrome=str(script))
            self.assertEqual(list(out.rglob("*.png")), [])
            self.assertEqual(list(out.rglob("*.html")), [], "the temporary page is removed even on failure")

    def test_chrome_that_writes_nothing_counts_as_a_failure(self):
        with tempfile.TemporaryDirectory() as tmp:
            script = Path(tmp) / "quiet.sh"
            script.write_text("#!/bin/sh\nexit 0\n")
            script.chmod(script.stat().st_mode | stat.S_IEXEC)
            with self.assertRaises(render.RenderError):
                render.render_post(self.by_id["cd-07"], "en", "feed", Path(tmp) / "out", self.dishes, chrome=str(script))

    def test_the_page_url_is_encoded_so_a_hash_in_the_path_cannot_hide_an_error_page(self):
        seen = {}

        def fake_run(cmd, **kw):
            seen["cmd"] = cmd
            raise FileNotFoundError

        from unittest import mock
        with mock.patch.object(render.subprocess, "run", fake_run):
            with self.assertRaises(FileNotFoundError):
                render.shoot(Path("/tmp/a#b %c/x.html"), Path("/tmp/x.png"), (10, 10), "chrome")
        self.assertEqual(seen["cmd"][-1], "file:///tmp/a%23b%20%25c/x.html")

    def test_names_follow_the_slide_count(self):
        self.assertEqual(render.png_names("feed", 1), ["feed.png"])
        self.assertEqual(render.png_names("vertical", 4), ["vertical-1.png", "vertical-2.png", "vertical-3.png", "vertical-4.png"])


def restore(old):
    if old is None:
        os.environ.pop("CHROME", None)
    else:
        os.environ["CHROME"] = old


@unittest.skipUnless(CHROME, NO_CHROME)
class Smoke(Fixture):
    def size(self, path):
        from PIL import Image
        with Image.open(path) as image:
            return image.size

    def test_smoke_renders_sizes(self):
        with tempfile.TemporaryDirectory() as out:
            for pid in ("cd-07", "cd-06"):
                for lang in ("en", "ar"):
                    for fmt, want in (("feed", (1080, 1350)), ("vertical", (1080, 1920)), ("story", (1080, 1920))):
                        made = render.render_post(self.by_id[pid], lang, fmt, Path(out), self.dishes)
                        self.assertEqual([p.name for p in made], [fmt + ".png"])
                        self.assertGreater(made[0].stat().st_size, 10000)
                        self.assertEqual(self.size(made[0]), want, (pid, lang, fmt))

    def test_a_recipe_post_renders_four_slides(self):
        recipe = next(p for p in self.campaign.posts if p.kind == "recipe")
        with tempfile.TemporaryDirectory() as out:
            made = render.render_post(recipe, "ar", "feed", Path(out), self.dishes)
            self.assertEqual([p.name for p in made], ["feed-%d.png" % n for n in (1, 2, 3, 4)])
            for path in made:
                self.assertEqual(self.size(path), (1080, 1350))


@unittest.skipUnless(CHROME, NO_CHROME)
class Fit(Fixture):
    """A post that spills over its canvas is cut off in the feed, so every post is measured."""

    def problems(self, post, lang, fmt, scratch, **kw):
        import templates
        html = templates.build_html(post, lang, fmt, self.dishes, **kw)
        return render.layout_problems(html, templates.SIZES[fmt], CHROME, scratch)

    def test_the_measure_catches_an_overflowing_post(self):
        import copy
        import posts_copy
        c = copy.deepcopy(posts_copy.COPY)
        c["cd-07"]["en"]["head"] = "A very long headline that wraps again and again\nand again\nand again\nand again"
        with tempfile.TemporaryDirectory() as scratch:
            found = self.problems(self.by_id["cd-07"], "en", "feed", scratch, copy=c)
        self.assertTrue(found, "an overflowing post must be reported")

    def test_video_frames_and_the_closing_recipe_slide_fit_too(self):
        """The wordmark on the end card and the closing slide is drawn outside the sign posts' own size rules."""
        failures = []
        with tempfile.TemporaryDirectory() as scratch:
            for post in self.campaign.posts:
                for lang in ("en", "ar"):
                    for beat in ((1, 2, 3) if post.video else ()):
                        found = self.problems(post, lang, "vertical", scratch, beat=beat)
                        if found:
                            failures.append("%s %s beat %d: %s" % (post.id, lang, beat, "; ".join(found[:2])))
                    if post.kind == "recipe":
                        for fmt in ("feed", "vertical", "story"):
                            found = self.problems(post, lang, fmt, scratch, slide=3)
                            if found:
                                failures.append("%s %s %s closing slide: %s" % (post.id, lang, fmt, "; ".join(found[:2])))
        self.assertEqual(failures, [])

    def test_every_post_fits_in_both_languages_and_sizes(self):
        failures = []
        with tempfile.TemporaryDirectory() as scratch:
            for post in self.campaign.posts:
                for lang in ("en", "ar"):
                    for fmt in ("feed", "vertical"):
                        for slide in range(post.slides):
                            found = self.problems(post, lang, fmt, scratch, slide=slide)
                            if found:
                                failures.append("%s %s %s slide %d: %s" % (post.id, lang, fmt, slide, "; ".join(found[:2])))
        self.assertEqual(failures, [])


if __name__ == "__main__":
    unittest.main()
