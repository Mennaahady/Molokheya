import os
import tempfile
import unittest

from PIL import Image

import build_images


class ResizeAll(unittest.TestCase):
    def test_sizes_and_names(self):
        with tempfile.TemporaryDirectory() as src, tempfile.TemporaryDirectory() as dst:
            Image.new("RGB", (1440, 1440), (200, 180, 120)).save(os.path.join(src, "x.jpg"))
            written = build_images.resize_all(src, dst)
            self.assertEqual(sorted(os.path.basename(p) for p in written), ["x-360.jpg", "x.jpg"])
            for name, size in (("x.jpg", 720), ("x-360.jpg", 360)):
                with Image.open(os.path.join(dst, name)) as im:
                    self.assertEqual(im.size, (size, size), name)
                    self.assertEqual(im.format, "JPEG", name)


class Logo(unittest.TestCase):
    def test_a_small_copy_of_the_app_icon_for_the_page(self):
        with tempfile.TemporaryDirectory() as d:
            src = os.path.join(d, "icon.png")
            Image.new("RGBA", (512, 512), (30, 132, 73, 255)).save(src)
            out = build_images.make_logo(src, os.path.join(d, "logo-160.png"))
            with Image.open(out) as im:
                self.assertEqual((im.size, im.format), ((160, 160), "PNG"))
            self.assertLess(os.path.getsize(out), 40000)

    def test_the_committed_logo_is_the_app_icon_at_160px(self):
        path = os.path.join(build_images.ROOT, "landing", "assets", "logo-160.png")
        with Image.open(path) as im:
            self.assertEqual(im.size, (160, 160))


if __name__ == "__main__":
    unittest.main()
