"""Every number on a campaign post, read from the catalog.

A post that says "Koshari, 21 EGP" is making a claim a stranger can check against
the app. The figures come from the same generator the landing page uses
(tools/landing_page/build_data.py), which reads the seed catalog, so a post cannot
disagree with the app or the site, and the day the catalog changes the posts change
with it. Nothing on a post is typed.

The nutrition gate from the recipe cards applies here too: a dish whose calorie
figure counts a whole frying bath is held back from every public card, so it is
held back from every post.
"""

from dataclasses import dataclass

import paths  # noqa: F401  (puts social/ and tools/landing_page/ on sys.path)

import build_data
import render_cards


@dataclass(frozen=True)
class Dish:
    id: str
    en: str
    ar: str
    cost: int
    kcal: int
    protein: int
    carbs: int
    fat: int
    tags: tuple


def load_dishes():
    """The dishes that have anime art, by id."""
    rows = build_data.planner_rows(build_data.load_meals(), build_data.art_ids(build_data.ANIME_DIR))
    return {r["id"]: Dish(id=r["id"], en=r["en"], ar=r["ar"], cost=r["cost"], kcal=r["kcal"],
                          protein=r["protein"], carbs=r["carbs"], fat=r["fat"], tags=tuple(r["tags"]))
            for r in rows}


def price(lang, cost):
    """21 EGP in English, 21 جنيه in Arabic. Western digits in both."""
    return "%d %s" % (cost, "جنيه" if lang == "ar" else "EGP")


def week_total(dishes):
    return sum(d.cost for d in dishes)


def held_back(ids):
    """The ids the nutrition gate would keep off a public card, in the order given."""
    meals, ing_index = render_cards.load()
    by_id = {m["id"]: m for m in meals}
    out = []
    for dish_id in ids:
        if dish_id not in by_id:
            raise ValueError("no meal %r in the catalog" % dish_id)
        if render_cards.unverified_nutrition(by_id[dish_id], ing_index):
            out.append(dish_id)
    return out


def check_figures(campaign, dishes):
    """Problems that would put a missing or held-back dish on a post. Empty means clean."""
    problems = []
    shown = [(post.id, dish_id) for post in campaign.posts for dish_id in post.dishes]
    for post_id, dish_id in shown:
        if dish_id not in dishes:
            problems.append("%s: dish %s has no catalog row with art" % (post_id, dish_id))
    meals, ing_index = render_cards.load()
    by_id = {m["id"]: m for m in meals}
    for post_id, dish_id in shown:
        meal = by_id.get(dish_id)
        if meal is not None and render_cards.unverified_nutrition(meal, ing_index):
            problems.append("%s: dish %s is held back by the nutrition gate" % (post_id, dish_id))
    return problems
