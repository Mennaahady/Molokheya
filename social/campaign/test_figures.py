import dataclasses
import unittest

import figures
import plan


class Figures(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.dishes = figures.load_dishes()
        cls.campaign = plan.load_campaign()

    def test_values_match_the_catalog(self):
        self.assertEqual(self.dishes["koshari"].cost, 21)
        self.assertEqual(self.dishes["koshari"].kcal, 717)
        self.assertEqual(self.dishes["fattah"].cost, 52)
        self.assertEqual(self.dishes["ful_medames"].cost, 8)
        self.assertEqual(set(self.dishes), set(self.campaign.circle))

    def test_dish_names_in_both_languages(self):
        self.assertEqual(self.dishes["koshari"].en, "Koshari")
        self.assertEqual(self.dishes["koshari"].ar, "كشري")

    def test_price_text(self):
        self.assertEqual(figures.price("en", 21), "21 EGP")
        self.assertEqual(figures.price("ar", 21), "21 جنيه")
        self.assertTrue(figures.price("ar", 1234).startswith("1234"))

    def test_week_total(self):
        board = [self.dishes[i] for i in ("koshari", "ful_medames", "taameya", "om_ali", "molokhia_chicken")]
        self.assertEqual(figures.week_total(board), 104)
        self.assertEqual(figures.week_total([]), 0)

    def test_held_back_dish_is_caught(self):
        self.assertEqual(figures.held_back(["kahk"]), ["kahk"])
        self.assertEqual(figures.held_back(["koshari", "kahk", "fattah"]), ["kahk"])
        self.assertEqual(figures.held_back([]), [])

    def test_an_unknown_id_is_an_error_not_a_pass(self):
        with self.assertRaises(ValueError) as ctx:
            figures.held_back(["no_such_dish"])
        self.assertIn("no_such_dish", str(ctx.exception))

    def test_a_held_back_dish_on_a_post_fails_the_check(self):
        bad = dataclasses.replace(
            self.campaign,
            posts=(plan.Post("x-1", "later", 8, "dish", 1, ("kahk",), False, 1),))
        problems = figures.check_figures(bad, self.dishes)
        self.assertTrue(any("x-1" in p and "kahk" in p and "held back" in p for p in problems), problems)

    def test_a_dish_with_no_art_row_fails_the_check(self):
        bad = dataclasses.replace(
            self.campaign,
            posts=(plan.Post("x-2", "later", 8, "dish", 1, ("ghost",), False, 1),))
        problems = figures.check_figures(bad, self.dishes)
        self.assertTrue(any("x-2" in p and "ghost" in p for p in problems), problems)

    def test_real_campaign_passes(self):
        self.assertEqual(figures.check_figures(self.campaign, self.dishes), [])


if __name__ == "__main__":
    unittest.main()
