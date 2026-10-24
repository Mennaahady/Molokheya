import dataclasses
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
        silent = dataclasses.replace(self.by_id["lw-02"], video=False)
        with tempfile.TemporaryDirectory() as out:
            with self.assertRaises(ValueError):
                render.build_video(silent, "en", Path(out), self.dishes)

    def test_every_post_is_a_video(self):
        self.assertEqual([p.id for p in self.campaign.posts if not p.video], [])


if __name__ == "__main__":
    unittest.main()
