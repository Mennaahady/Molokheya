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


class LaunchGate(unittest.TestCase):
    BOTH = {"play": PLAY, "app_store": "https://apps.apple.com/app/id1"}

    def test_blocked_without_app_store(self):
        with tempfile.TemporaryDirectory() as d:
            problems = build_pages.check_launch(STORES)
        self.assertEqual(len(problems), 1)
        self.assertIn("app_store", problems[0])

    def test_blocked_without_play(self):
        with tempfile.TemporaryDirectory() as d:
            problems = build_pages.check_launch({"play": None, "app_store": "https://apps.apple.com/app/id1"})
        self.assertEqual(len(problems), 1)
        self.assertIn("play", problems[0])

    def test_passes_when_complete(self):
        with tempfile.TemporaryDirectory() as d:
            self.assertEqual(build_pages.check_launch(self.BOTH), [])

    def test_the_launch_gate_asks_for_the_store_links_and_nothing_about_screenshots(self):
        self.assertEqual(build_pages.check_launch(self.BOTH), [])
        for problem in build_pages.check_launch({"play": None, "app_store": None}):
            self.assertNotIn("screenshot", problem.lower())

    def test_there_is_no_phone_screens_section(self):
        defaults = build_pages.load_defaults()
        for lang in ("en", "ar"):
            html = build_pages.build(lang, self.BOTH, defaults)
            for gone in ('class="phones"', 'class="phone"', "assets/screens", "Three screens from the app", "ثلاث شاشات من التطبيق",
                         "An illustration of the planner", 'id="app"'):
                self.assertNotIn(gone, html, (lang, gone))


class QrCode(unittest.TestCase):
    """The QR code on the home page and the /get page it points to."""

    PLAY_ONLY = {"play": PLAY, "app_store": None, "web": "https://molokheyaapp.web.app"}
    NONE = {"play": None, "app_store": None, "web": "https://molokheyaapp.web.app"}

    @classmethod
    def setUpClass(cls):
        cls.defaults = build_pages.load_defaults()

    def test_no_code_until_a_store_listing_is_live(self):
        for lang in ("en", "ar"):
            html = build_pages.build(lang, self.NONE, self.defaults)
            self.assertNotIn('class="qr"', html)
            self.assertNotIn(build_pages.qr_svg(build_pages.GET_URL), html)

    def test_the_code_appears_when_a_store_is_set_with_a_label_in_each_language(self):
        for lang, label in (("en", "Scan to get the app on your phone"), ("ar", "اعمل سكان للكود وحمل ملوخية")):
            html = build_pages.build(lang, self.PLAY_ONLY, self.defaults)
            self.assertEqual(html.count('class="qr"'), 1, lang)
            self.assertIn(label, html)
            qr = html.split('class="qr"')[1].split("</div>\n")[0]
            self.assertIn("<svg", qr)

    def test_the_embedded_code_is_the_one_for_the_get_page(self):
        html = build_pages.build("en", self.PLAY_ONLY, self.defaults)
        self.assertIn(build_pages.qr_svg(build_pages.GET_URL), html)
        self.assertEqual(build_pages.GET_URL, "https://molokheya-app.com/get/")

    def test_the_code_decodes_to_the_get_url(self):
        try:
            import cv2
            import numpy
        except ImportError:
            self.skipTest("OpenCV is not installed, so the code is not decoded here")
        import io
        import segno
        buffer = io.BytesIO()
        segno.make(build_pages.GET_URL, error="m").save(buffer, kind="png", scale=10, border=4, dark="#122016", light="#FFFFFF")
        image = cv2.imdecode(numpy.frombuffer(buffer.getvalue(), numpy.uint8), cv2.IMREAD_COLOR)
        text, _, _ = cv2.QRCodeDetector().detectAndDecode(image)
        self.assertEqual(text, build_pages.GET_URL)

    def test_the_code_is_dark_on_white_with_a_quiet_zone(self):
        svg = build_pages.qr_svg(build_pages.GET_URL)
        self.assertIn("#122016", svg)
        self.assertTrue("#FFFFFF" in svg.upper() or "#FFF\"" in svg.upper(), "the background is white")

    def test_the_get_page_carries_only_the_links_that_are_set(self):
        page = build_pages.build_get(self.PLAY_ONLY)
        self.assertIn(PLAY, page)
        self.assertNotIn("apps.apple.com", page)
        self.assertIn('"appStore": null', page)
        self.assertIn("https://molokheya-app.com/", page)
        self.assertIn('name="robots" content="noindex"', page)
        none = build_pages.build_get(self.NONE)
        self.assertNotIn("play.google.com", none)
        self.assertIn('"play": null', none)

    def test_the_get_page_has_a_link_for_when_scripts_are_off(self):
        self.assertIn("<noscript>", build_pages.build_get(self.NONE))

    def test_the_get_page_loads_the_router_that_is_tested_in_node(self):
        self.assertIn("get.js", build_pages.build_get(self.NONE))
        self.assertIn("MolokheyaGet.pick(", build_pages.build_get(self.NONE))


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
        for source in ("/", "/ar/", "/index.html", "/ar/index.html", "/get/", "/get/index.html"):
            self.assertIn(source, no_cache, source)

    def test_the_real_logo_is_in_the_nav_and_the_footer_not_a_plus_placeholder(self):
        for lang in ("en", "ar"):
            html = build_pages.build(lang, STORES, self.defaults)
            self.assertEqual(html.count('class="logo-mark"'), 2, lang)
            self.assertRegex(html, r'<a href="#top" class="logo"><img class="logo-mark" src="(\.\./)?assets/logo-160\.png\?v=[0-9a-f]{8}"')
            self.assertNotIn('<i aria-hidden="true">+</i>', html)
            self.assertEqual(html.count('class="sign-logo"'), 1, "a big logo hangs on the hero sign")
        self.assertTrue(os.path.exists(os.path.join(ROOT, "landing", "assets", "logo-160.png")))

    def test_the_logo_is_a_circle_like_the_apps(self):
        css = open(os.path.join(ROOT, "landing", "home.css"), encoding="utf-8").read()
        for selector in (".logo-mark", ".foot-brand .logo-mark", ".sign-logo"):
            rule = css.split(selector + " {")[1].split("}")[0]
            self.assertIn("border-radius: 50%", rule, selector)

    def test_committed_get_page_matches_the_generator(self):
        with open(os.path.join(HERE, "stores.json"), encoding="utf-8") as f:
            stores = json.load(f)
        committed = open(os.path.join(ROOT, "landing", "get", "index.html"), encoding="utf-8").read()
        self.assertEqual(committed, build_pages.build_get(stores),
                         "landing/get/index.html is stale: run python3 tools/landing_page/build_pages.py")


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
