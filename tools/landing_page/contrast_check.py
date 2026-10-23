#!/usr/bin/env python3
"""WCAG contrast for the colour pairs the landing page actually uses.

    python3 tools/landing_page/contrast_check.py

The brand doc measures contrast this way (docs/BRAND_IDENTITY.md). Small text
needs 4.5:1, large or bold text 3:1. Cream on the brand green is about 4.4:1,
so it is only allowed for large text; small copy on the green band is white.
"""

import os
import re
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))

DARK, SURFACE, PRIMARY = "#122016", "#FBF6EF", "#1E8449"
GREEN_TEXT, GOLD, CREAM, WHITE, RED = "#1C7A43", "#F4C542", "#FFF8EE", "#FFFFFF", "#CE1126"
MUTED, LEDE = "#5C5A4E", "#36443A"


def luminance(hex_colour):
    channels = [int(hex_colour[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    lin = [c / 12.92 if c <= 0.03928 else ((c + 0.055) / 1.055) ** 2.4 for c in channels]
    return 0.2126 * lin[0] + 0.7152 * lin[1] + 0.0722 * lin[2]


def ratio(fg, bg):
    a, b = sorted((luminance(fg), luminance(bg)), reverse=True)
    return (a + 0.05) / (b + 0.05)


# (text, background, minimum ratio, where it is used)
PAIRS = [
    (DARK, SURFACE, 4.5, "body text on the page"),
    (LEDE, SURFACE, 4.5, "hero lede"),
    (MUTED, SURFACE, 4.5, "fine print"),
    (GREEN_TEXT, SURFACE, 4.5, "green words on a light surface"),
    (WHITE, PRIMARY, 4.5, "small copy on the green band"),
    (CREAM, PRIMARY, 3.0, "large or bold headings on the green band"),
    (CREAM, DARK, 4.5, "text on the sign and board"),
    (GOLD, DARK, 4.5, "gold on the sign and board"),
    (DARK, GOLD, 4.5, "dark on gold tags and chips"),
    (RED, CREAM, 4.5, "error text"),
]


class Contrast(unittest.TestCase):
    def test_pairs_clear_their_minimum(self):
        for fg, bg, minimum, where in PAIRS:
            self.assertGreaterEqual(ratio(fg, bg), minimum, "%s: %s on %s" % (where, fg, bg))

    def test_cream_on_green_is_only_for_large_text(self):
        self.assertLess(ratio(CREAM, PRIMARY), 4.5)

    def test_green_band_body_text_is_white_in_the_stylesheet(self):
        css = open(os.path.join(ROOT, "landing", "home.css"), encoding="utf-8").read()
        self.assertTrue(re.search(r"\.band\.green\s*\{[^}]*color:\s*#FFFFFF", css),
                        ".band.green must set color: #FFFFFF in landing/home.css")


def css_rules():
    css = open(os.path.join(ROOT, "landing", "home.css"), encoding="utf-8").read()
    css = re.sub(r"/\*.*?\*/", "", css, flags=re.S)
    return [(sel.strip(), body) for sel, body in re.findall(r"([^{}]+)\{([^{}]*)\}", css)]


class TextOnGreen(unittest.TestCase):
    """Cream (4.4:1) and gold (2.9:1) both fail on the brand green for small text; white passes."""

    def test_gold_is_under_the_minimum_on_green(self):
        self.assertLess(ratio(GOLD, PRIMARY), 3.0)

    def test_no_rule_sets_cream_or_gold_text_on_a_solid_green_background(self):
        bad = [sel for sel, body in css_rules()
               if re.search(r"background:\s*var\(--primary-green\)\s*;", body)
               and re.search(r"(^|;|\s)color:\s*var\(--(cream|accent-gold)\)", body)]
        self.assertEqual(bad, [], "use #FFFFFF for text on the brand green")

    def test_green_band_and_card_header_labels_are_white(self):
        rules = dict(css_rules())
        for sel in (".band.green .eyebrow", ".idcard .hd span"):
            self.assertIn(sel, rules, sel)
            self.assertTrue(re.search(r"color:\s*#FFFFFF", rules[sel]), "%s must be #FFFFFF" % sel)


if __name__ == "__main__":
    unittest.main()
