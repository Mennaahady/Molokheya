"""The brand mark is a circle everywhere it is drawn: the recipe cards, the videos, the store graphic."""

import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from PIL import Image, ImageDraw  # noqa: E402

import brand  # noqa: E402

ICON = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "landing", "assets", "icon.png")


class Circle(unittest.TestCase):
    def test_the_icon_is_masked_to_a_circle(self):
        icon = brand.rounded_icon(ICON, 200)
        self.assertEqual(icon.size, (200, 200))
        self.assertEqual(icon.getpixel((100, 100))[3], 255, "the centre is solid")
        for corner in ((3, 3), (196, 3), (3, 196), (196, 196), (20, 20)):
            self.assertEqual(icon.getpixel(corner)[3], 0, "outside the circle at %s" % (corner,))
        for edge in ((2, 100), (197, 100), (100, 2), (100, 197)):
            self.assertGreater(icon.getpixel(edge)[3], 200, "the circle reaches the edge at %s" % (edge,))

    def test_the_lockup_draws_the_round_mark(self):
        strip = Image.new("RGBA", (600, 160), (0, 0, 0, 0))
        brand.logo_lockup(strip, ImageDraw.Draw(strip), 20, 20, size=100, on_dark=True, rtl=False, icon_path=ICON)
        self.assertEqual(strip.getpixel((30, 30))[3], 0, "a rounded square would be solid here, a circle is not")
        self.assertGreater(strip.getpixel((70, 70))[3], 0, "its centre is drawn")


if __name__ == "__main__":
    unittest.main()
