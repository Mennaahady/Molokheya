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


if __name__ == "__main__":
    unittest.main()
