import dataclasses
import datetime as dt
import json
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

import figures
import motion
import plan
import render
import templates


def _chrome_or_none():
    try:
        return render.find_chrome()
    except SystemExit:
        return None


CHROME = _chrome_or_none()
FFMPEG = shutil.which("ffmpeg") and shutil.which("ffprobe")
REASON = "needs Chrome (set CHROME) and ffmpeg to build and probe a video"


class Maths(unittest.TestCase):
    def test_easings_start_at_zero_end_at_one_and_overshoot_where_they_should(self):
        for ease in (motion.ease_out_cubic, motion.ease_out_back, motion.ease_out_bounce):
            self.assertAlmostEqual(ease(0), 0, places=6)
            self.assertAlmostEqual(ease(1), 1, places=6)
        self.assertGreater(max(motion.ease_out_back(u / 100) for u in range(101)), 1.05, "a pop overshoots before it settles")
        self.assertLessEqual(max(motion.ease_out_cubic(u / 100) for u in range(101)), 1.0)
        self.assertEqual(motion.clamp(-3, 0, 1), 0)
        self.assertEqual(motion.clamp(4, 0, 1), 1)

    def infos(self):
        cls = ["brand-logo", "signboard", "head", "support", "sticker", "sticker", "sticker", "tagp", "tagp", "tagp", "foot-item"]
        parents = [None, None, None, None, None, None, None, 4, 5, 6, None]
        return [{"i": i, "parent": p, "cls": c} for i, (c, p) in enumerate(zip(cls, parents))]

    def test_every_part_has_a_start_time_before_the_last_two_seconds(self):
        start = motion.schedule(self.infos(), 8.0)
        self.assertEqual(sorted(start), list(range(11)))
        for i, t in start.items():
            self.assertGreaterEqual(t, 0)
            self.assertLessEqual(t, 8.0 - 2.0, i)

    def test_parts_arrive_in_reading_order_and_nested_parts_after_their_parent(self):
        start = motion.schedule(self.infos(), 8.0)
        self.assertEqual(start[0], 0.0, "the logo drops in first")
        tops = [start[i] for i in (1, 2, 3, 4, 5, 6)]
        self.assertEqual(tops, sorted(tops))
        self.assertEqual(len(set(tops)), len(tops), "no two parts land on the same frame")
        for child, parent in ((7, 4), (8, 5), (9, 6)):
            self.assertGreater(start[child], start[parent] + 0.4, child)

    def test_a_long_page_still_finishes_arriving_in_time(self):
        many = [{"i": i, "parent": None, "cls": "row"} for i in range(40)]
        start = motion.schedule(many, 8.0)
        self.assertLessEqual(max(start.values()), 6.0)

    def test_state_before_during_and_after_the_entrance(self):
        info = {"i": 4, "parent": None, "cls": "sticker"}
        before = motion.part_state(info, t=0.1, start=1.0, idle=False, phase=0.0)
        self.assertEqual(before["alpha"], 0)
        mid = motion.part_state(info, t=1.2, start=1.0, idle=False, phase=0.0)
        self.assertTrue(0 < mid["alpha"] <= 1)
        self.assertNotEqual(mid["angle"], 0, "stickers spin in")
        after = motion.part_state(info, t=3.0, start=1.0, idle=False, phase=0.0)
        self.assertEqual((after["alpha"], after["scale"], after["dx"], after["dy"], after["angle"]), (1, 1.0, 0, 0, 0))

    def test_idle_motion_floats_a_sticker_but_not_a_headline(self):
        sticker = {"i": 4, "parent": None, "cls": "sticker"}
        head = {"i": 2, "parent": None, "cls": "head"}
        ys = {round(motion.part_state(sticker, t=t, start=0.5, idle=True, phase=0.0)["dy"], 3) for t in (3.0, 3.5, 4.0, 4.5)}
        self.assertGreater(len(ys), 1, "the sticker floats")
        self.assertEqual({motion.part_state(head, t=t, start=0.5, idle=True, phase=0.0)["dy"] for t in (3.0, 4.0, 5.0)}, {0})

    def test_price_tags_pulse_once_late_like_a_till(self):
        tag = {"i": 7, "parent": 4, "cls": "tagp"}
        scales = [motion.part_state(tag, t=t / 10, start=1.0, idle=True, phase=0.5)["scale"] for t in range(30, 80)]
        self.assertGreater(max(scales), 1.08)
        self.assertEqual(motion.part_state(tag, t=3.0, start=1.0, idle=True, phase=0.5)["scale"], 1.0)
        calm = [motion.part_state(tag, t=t / 10, start=1.0, idle=False, phase=0.5)["scale"] for t in range(30, 80)]
        self.assertEqual(set(calm), {1.0})

    def test_a_hero_picture_pushes_in_and_stickers_wobble(self):
        fig = {"i": 3, "parent": None, "cls": "hero-fig"}
        self.assertEqual(motion.part_state(fig, t=7.9, start=0.5, idle=False, phase=0.0)["push"], 1.0)
        self.assertGreater(motion.part_state(fig, t=7.9, start=0.5, idle=True, phase=0.0)["push"], 1.08)
        sticker = {"i": 4, "parent": None, "cls": "sticker"}
        angles = {round(motion.part_state(sticker, t=t, start=0.5, idle=True, phase=0.2)["angle"], 3) for t in (3.0, 3.6, 4.2, 4.8)}
        self.assertGreater(len(angles), 1)
        self.assertLess(max(abs(a) for a in angles), 2.0)

    def test_the_camera_pushes_in_slowly(self):
        self.assertEqual(motion.camera_zoom(0.0, 8.0), 1.0)
        self.assertGreater(motion.camera_zoom(8.0, 8.0), 1.03)
        self.assertLess(motion.camera_zoom(8.0, 8.0), 1.08)


class Fixture(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.campaign = dataclasses.replace(plan.load_campaign(), launch=dt.date(2026, 12, 1))
        cls.dishes = figures.load_dishes()
        cls.by_id = {p.id: p for p in cls.campaign.posts}


@unittest.skipUnless(CHROME, "needs Chrome")
class Layers(Fixture):
    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls.tmp = tempfile.TemporaryDirectory()
        post = cls.by_id["cd-06"]
        html = templates.build_html(post, "en", "story", cls.dishes)
        cls.scene = motion.prepare(html, templates.SIZES["story"], CHROME, cls.tmp.name)
        cls.still = render.render_html(html, Path(cls.tmp.name) / "still.png", templates.SIZES["story"], CHROME)

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def test_the_page_is_split_into_parts_that_stay_inside_the_canvas(self):
        self.assertGreaterEqual(len(self.scene.layers), 8)
        for layer in self.scene.layers:
            x, y = layer.pos
            w, h = layer.image.size
            self.assertGreaterEqual(x, 0)
            self.assertGreaterEqual(y, 0)
            self.assertLessEqual(x + w, 1080)
            self.assertLessEqual(y + h, 1920)
            self.assertEqual(layer.image.mode, "RGBA")

    def test_at_time_zero_no_part_is_on_screen(self):
        from PIL import ImageChops
        frame = self.scene.frame(0.0, idle=False, zoom=False)
        self.assertIsNone(ImageChops.difference(frame.convert("RGB"), self.scene.background.convert("RGB")).getbbox())

    def test_once_everything_has_arrived_the_frame_is_the_still_post(self):
        from PIL import Image, ImageChops, ImageStat
        frame = self.scene.frame(7.9, idle=False, zoom=False).convert("RGB")
        still = Image.open(self.still).convert("RGB")
        diff = ImageChops.difference(frame, still)
        mean = sum(ImageStat.Stat(diff).mean) / 3
        self.assertLess(mean, 1.5, "the parts rebuild the post (mean difference %.2f)" % mean)

    def test_the_picture_changes_while_the_parts_arrive(self):
        from PIL import ImageChops
        a, b, c = (self.scene.frame(t, idle=True, zoom=True).convert("RGB") for t in (0.8, 1.6, 2.4))
        self.assertIsNotNone(ImageChops.difference(a, b).getbbox())
        self.assertIsNotNone(ImageChops.difference(b, c).getbbox())


@unittest.skipUnless(CHROME and FFMPEG, REASON)
class Video(Fixture):
    def probe(self, path):
        out = subprocess.run(["ffprobe", "-v", "error", "-count_frames", "-show_streams", "-show_format", "-of", "json", str(path)],
                             capture_output=True, text=True, check=True).stdout
        return json.loads(out)

    def test_a_motion_video_is_1080x1920_h264_eight_seconds_silent_and_30fps(self):
        with tempfile.TemporaryDirectory() as out:
            path = render.build_video(self.by_id["cd-06"], "en", Path(out), self.dishes)
            info = self.probe(path)
            video = [s for s in info["streams"] if s["codec_type"] == "video"]
            self.assertEqual(len(video), 1)
            self.assertEqual((video[0]["width"], video[0]["height"], video[0]["codec_name"], video[0]["pix_fmt"]),
                             (1080, 1920, "h264", "yuv420p"))
            self.assertEqual(video[0]["r_frame_rate"], "30/1")
            self.assertEqual([s for s in info["streams"] if s["codec_type"] == "audio"], [])
            self.assertTrue(7.8 <= float(info["format"]["duration"]) <= 8.3, info["format"]["duration"])
            self.assertEqual([p.name for p in path.parent.iterdir()], ["video.mp4"], "no frames or partial files left")

    def test_a_recipe_video_is_three_scenes_of_the_same_length_in_total(self):
        with tempfile.TemporaryDirectory() as out:
            path = render.build_video(self.by_id["w2-1"], "ar", Path(out), self.dishes)
            self.assertTrue(7.8 <= float(self.probe(path)["format"]["duration"]) <= 8.3)

    def test_the_scenes_of_each_kind(self):
        self.assertEqual(motion.scenes(self.by_id["w2-1"]), [(0, 3.0), (2, 3.0), (3, 2.0)])
        self.assertEqual(motion.scenes(self.by_id["cd-06"]), [(0, 8.0)])


if __name__ == "__main__":
    unittest.main()
