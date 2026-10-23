import json
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

import figures
import plan
import render

FFMPEG = shutil.which("ffmpeg") and shutil.which("ffprobe")


def _chrome_or_none():
    try:
        return render.find_chrome()
    except SystemExit:
        return None


CHROME = _chrome_or_none()
REASON = "needs ffmpeg, ffprobe and Chrome (set CHROME) to build a video"


class Fixture(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        import dataclasses, datetime
        cls.campaign = dataclasses.replace(plan.load_campaign(), launch=datetime.date(2026, 12, 1))
        cls.dishes = figures.load_dishes()
        cls.by_id = {p.id: p for p in cls.campaign.posts}


class Guards(Fixture):
    def test_ffmpeg_missing_gives_a_clear_message(self):
        old = os.environ.get("PATH")
        os.environ["PATH"] = "/nonexistent"
        try:
            with self.assertRaises(SystemExit) as raised:
                render.find_ffmpeg()
            self.assertIn("ffmpeg", str(raised.exception))
        finally:
            os.environ["PATH"] = old

    def test_a_render_with_videos_checks_for_ffmpeg_before_it_shoots_anything(self):
        old = os.environ.get("PATH")
        os.environ["PATH"] = "/nonexistent"
        try:
            with tempfile.TemporaryDirectory() as out:
                with self.assertRaises(SystemExit) as raised:
                    render.render_all(self.campaign, Path(out), self.dishes, only=["cd-07"], videos=True)
                self.assertIn("ffmpeg", str(raised.exception))
                self.assertEqual(list(Path(out).rglob("*")), [], "nothing was rendered")
        finally:
            os.environ["PATH"] = old

    def test_only_starred_posts_get_a_video(self):
        self.assertFalse(self.by_id["lw-02"].video)
        with tempfile.TemporaryDirectory() as out:
            with self.assertRaises(ValueError):
                render.build_video(self.by_id["lw-02"], "en", Path(out), self.dishes)

    def test_fourteen_posts_are_starred(self):
        self.assertEqual([p.id for p in self.campaign.posts if p.video],
                         ["cd-07", "cd-06", "cd-05", "cd-04", "cd-03", "cd-02", "cd-01", "launch-00", "lw-01", "lw-03", "lw-04",
                          "w2-4", "w3-4", "w4-4"])


@unittest.skipUnless(FFMPEG and CHROME, REASON)
class Video(Fixture):
    def probe(self, path):
        out = subprocess.run(["ffprobe", "-v", "error", "-show_streams", "-show_format", "-of", "json", str(path)],
                             capture_output=True, text=True, check=True).stdout
        return json.loads(out)

    def test_video_is_1080x1920_h264_about_eight_seconds_and_silent(self):
        with tempfile.TemporaryDirectory() as out:
            for lang in ("en", "ar"):
                path = render.build_video(self.by_id["cd-07"], lang, Path(out), self.dishes)
                self.assertEqual(path, Path(out) / "cd-07" / lang / "video.mp4")
                info = self.probe(path)
                video = [s for s in info["streams"] if s["codec_type"] == "video"]
                self.assertEqual(len(video), 1)
                self.assertEqual((video[0]["width"], video[0]["height"]), (1080, 1920))
                self.assertEqual(video[0]["codec_name"], "h264")
                self.assertEqual(video[0]["pix_fmt"], "yuv420p")
                self.assertEqual([s for s in info["streams"] if s["codec_type"] == "audio"], [])
                self.assertTrue(7.5 <= float(info["format"]["duration"]) <= 8.5, info["format"]["duration"])
                self.assertEqual([p.name for p in path.parent.iterdir()], ["video.mp4"], "no frames or partial files left behind")

    def test_a_video_for_a_post_that_is_not_the_sign_builds_too(self):
        with tempfile.TemporaryDirectory() as out:
            path = render.build_video(self.by_id["cd-06"], "ar", Path(out), self.dishes)
            info = self.probe(path)
            video = [s for s in info["streams"] if s["codec_type"] == "video"][0]
            self.assertEqual((video["width"], video["height"]), (1080, 1920))
            self.assertTrue(7.5 <= float(info["format"]["duration"]) <= 8.5)

    def test_beats_are_vertical_frames(self):
        from PIL import Image
        with tempfile.TemporaryDirectory() as out:
            for beat in (1, 2, 3):
                png = render.render_beat(self.by_id["launch-00"], "en", beat, Path(out) / ("b%d.png" % beat), self.dishes)
                with Image.open(png) as image:
                    self.assertEqual(image.size, (1080, 1920))


if __name__ == "__main__":
    unittest.main()
