import json
import os
import re
import subprocess
import tempfile
import unittest

import build_pages
import texts

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
PLAY = "https://play.google.com/store/apps/details?id=com.molokheya.app"
STORES = {"play": PLAY, "app_store": None}
EM_DASH = "—"


def visible(html):
    """The page minus scripts, styles and JSON-LD."""
    return re.sub(r"<(script|style)\b.*?</\1>", "", html, flags=re.S)


def text_of(html):
    """Only what a visitor reads: no scripts, styles, tags or attribute values."""
    return re.sub(r"<[^>]+>", " ", visible(html))


def node_json(script, *args):
    out = subprocess.run(["node", os.path.join(HERE, script), *args],
                         capture_output=True, check=True, cwd=ROOT)
    return json.loads(out.stdout.decode("utf-8"))


class Pages(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.defaults = build_pages.load_defaults()
        cls.en = build_pages.build("en", STORES, cls.defaults)
        cls.ar = build_pages.build("ar", STORES, cls.defaults)

    def test_one_h1_each(self):
        self.assertEqual(self.en.count("<h1"), 1)
        self.assertEqual(self.ar.count("<h1"), 1)

    def test_head_metadata_is_the_live_pages(self):
        pinned = {
            "en": ("<title>Molokheya: Real Egyptian meal planning, on your phone</title>",
                   '<link rel="canonical" href="https://molokheya-app.com/">',
                   '<meta property="og:url" content="https://molokheya-app.com/">'),
            "ar": ("<title>ملوخية: تخطيط أكل مصري لأسبوعك، من موبايلك</title>",
                   '<link rel="canonical" href="https://molokheya-app.com/ar/">',
                   '<meta property="og:url" content="https://molokheya-app.com/ar/">'),
        }
        for lang, html in (("en", self.en), ("ar", self.ar)):
            for needle in pinned[lang]:
                self.assertIn(needle, html, lang)
            for href in ("https://molokheya-app.com/", "https://molokheya-app.com/ar/"):
                self.assertIn('hreflang="x-default" href="https://molokheya-app.com/"', html)
                self.assertIn('href="%s"' % href, html)
            self.assertIn('hreflang="en" href="https://molokheya-app.com/"', html)
            self.assertIn('hreflang="ar" href="https://molokheya-app.com/ar/"', html)
            self.assertIn("G-KWGSL5C8GG", html)
            self.assertIn('content="#1E8449"', html)

    def test_sign_big_word_follows_language(self):
        self.assertIn('class="big latin">Molokheya<', self.en)
        self.assertIn('class="small arabic"', self.en)
        self.assertIn('class="big arabic">ملوخية<', self.ar)
        self.assertIn('class="small latin"', self.ar)

    def test_no_em_dash(self):
        self.assertNotIn(EM_DASH, self.en)
        self.assertNotIn(EM_DASH, self.ar)

    def test_direction(self):
        self.assertIn('<html lang="en">', self.en)
        self.assertIn('<html lang="ar" dir="rtl">', self.ar)

    def test_arabic_has_no_latin_units(self):
        self.assertNotRegex(text_of(self.ar), r"kcal|EGP")

    def test_defaults_pre_rendered_in_both_languages(self):
        for html in (self.en, self.ar):
            text = visible(html)
            for needle in ("1,884", "104", "20.8", "118", "212", "63"):
                self.assertIn(needle, text)

    def test_noscript_complete(self):
        for html, first in ((self.en, "Koshari"), (self.ar, "كشري")):
            self.assertEqual(html.count('class="row"'), 5)
            self.assertIn(first, html)
            self.assertEqual(html.count('class="tile'), 11)
            self.assertEqual(html.count('class="sticker"'), 6)

    def test_no_waitlist_or_firebase(self):
        for html in (self.en, self.ar):
            self.assertNotIn("waitlist", html.lower())
            self.assertNotIn("firebasejs", html.lower())

    def test_free_is_always_free_to_start(self):
        text = text_of(self.en)
        self.assertIn("Free to start", text)
        for m in re.finditer(r"\bfree\b", text, re.I):
            self.assertEqual(text[m.start():m.start() + 13].lower(), "free to start", text[m.start() - 30:m.end() + 30])

    def test_arabic_latin_runs_are_isolated(self):
        text = visible(self.ar)
        total = text.count("Molokheya+")
        wrapped = len(re.findall(r'class="[^"]*\bltr\b[^"]*"[^>]*>Molokheya\+<', text))
        self.assertGreater(total, 0)
        self.assertEqual(total, wrapped)

    def test_play_badge_only_when_configured(self):
        for html in (self.en, self.ar):
            self.assertIn(PLAY, html)
            self.assertIn('data-cta="play-store"', html)
            self.assertNotIn('data-cta="app-store"', html)
        both = build_pages.build("en", {"play": PLAY, "app_store": "https://apps.apple.com/app/id1"}, self.defaults)
        self.assertIn('data-cta="app-store"', both)

    def test_json_ld(self):
        for html in (self.en, self.ar):
            blocks = [json.loads(b) for b in re.findall(
                r'<script type="application/ld\+json">(.*?)</script>', html, re.S)]
            self.assertTrue(blocks)
            nodes = []
            for b in blocks:
                nodes.extend(b.get("@graph", [b]))
            app = [n for n in nodes if n.get("@type") == "WebApplication"][0]
            self.assertEqual(app["offers"]["price"], "0")
            self.assertEqual(app["installUrl"], PLAY)
            self.assertNotIn("aggregateRating", json.dumps(blocks))

    def test_render_raises_on_missing_key(self):
        with self.assertRaises(KeyError):
            build_pages.render("hello {{name}}", {})
        self.assertEqual(build_pages.render("hello {{name}}", {"name": "x"}), "hello x")


def landing_dir(tmp, screens=True):
    """A stand-in landing folder holding the three real phone screenshots, or none."""
    if screens:
        os.makedirs(os.path.join(tmp, "assets", "screens"))
        for name in ("plan", "list", "recipe"):
            open(os.path.join(tmp, "assets", "screens", name + ".jpg"), "wb").close()
    return tmp


class LaunchGate(unittest.TestCase):
    BOTH = {"play": PLAY, "app_store": "https://apps.apple.com/app/id1"}

    def test_blocked_without_app_store(self):
        with tempfile.TemporaryDirectory() as d:
            problems = build_pages.check_launch(STORES, landing_dir(d))
        self.assertEqual(len(problems), 1)
        self.assertIn("app_store", problems[0])

    def test_blocked_without_play(self):
        with tempfile.TemporaryDirectory() as d:
            problems = build_pages.check_launch({"play": None, "app_store": "https://apps.apple.com/app/id1"}, landing_dir(d))
        self.assertEqual(len(problems), 1)
        self.assertIn("play", problems[0])

    def test_blocked_without_screens(self):
        with tempfile.TemporaryDirectory() as d:
            problems = build_pages.check_launch(self.BOTH, landing_dir(d, screens=False))
        self.assertEqual(len(problems), 3)
        for name in ("plan.jpg", "list.jpg", "recipe.jpg"):
            self.assertTrue(any(name in p for p in problems), name)

    def test_passes_when_complete(self):
        with tempfile.TemporaryDirectory() as d:
            self.assertEqual(build_pages.check_launch(self.BOTH, landing_dir(d)), [])

    def test_real_screens_replace_the_mock_screens(self):
        defaults = build_pages.load_defaults()
        with tempfile.TemporaryDirectory() as d:
            real = build_pages.build("en", self.BOTH, defaults, landing_dir(d))
        mock = build_pages.build("en", self.BOTH, defaults, "/nonexistent")
        for name in ("plan", "list", "recipe"):
            self.assertIn("assets/screens/%s.jpg" % name, real)
            self.assertNotIn("assets/screens/%s.jpg" % name, mock)
        self.assertNotIn('class="screen"', real)
        self.assertNotIn("screenshot slot", real)
        self.assertIn('class="screen"', mock)
        self.assertEqual(real.count('class="phone"'), 3)

    def test_a_drawing_is_never_labelled_as_screens_from_the_app(self):
        defaults = build_pages.load_defaults()
        for lang, claim, honest in (("en", "Three screens from the app.", "An illustration"),
                                    ("ar", "ثلاث شاشات من التطبيق.", "رسم توضيحي")):
            with tempfile.TemporaryDirectory() as d:
                real = build_pages.build(lang, self.BOTH, defaults, landing_dir(d))
            mock = build_pages.build(lang, self.BOTH, defaults, "/nonexistent")
            self.assertIn(claim, real)
            self.assertNotIn(claim, mock, lang)
            self.assertIn(honest, mock, lang)
            self.assertNotIn(honest, real, lang)

    def test_a_partial_set_of_screens_keeps_the_mock(self):
        with tempfile.TemporaryDirectory() as d:
            landing_dir(d)
            os.remove(os.path.join(d, "assets", "screens", "list.jpg"))
            html = build_pages.build("en", self.BOTH, build_pages.load_defaults(), d)
        self.assertIn('class="screen"', html)
        self.assertNotIn("assets/screens/plan.jpg", html)


class AfterReview(unittest.TestCase):
    """Findings from the final whole-branch review."""

    @classmethod
    def setUpClass(cls):
        cls.defaults = build_pages.load_defaults()

    def test_no_dev_captions_ship(self):
        for lang in ("en", "ar"):
            html = build_pages.build(lang, STORES, self.defaults)
            self.assertNotIn("screenshot slot", html)
            self.assertNotIn("مكان لقطة الشاشة", html)

    def test_web_app_link_in_the_nav_when_configured(self):
        web = "https://molokheyaapp.web.app"
        for lang in ("en", "ar"):
            with_web = build_pages.build(lang, dict(STORES, web=web), self.defaults)
            nav = with_web[with_web.index('<header class="wrap nav"'):with_web.index("</header>")]
            self.assertIn('href="%s"' % web, nav)
            self.assertIn('data-cta="nav"', nav)
            self.assertNotIn(web, build_pages.build(lang, STORES, self.defaults))

    def test_assets_are_versioned_by_content(self):
        import hashlib
        for lang, base in (("en", ""), ("ar", "../")):
            html = build_pages.build(lang, STORES, self.defaults)
            wanted = ["home.css", "calc.js", "planner.js", "app.js", "assets/planner-data.js", "planner-text-%s.js" % lang]
            if lang == "ar":
                wanted.append("rtl.css")
            for name in wanted:
                m = re.search(r'(?:href|src)="%s%s\?v=([0-9a-f]{8})"' % (re.escape(base if name != "rtl.css" else ""), re.escape(name)), html)
                self.assertTrue(m, "%s is not versioned on the %s page" % (name, lang))
                path = os.path.join(ROOT, "landing", "ar", name) if name == "rtl.css" else os.path.join(ROOT, "landing", name)
                self.assertEqual(m.group(1), hashlib.md5(open(path, "rb").read()).hexdigest()[:8], name)

    def test_committed_pages_match_the_generator(self):
        with open(os.path.join(HERE, "stores.json"), encoding="utf-8") as f:
            stores = json.load(f)
        for lang, path in (("en", "index.html"), ("ar", os.path.join("ar", "index.html"))):
            committed = open(os.path.join(ROOT, "landing", path), encoding="utf-8").read()
            self.assertEqual(committed, build_pages.build(lang, stores, self.defaults),
                             "landing/%s is stale: run python3 tools/landing_page/build_pages.py" % path)

    def test_firebase_json_never_caches_either_homepage(self):
        with open(os.path.join(ROOT, "firebase.json"), encoding="utf-8") as f:
            cfg = json.load(f)
        landing = [h for h in cfg["hosting"] if h["target"] == "landing"][0]
        no_cache = {h["source"] for h in landing["headers"]
                    if any(x["key"] == "Cache-Control" and "no-cache" in x["value"] for x in h["headers"])}
        for source in ("/", "/ar/", "/index.html", "/ar/index.html"):
            self.assertIn(source, no_cache, source)


class TextTables(unittest.TestCase):
    def test_both_languages_cover_exactly_the_template_keys(self):
        template = open(os.path.join(HERE, "page.html"), encoding="utf-8").read()
        used = set(re.findall(r"\{\{(\w+)\}\}", template)) - set(build_pages.GENERATED)
        for lang in ("en", "ar"):
            self.assertEqual(used, set(texts.TEXT[lang]), lang)

    def test_prerender_strings_match_the_widget(self):
        """The Python-rendered first paint and planner-text-*.js must say the same thing."""
        for lang in ("en", "ar"):
            widget = node_json("dump_text.js", lang)
            self.assertEqual(widget["dishes"], texts.DISH_NAMES[lang], lang)
            self.assertEqual(widget["days"], texts.DAYS[lang], lang)
            self.assertEqual(widget["allergies"], texts.ALLERGY_LABELS[lang], lang)
            self.assertEqual(widget["diets"], texts.DIET_LABELS[lang], lang)
            self.assertEqual(widget["kcal"], texts.UNITS[lang]["kcal"], lang)
            self.assertEqual(widget["g"], texts.UNITS[lang]["g"], lang)
            for n, said in widget["count"].items():
                self.assertEqual(said, texts.count(lang, int(n)), "%s count %s" % (lang, n))
            self.assertEqual(widget["avg"], texts.avg_line(lang, "20.8"), lang)
            self.assertEqual(widget["fit"], texts.fit_line(lang, "565", "629"), lang)


if __name__ == "__main__":
    unittest.main()
