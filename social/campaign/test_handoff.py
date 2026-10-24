import dataclasses
import datetime as dt
import json
import os
import re
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import cli
import figures
import handoff
import plan
import posts_copy
import render
import review
import rules

LAUNCH = dt.date(2026, 12, 1)
CHANNELS = ("instagram", "tiktok", "facebook")
STARRED = None      # every post is a video now; kept as a name so the checks below read the same


class Fixture(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        base = plan.load_campaign()
        cls.campaign = dataclasses.replace(base, launch=LAUNCH)
        cls.undated = base
        cls.dishes = figures.load_dishes()
        cls.by_id = {p.id: p for p in cls.campaign.posts}

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name) / "render"
        self.dest = Path(self.tmp.name) / "handoff"
        for rel in handoff.expected_files(self.campaign, self.root):
            rel.parent.mkdir(parents=True, exist_ok=True)
            rel.write_bytes(b"fake " + str(rel).encode())
        for post in self.campaign.posts:
            render.record(self.root, post, self.dishes)

    def approved(self):
        review.build(self.campaign, self.root, self.dishes)
        handoff.approve(self.campaign, self.root, self.dishes)

    def write(self, **kw):
        return handoff.write(self.campaign, self.root, self.dest, self.dishes, **kw)


class Digest(Fixture):
    def test_digest_changes_when_a_file_changes(self):
        before = handoff.digest(self.root)
        self.assertEqual(before, handoff.digest(self.root))
        target = next(iter(handoff.expected_files(self.campaign, self.root)))
        target.write_bytes(b"different")
        self.assertNotEqual(before, handoff.digest(self.root))

    def test_digest_changes_when_a_file_is_renamed(self):
        before = handoff.digest(self.root)
        target = self.root / "cd-06" / "en" / "feed.png"
        target.rename(target.with_name("other.png"))
        self.assertNotEqual(before, handoff.digest(self.root))


class Approval(Fixture):
    def test_approve_refuses_without_a_launch_date(self):
        with self.assertRaises(plan.LaunchDateMissing):
            handoff.approve(self.undated, self.root, self.dishes)

    def test_approve_records_the_launch_date_digest_and_posts(self):
        review.build(self.campaign, self.root, self.dishes)
        path = handoff.approve(self.campaign, self.root, self.dishes)
        data = json.loads(path.read_text())
        self.assertEqual(data["launch"], "2026-12-01")
        self.assertEqual(data["digest"], handoff.digest(self.root))
        self.assertEqual(data["posts"], [p.id for p in self.campaign.posts])
        self.assertEqual(data["content"], handoff.content_digest(self.campaign, self.dishes))

    def test_approve_refuses_when_the_rules_fail(self):
        review.build(self.campaign, self.root, self.dishes)
        with mock.patch.object(rules, "check_all", return_value=["cd-04 en: broken"]):
            with self.assertRaises(handoff.HandoffRefused) as raised:
                handoff.approve(self.campaign, self.root, self.dishes)
        self.assertIn("cd-04 en: broken", str(raised.exception))
        self.assertFalse((self.root / "approved.json").exists())

    def test_approve_refuses_when_something_was_not_rendered(self):
        (self.root / "cd-06" / "ar" / "vertical.png").unlink()
        review.build(self.campaign, self.root, self.dishes)
        with self.assertRaises(handoff.HandoffRefused) as raised:
            handoff.approve(self.campaign, self.root, self.dishes)
        self.assertIn("cd-06", str(raised.exception))


class WhatWasReviewed(Fixture):
    """Approving freezes what the review sheet showed, rendered from the copy as it is now."""

    def refused(self):
        with self.assertRaises(handoff.HandoffRefused) as raised:
            handoff.approve(self.campaign, self.root, self.dishes)
        return str(raised.exception)

    def test_approve_refuses_before_any_review(self):
        self.assertIn("review", self.refused())

    def test_approve_refuses_when_the_render_changed_after_the_review_sheet(self):
        review.build(self.campaign, self.root, self.dishes)
        (self.root / "cd-07" / "en" / "feed.png").write_bytes(b"rendered again after the sheet")
        self.assertIn("review", self.refused())

    def test_approve_refuses_when_the_copy_changed_after_the_review_sheet(self):
        review.build(self.campaign, self.root, self.dishes)
        with mock.patch.dict(posts_copy.COPY["cd-06"]["en"], {"caption": "Edited after review. Join the waitlist."}):
            self.assertIn("review", self.refused())

    def test_approve_refuses_without_a_render_manifest(self):
        (self.root / render.MANIFEST).unlink()
        review.build(self.campaign, self.root, self.dishes)
        self.assertIn("render", self.refused())

    def test_approve_refuses_a_post_rendered_from_older_copy(self):
        with mock.patch.dict(posts_copy.COPY["cd-07"]["en"], {"head": "A different\nheadline."}):
            review.build(self.campaign, self.root, self.dishes)
            message = self.refused()
        self.assertIn("cd-07", message)
        self.assertIn("render", message)

    def test_a_failed_render_of_a_post_forgets_its_manifest_entry(self):
        post = self.by_id["cd-06"]
        self.assertIn("cd-06", render.load_manifest(self.root))
        with mock.patch.object(render, "find_chrome", return_value="chrome"), \
                mock.patch.object(render, "render_post", side_effect=render.RenderError("boom")):
            with self.assertRaises(render.RenderError):
                render.render_all(self.campaign, self.root, self.dishes, only=["cd-06"])
        self.assertNotIn("cd-06", render.load_manifest(self.root))
        self.assertIn("cd-05", render.load_manifest(self.root), "other posts keep theirs")
        self.assertEqual(post.id, "cd-06")


class Tamper(Fixture):
    """Hand-off freezes the words and the calendar too, not only the pictures."""

    def setUp(self):
        super().setUp()
        self.approved()

    def refused(self, campaign=None, dishes=None):
        with self.assertRaises(handoff.HandoffRefused) as raised:
            handoff.write(campaign or self.campaign, self.root, self.dest, dishes or self.dishes)
        self.assertFalse(self.dest.exists())
        return str(raised.exception)

    def test_offsets_swapped_after_approval(self):
        posts = tuple(dataclasses.replace(p, offset=0, phase="launch") if p.id == "cd-01"
                      else dataclasses.replace(p, offset=-1, phase="countdown") if p.id == "launch-00" else p
                      for p in self.campaign.posts)
        self.assertIn("changed", self.refused(dataclasses.replace(self.campaign, posts=posts)))

    def test_dishes_shifted_after_approval(self):
        posts = tuple(dataclasses.replace(p, dishes=tuple(reversed(p.dishes))) if p.id == "lw-01" else p for p in self.campaign.posts)
        self.assertIn("changed", self.refused(dataclasses.replace(self.campaign, posts=posts)))

    def test_a_catalog_price_change_after_approval(self):
        pricier = {k: dataclasses.replace(v, cost=v.cost + 50) for k, v in self.dishes.items()}
        self.assertIn("changed", self.refused(dishes=pricier))

    def test_a_caption_edit_after_approval(self):
        with mock.patch.dict(posts_copy.COPY["cd-06"]["en"], {"caption": "Edited later. Join the waitlist."}):
            self.assertIn("changed", self.refused())

    def test_the_rules_run_again_at_handoff(self):
        with mock.patch.object(rules, "check_all", return_value=["cd-05 ar: a rule failed"]):
            self.assertIn("a rule failed", self.refused())

    def test_an_unedited_approval_still_hands_off(self):
        handoff.write(self.campaign, self.root, self.dest, self.dishes)
        self.assertTrue((self.dest / "instagram").exists())


class Refusals(Fixture):
    def test_handoff_refuses_before_approval(self):
        with self.assertRaises(handoff.HandoffRefused) as raised:
            self.write()
        self.assertIn("approve", str(raised.exception))
        self.assertFalse(self.dest.exists())

    def test_handoff_refuses_after_a_file_changes(self):
        self.approved()
        (self.root / "cd-03" / "en" / "feed.png").write_bytes(b"edited after approval")
        with self.assertRaises(handoff.HandoffRefused) as raised:
            self.write()
        self.assertIn("digest", str(raised.exception))
        self.assertFalse(self.dest.exists())

    def test_handoff_refuses_when_a_file_is_missing_or_empty(self):
        self.approved()
        (self.root / "cd-03" / "en" / "feed.png").write_bytes(b"")
        with self.assertRaises(handoff.HandoffRefused) as raised:
            self.write()
        self.assertIn("cd-03", str(raised.exception))
        (self.root / "cd-03" / "en" / "feed.png").unlink()
        with self.assertRaises(handoff.HandoffRefused) as raised:
            self.write()
        self.assertIn("cd-03", str(raised.exception))

    def test_handoff_refuses_when_the_launch_date_changed(self):
        self.approved()
        moved = dataclasses.replace(self.campaign, launch=LAUNCH + dt.timedelta(days=3))
        with self.assertRaises(handoff.HandoffRefused) as raised:
            handoff.write(moved, self.root, self.dest, self.dishes)
        self.assertIn("launch date", str(raised.exception))

    def test_handoff_refuses_a_destination_that_contains_the_render_folder(self):
        self.approved()
        with self.assertRaises(handoff.HandoffRefused) as raised:
            handoff.write(self.campaign, self.root, self.root.parent, self.dishes)
        self.assertIn("contains", str(raised.exception))

    def test_handoff_refuses_a_destination_that_is_a_file(self):
        self.approved()
        self.dest.write_text("a file")
        with self.assertRaises(handoff.HandoffRefused):
            self.write()

    def test_handoff_refuses_a_destination_inside_the_render_folder(self):
        self.approved()
        with self.assertRaises(handoff.HandoffRefused) as raised:
            handoff.write(self.campaign, self.root, self.root / "handoff", self.dishes)
        self.assertIn("inside", str(raised.exception))

    def test_handoff_will_not_write_into_a_folder_it_did_not_make(self):
        self.approved()
        self.dest.mkdir()
        (self.dest / "mine.txt").write_text("keep")
        with self.assertRaises(handoff.HandoffRefused):
            self.write()
        with self.assertRaises(handoff.HandoffRefused):
            self.write(replace=True)
        self.assertTrue((self.dest / "mine.txt").exists())

    def test_replace_swaps_a_previous_handoff(self):
        self.approved()
        self.write()
        (self.dest / "instagram" / "stale.txt").write_text("old")
        self.write(replace=True)
        self.assertFalse((self.dest / "instagram" / "stale.txt").exists())


class Layout(Fixture):
    def setUp(self):
        super().setUp()
        self.approved()
        self.write()

    def names(self, channel, offset, lang):
        folder = self.dest / channel / handoff.day_folder(offset) / lang
        return sorted(p.name for p in folder.iterdir())

    def test_folder_layout_and_names(self):
        self.assertEqual(sorted(p.name for p in self.dest.iterdir() if p.is_dir()), sorted(CHANNELS))
        self.assertEqual(handoff.day_folder(-7), "day-07")
        self.assertEqual(handoff.day_folder(0), "day+00")
        self.assertEqual(handoff.day_folder(1), "day+01")
        want = sorted(handoff.day_folder(p.offset) for p in self.campaign.posts)
        for channel in CHANNELS:
            self.assertEqual(sorted(p.name for p in (self.dest / channel).iterdir() if p.is_dir()), want)
        self.assertEqual(self.names("instagram", -6, "en"), ["caption.txt", "checklist.txt", "feed.png", "story.png", "video.mp4"])
        self.assertEqual(self.names("instagram", -3, "en"), ["caption.txt", "checklist.txt", "feed.png", "story.png", "video.mp4"])
        self.assertEqual(self.names("instagram", 2, "en"), ["caption.txt", "checklist.txt", "feed.png", "story.png", "video.mp4"])
        self.assertEqual(self.names("tiktok", -6, "ar"), ["caption-tiktok.txt", "checklist.txt", "vertical.png", "video.mp4"])
        self.assertEqual(self.names("tiktok", 2, "ar"), ["caption-tiktok.txt", "checklist.txt", "vertical.png", "video.mp4"])

    def test_tiktok_gets_vertical_stills_and_a_video_only_for_starred_posts(self):
        for post in self.campaign.posts:
            for lang in ("en", "ar"):
                tiktok = self.names("tiktok", post.offset, lang)
                stills = [n for n in tiktok if n.startswith("vertical")]
                self.assertEqual(len(stills), post.slides, (post.id, tiktok))
                self.assertIn("video.mp4", tiktok, (post.id, tiktok))
                self.assertFalse([n for n in tiktok if n.startswith("feed")])
                for channel in ("instagram", "facebook"):
                    names = self.names(channel, post.offset, lang)
                    self.assertEqual(len([n for n in names if n.startswith("feed")]), post.slides, (post.id, channel))
                    self.assertIn("video.mp4", names, (post.id, channel))
                    self.assertFalse([n for n in names if n.startswith("vertical")])
                    self.assertEqual(len([n for n in names if n.startswith("story")]), post.slides, (post.id, channel))
                self.assertFalse([n for n in tiktok if n.startswith("story")])

    def test_a_recipe_carousel_keeps_its_slide_order(self):
        names = self.names("instagram", 8, "en")
        self.assertEqual([n for n in names if n.startswith("feed")], ["feed-1.png", "feed-2.png", "feed-3.png", "feed-4.png"])

    def test_instagram_and_facebook_share_one_caption_and_it_carries_the_tags(self):
        post = self.by_id["cd-07"]
        for lang in ("en", "ar"):
            folder = "day-07/%s/caption.txt" % lang
            instagram = (self.dest / "instagram" / folder).read_text(encoding="utf-8")
            facebook = (self.dest / "facebook" / folder).read_text(encoding="utf-8")
            self.assertEqual(instagram, facebook)
            self.assertEqual(instagram.strip(),
                             posts_copy.render_text(post, lang, "caption", self.dishes) + "\n\n" + posts_copy.render_text(post, lang, "tags", self.dishes))

    def test_tiktok_caption_is_short(self):
        for post in self.campaign.posts:
            for lang in ("en", "ar"):
                text = (self.dest / "tiktok" / handoff.day_folder(post.offset) / lang / "caption-tiktok.txt").read_text(encoding="utf-8").strip()
                self.assertLessEqual(len(text), 150, (post.id, lang, len(text)))
                self.assertIn("#", text)
                self.assertNotIn("\n", text)

    def test_tiktok_cut_keeps_the_ask_in_every_post_that_has_one(self):
        for post in self.campaign.posts:
            for lang in ("en", "ar"):
                text = (self.dest / "tiktok" / handoff.day_folder(post.offset) / lang / "caption-tiktok.txt").read_text(encoding="utf-8")
                self.assertIn(handoff._call_sentence(post, lang), text, (post.id, lang))

    def test_tiktok_cut_of_a_recipe_post_is_whole_sentences_then_tags(self):
        for post in self.campaign.posts:
            if post.kind != "recipe":
                continue
            for lang in ("en", "ar"):
                body, tags = handoff.caption_parts(post, lang, self.dishes)
                text = (self.dest / "tiktok" / handoff.day_folder(post.offset) / lang / "caption-tiktok.txt").read_text(encoding="utf-8").strip()
                hook = re.split(r"(?<=[.!?؟])\s+", body.split("\n\n")[0])[0]
                self.assertTrue(text.startswith(hook), (post.id, lang, text))
                self.assertLessEqual(len(text), 150)

    def test_tiktok_checklist_for_a_starred_post_is_the_video_alone(self):
        text = (self.dest / "tiktok" / "day-07" / "en" / "checklist.txt").read_text(encoding="utf-8")
        self.assertIn("video.mp4", text)
        self.assertIn("do not mix", text.lower())
        self.assertNotIn("1. vertical.png", text)

    def test_tiktok_caption_keeps_the_ask_when_it_fits(self):
        text = handoff.tiktok_caption("A week to go. Lots of detail that is long enough to crowd the limit out. Join the waitlist. Link in bio.",
                                      "#Molokheya #EgyptianFood", call="Join the waitlist.")
        self.assertIn("Join the waitlist.", text)
        self.assertLessEqual(len(text), 150)
        self.assertTrue(text.endswith("#Molokheya #EgyptianFood"))

    def test_tiktok_caption_survives_empty_text_and_huge_tags(self):
        self.assertEqual(handoff.tiktok_caption("", "#a"), "#a")
        long_tags = " ".join("#tag%d" % n for n in range(40))
        text = handoff.tiktok_caption("Hello there. Nice.", long_tags)
        self.assertLessEqual(len(text), 150)
        self.assertTrue(text.startswith("Hello there."))

    def test_tiktok_caption_does_not_repeat_a_sentence(self):
        text = handoff.tiktok_caption("Free to start. Free to start. Link in bio.", "#a")
        self.assertEqual(text.count("Free to start."), 1)

    def test_tiktok_caption_never_exceeds_the_limit_on_an_awkward_input(self):
        text = handoff.tiktok_caption("x" * 400, "#a #b")
        self.assertLessEqual(len(text), 150)
        self.assertTrue(text.endswith("#a #b"))

    def test_the_instagram_checklist_names_three_separate_posts_and_which_takes_the_caption(self):
        text = (self.dest / "instagram" / "day-07" / "en" / "checklist.txt").read_text(encoding="utf-8")
        for line in ("Feed post: feed.png", "Story: story.png", "Reel: video.mp4"):
            self.assertIn(line, text)
        self.assertIn("separate posts", text)
        carousel = (self.dest / "instagram" / "day+08" / "en" / "checklist.txt").read_text(encoding="utf-8")
        self.assertIn("Feed carousel: feed-1.png, feed-2.png, feed-3.png, feed-4.png", carousel)
        self.assertIn("Story: story-1.png", carousel)

    def test_checklist_names_the_files_the_caption_and_the_link(self):
        before = (self.dest / "instagram" / "day-07" / "en" / "checklist.txt").read_text(encoding="utf-8")
        self.assertIn("feed.png", before)
        self.assertIn("video.mp4", before)
        self.assertIn("caption.txt", before)
        self.assertIn("waitlist", before.lower())
        self.assertIn("2026-11-24", before)
        self.assertIn("story.png", before)
        self.assertIn("link sticker", before.lower())
        tiktok = (self.dest / "tiktok" / "day-05" / "en" / "checklist.txt").read_text(encoding="utf-8")
        self.assertNotIn("story", tiktok.lower())
        after = (self.dest / "instagram" / "day+01" / "en" / "checklist.txt").read_text(encoding="utf-8")
        self.assertIn("download", after.lower())
        self.assertNotIn("waitlist", after.lower())
        self.assertIn("stores.json", after)
        self.assertIn("link sticker", after.lower())
        self.assertNotIn("stores.json", before)

    def test_no_clock_times_anywhere(self):
        for path in self.dest.rglob("*.txt"):
            self.assertIsNone(re.search(r"\b\d{1,2}:\d{2}\b", path.read_text(encoding="utf-8")), path)


class ReviewSheet(Fixture):
    def test_review_sheet_lists_all_31_posts_and_both_languages(self):
        path = review.build(self.campaign, self.root, self.dishes)
        self.assertEqual(path, self.root / "review.html")
        html = path.read_text(encoding="utf-8")
        for post in self.campaign.posts:
            self.assertIn('data-post="%s"' % post.id, html)
            for lang in ("en", "ar"):
                self.assertIn('data-post="%s" data-lang="%s"' % (post.id, lang), html)
        self.assertEqual(html.count("data-lang="), 62)
        self.assertIn(handoff.digest(self.root)[:12], html)

    def test_review_sheet_shows_the_catalog_value_beside_each_figure(self):
        html = review.build(self.campaign, self.root, self.dishes).read_text(encoding="utf-8")
        koshari = self.dishes["koshari"]
        self.assertIn(figures.price("en", koshari.cost), html)
        self.assertIn("%d kcal" % koshari.kcal, html)

    def test_review_sheet_refuses_without_a_launch_date(self):
        with self.assertRaises(plan.LaunchDateMissing):
            review.build(self.undated, self.root, self.dishes)


class Cli(Fixture):
    def test_cli_check_runs_without_chrome(self):
        old = os.environ.get("CHROME")
        os.environ["CHROME"] = "/nowhere/chrome"
        try:
            self.assertEqual(cli.main(["check"]), 0)
        finally:
            if old is None:
                os.environ.pop("CHROME", None)
            else:
                os.environ["CHROME"] = old

    def test_cli_refuses_to_render_without_a_launch_date(self):
        self.assertEqual(cli.main(["--out", str(self.root), "render", "--only", "cd-07"]), 2)

    def test_cli_render_runs_the_rules_first(self):
        with mock.patch.object(rules, "check_all", return_value=["cd-04 en: broken"]):
            self.assertEqual(cli.main(["--launch", "2026-12-01", "--out", str(self.root), "render", "--only", "cd-07"]), 2)

    def test_cli_turns_a_bad_destination_into_a_refusal_not_a_traceback(self):
        args = ["--launch", "2026-12-01", "--out", str(self.root)]
        self.assertEqual(cli.main(args + ["review"]), 0)
        self.assertEqual(cli.main(args + ["approve"]), 0)
        target = Path(self.tmp.name) / "afile"
        target.write_text("x")
        self.assertEqual(cli.main(args + ["handoff", "--dest", str(target)]), 2)
        (self.root / "approved.json").write_text("{}")
        self.assertEqual(cli.main(args + ["handoff", "--dest", str(self.dest)]), 2)

    def test_cli_turns_a_catalog_failure_into_a_refusal(self):
        with mock.patch.object(figures, "load_dishes", side_effect=OSError("catalog unreadable")):
            self.assertEqual(cli.main(["check"]), 2)

    def test_cli_launch_override_is_checked(self):
        self.assertEqual(cli.main(["--launch", "not-a-date", "check"]), 2)

    def test_the_whole_flow_without_chrome_from_a_fake_render(self):
        out = str(self.root)
        args = ["--launch", "2026-12-01", "--out", out]
        self.assertEqual(cli.main(args + ["review"]), 0)
        self.assertEqual(cli.main(args + ["handoff", "--dest", str(self.dest)]), 2, "not approved yet")
        self.assertEqual(cli.main(args + ["approve"]), 0)
        self.assertEqual(cli.main(args + ["handoff", "--dest", str(self.dest)]), 0)
        self.assertTrue((self.dest / "instagram" / "day-07" / "en" / "feed.png").exists())


class Videos(Fixture):
    def test_build_videos_only_covers_starred_posts(self):
        silent = dataclasses.replace(self.campaign, posts=tuple(dataclasses.replace(p, video=False) for p in self.campaign.posts))
        self.assertEqual(render.build_videos(silent, self.root, self.dishes), [])


if __name__ == "__main__":
    unittest.main()
