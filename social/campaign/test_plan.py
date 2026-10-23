import dataclasses
import datetime as dt
import unittest

import plan

STARRED = {"cd-07", "cd-01", "launch-00"}


class Calendar(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.campaign = plan.load_campaign()
        cls.by_id = {p.id: p for p in cls.campaign.posts}

    def phase(self, name):
        return [p for p in self.campaign.posts if p.phase == name]

    def test_shape(self):
        self.assertEqual([p.offset for p in self.phase("countdown")], [-7, -6, -5, -4, -3, -2, -1])
        self.assertEqual([p.offset for p in self.phase("launch")], [0, 1, 2, 3, 4, 5, 6])
        self.assertEqual(len(self.phase("later")), 9)
        self.assertEqual(len(self.campaign.posts), 23)
        self.assertEqual(len({p.id for p in self.campaign.posts}), 23)
        self.assertEqual(plan.check_shape(self.campaign), [])

    def test_later_posts_fall_on_the_planned_days(self):
        later = {p.id: p.offset for p in self.phase("later")}
        self.assertEqual(later, {"w2-1": 8, "w2-2": 10, "w2-3": 12, "w3-1": 15, "w3-2": 17, "w3-3": 19,
                                 "w4-1": 22, "w4-2": 24, "w4-3": 26})

    def test_dish_appearances_total_54(self):
        self.assertEqual(sum(p.dish_count for p in self.campaign.posts), 54)
        for p in self.campaign.posts:
            self.assertEqual(len(p.dishes), p.dish_count, p.id)

    def test_rotation_holds(self):
        self.assertEqual(plan.check_rotation(self.campaign), [])

    def test_rotation_catches_a_repeat(self):
        bad = dataclasses.replace(
            self.campaign, circle=("a", "b", "c"),
            posts=(plan.Post("x-1", "later", 8, "board", 4, ("a", "b", "c", "a"), False, 1),))
        problems = plan.check_rotation(bad)
        self.assertEqual(len(problems), 1)
        self.assertIn("a", problems[0])
        self.assertIn("x-1", problems[0])

    def test_dates_follow_the_launch_date(self):
        c = dataclasses.replace(self.campaign, launch=dt.date(2026, 12, 1))
        self.assertEqual(plan.post_date(c, self.by_id["cd-07"]), dt.date(2026, 11, 24))
        self.assertEqual(plan.post_date(c, self.by_id["launch-00"]), dt.date(2026, 12, 1))
        self.assertEqual(plan.post_date(c, self.by_id["lw-01"]), dt.date(2026, 12, 2))
        self.assertEqual(plan.post_date(c, self.by_id["w4-3"]), dt.date(2026, 12, 27))
        self.assertEqual(plan.days_to_go(self.by_id["cd-07"]), 7)
        self.assertEqual(plan.days_to_go(self.by_id["cd-01"]), 1)
        self.assertEqual(plan.days_to_go(self.by_id["launch-00"]), 0)
        self.assertEqual(plan.days_to_go(self.by_id["lw-03"]), 0)

    def test_no_launch_date_refuses(self):
        c = dataclasses.replace(self.campaign, launch=None)
        for call in (lambda: plan.post_date(c, self.by_id["cd-07"]), lambda: plan.require_launch(c)):
            with self.assertRaises(plan.LaunchDateMissing) as ctx:
                call()
            self.assertIn("campaign.json", str(ctx.exception))

    def test_launch_date_is_read_from_the_file_as_a_date(self):
        import json, os, tempfile
        with open(plan.CAMPAIGN_JSON, encoding="utf-8") as f:
            raw = json.load(f)
        raw["launch"] = "2026-12-01"
        with tempfile.TemporaryDirectory() as d:
            path = os.path.join(d, "campaign.json")
            with open(path, "w", encoding="utf-8") as f:
                json.dump(raw, f)
            self.assertEqual(plan.load_campaign(path).launch, dt.date(2026, 12, 1))

    def test_recipe_posts_have_four_slides_and_one_dish(self):
        recipes = [p for p in self.campaign.posts if p.kind == "recipe"]
        self.assertEqual({p.id for p in recipes}, {"w2-1", "w3-1", "w4-1"})
        for p in recipes:
            self.assertEqual((p.slides, p.dish_count), (4, 1), p.id)
        for p in self.campaign.posts:
            if p.kind != "recipe":
                self.assertEqual(p.slides, 1, p.id)

    def test_starred_posts(self):
        self.assertEqual({p.id for p in self.campaign.posts if p.video}, STARRED)

    def test_kinds_are_the_nine_the_templates_know(self):
        self.assertEqual({p.kind for p in self.campaign.posts} - plan.KINDS, set())
        self.assertEqual(len(plan.KINDS), 9)


if __name__ == "__main__":
    unittest.main()
