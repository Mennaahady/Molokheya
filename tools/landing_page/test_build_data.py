import os
import tempfile
import unittest

import build_data


class PlannerRows(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.meals = build_data.load_meals()
        cls.ids = build_data.art_ids(build_data.ANIME_DIR)
        cls.rows = build_data.planner_rows(cls.meals, cls.ids)
        cls.by_id = {r["id"]: r for r in cls.rows}

    def test_values_match_recipe_pages(self):
        meals = {m["id"]: m for m in self.meals}
        for row in self.rows:
            m = meals[row["id"]]
            self.assertEqual(row["cost"], round(m["cost_per_serving"]["egp"]), row["id"])
            self.assertEqual(row["kcal"], round(m["nutrition_per_serving"]["calories"]), row["id"])

    def test_pinned_values(self):
        koshari = self.by_id["koshari"]
        self.assertEqual((koshari["cost"], koshari["kcal"]), (21, 717))
        self.assertEqual(koshari["tags"], ["gluten", "vegan", "vegetarian", "wheat"])
        molokhia = self.by_id["molokhia_chicken"]
        self.assertEqual((molokhia["cost"], molokhia["kcal"]), (44, 1155))
        self.assertEqual(molokhia["tags"], ["lactose", "milk", "poultry"])
        self.assertEqual(self.by_id["fattah"]["cost"], 52)
        self.assertEqual(self.by_id["basbousa"]["cost"], 9)

    def test_rows_are_sorted_and_complete(self):
        self.assertEqual([r["id"] for r in self.rows], sorted(self.ids))
        self.assertEqual(len(self.rows), 11)
        for row in self.rows:
            self.assertEqual(
                sorted(row),
                ["ar", "carbs", "cost", "en", "fat", "id", "kcal", "protein", "tags"])

    def test_missing_meal_fails_loudly(self):
        with self.assertRaises(ValueError) as ctx:
            build_data.planner_rows(self.meals, ["koshari", "no_such_dish"])
        self.assertIn("no_such_dish", str(ctx.exception))


class ArtIds(unittest.TestCase):
    def test_art_ids_come_from_directory(self):
        with tempfile.TemporaryDirectory() as d:
            for name in ("b.jpg", "a.jpg", "notes.txt"):
                open(os.path.join(d, name), "wb").close()
            self.assertEqual(build_data.art_ids(d), ["a", "b"])


class DataFile(unittest.TestCase):
    def test_write_data_js_is_deterministic_and_assigns_the_global(self):
        rows = [{"id": "x", "en": "X", "ar": "س", "cost": 1, "kcal": 2,
                 "protein": 3, "carbs": 4, "fat": 5, "tags": ["vegan"]}]
        with tempfile.TemporaryDirectory() as d:
            path = os.path.join(d, "planner-data.js")
            build_data.write_data_js(rows, path)
            first = open(path, encoding="utf-8").read()
            build_data.write_data_js(rows, path)
            self.assertEqual(first, open(path, encoding="utf-8").read())
        self.assertTrue(first.startswith("window.PLANNER_DATA = ["))
        self.assertIn("س", first)


if __name__ == "__main__":
    unittest.main()
