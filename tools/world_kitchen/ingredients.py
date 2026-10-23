"""The 21 ingredients the Egyptian catalogue does not have.

Prices come from docs/superpowers/specs/2026-10-21-world-kitchen-prices.md.
Nutrition is per 100 g of the form the recipe weighs (canned goods drained,
pasta dry, banana peeled), from standard reference tables, and is labelled
`standard_reference_estimate` like the existing 88 records. Spices with no
reference value (sumac, seven spice, zaatar) say `estimate_similar_spice`.
"""

TAG_KEYS = [
    "contains_milk", "contains_lactose", "contains_gluten", "contains_wheat",
    "contains_egg", "contains_sesame", "contains_peanuts", "contains_tree_nuts",
    "contains_soy", "contains_fish", "contains_shellfish", "contains_red_meat",
    "contains_poultry", "contains_alcohol", "contains_pork",
]

REVIEWED = "2026-10-21"
SOURCED = "carrefour_talabat_egypt_2026_10"
ESTIMATED = "estimated_2026_egypt_retail"


def _tags(on=(), vegan=True, vegetarian=True):
    tags = {k: (k in on) for k in TAG_KEYS}
    tags["is_vegan"] = vegan
    tags["is_vegetarian"] = vegetarian
    tags["is_halal"] = True
    return tags


def _n(cal, protein, carbs, fat, sat, fiber, sugar, sodium):
    return {
        "calories": cal, "protein_g": protein, "carbs_g": carbs, "fat_g": fat,
        "sat_fat_g": sat, "fiber_g": fiber, "sugar_g": sugar, "sodium_mg": sodium,
    }


def _ing(id, ar, en, category, unit, unit_type, grams, nutrition, price, tags,
         stores, note, nutrition_source="standard_reference_estimate",
         estimated_price=False):
    return {
        "id": id,
        "name_ar": ar,
        "name_en": en,
        "category": category,
        "default_unit": unit,
        "unit_type": unit_type,
        "common_store_type_ids": stores,
        "grams_per_unit": grams,
        "nutrition_per_100g": nutrition,
        "tags": tags,
        "nutrition_source": nutrition_source,
        "nutrition_status": "calculated",
        "nutrition_reviewed_date": REVIEWED,
        "price_egp_per_100g": price,
        "price_source": ESTIMATED if estimated_price else SOURCED,
        "price_status": "draft",
        "price_reviewed_date": REVIEWED,
        "price_note": note,
    }


SUPER = ["spinneys", "carrefour", "metro_market", "kazyon"]
SPICE = ["spice_shop_attar", "spinneys", "carrefour"]

INGREDIENTS = [
    _ing("pasta_spaghetti", "سباجتي", "Spaghetti", "breadGrain", "g", "weight", {},
         _n(371, 13, 74.7, 1.5, 0.3, 3.2, 2.7, 6), 3.75,
         _tags({"contains_gluten", "contains_wheat"}), SUPER,
         "400 g at 14.99 (Lametna), 14.50 (El-Maleka). Dry weight."),
    _ing("tuna_canned", "تونة معلبة", "Canned Tuna", "pantry", "can", "count", {"can": 140},
         _n(198, 29.1, 0, 8.2, 1.3, 0, 0, 354), 43,
         _tags({"contains_fish"}, vegan=False, vegetarian=False), SUPER,
         "185 g tin at 55.00 to 64.99, about 60; 140 g drained per tin."),
    _ing("mozzarella", "جبنة موتزاريلا", "Mozzarella", "dairy", "g", "weight", {},
         _n(300, 22.2, 2.2, 22.4, 13.2, 0, 1.0, 627), 17,
         _tags({"contains_milk", "contains_lactose"}, vegan=False), SUPER,
         "Shredded: 250 g at 39.99, 500 g at 85.00."),
    _ing("olive_oil", "زيت زيتون", "Olive Oil", "pantry", "tbsp", "volume",
         {"tsp": 4.5, "tbsp": 13.5, "cup": 216},
         _n(884, 0, 0, 100, 13.8, 0, 0, 2), 72, _tags(), SUPER,
         "500 ml extra virgin at 326.99 to 329.50; density 0.916."),
    _ing("apple", "تفاح", "Apple", "produce", "piece", "count", {"piece": 180},
         _n(52, 0.3, 13.8, 0.2, 0, 2.4, 10.4, 1), 8, _tags(),
         ["souk_khodary", "spinneys", "carrefour"], "Local apple 500 g at 37.50."),
    _ing("banana", "موز", "Banana", "produce", "piece", "count", {"piece": 120},
         _n(89, 1.1, 22.8, 0.3, 0.1, 2.6, 12.2, 1), 9.5, _tags(),
         ["souk_khodary", "spinneys", "carrefour"],
         "Balady 500 g at 30.00 with the peel; 9.5 per 100 g peeled."),
    _ing("tortilla_wrap", "خبز تورتيلا", "Tortilla Wrap", "breadGrain", "piece", "count",
         {"piece": 40}, _n(312, 8.2, 51.6, 8.0, 2.8, 2.9, 3.4, 640), 12.5,
         _tags({"contains_gluten", "contains_wheat"}), SUPER,
         "Breadway 450 g at 54.95; piece 40 g, from 8 pieces for 320 g."),
    _ing("kidney_beans_canned", "فاصوليا حمراء معلبة", "Canned Kidney Beans", "legume",
         "can", "count", {"can": 240}, _n(120, 8.0, 21.4, 0.5, 0.1, 6.5, 1.7, 250), 17,
         _tags(), SUPER, "400 g can at 37.99 to 42.99; about 240 g drained."),
    _ing("sweet_corn_canned", "ذرة حلوة معلبة", "Canned Sweet Corn", "pantry",
         "can", "count", {"can": 250}, _n(78, 2.5, 17, 1.0, 0.2, 2.5, 3.5, 200), 17,
         _tags(), SUPER, "400 g can at 42.50 to 46.50; about 250 g drained."),
    _ing("paprika", "بابريكا", "Paprika", "spice", "tsp", "volume", {"tsp": 2.5, "tbsp": 7.5},
         _n(282, 14.1, 54.0, 12.9, 2.1, 34.9, 10.3, 68), 26.5, _tags(), SPICE,
         "Haj Arafa 100 g at 26.50."),
    _ing("cinnamon_ground", "قرفة مطحونة", "Ground Cinnamon", "spice", "tsp", "volume",
         {"tsp": 2.6, "tbsp": 7.8}, _n(247, 4, 80.6, 1.2, 0.3, 53.1, 2.2, 10), 33,
         _tags(), SPICE, "Haj Arafa 250 g at 82.50."),
    _ing("soy_sauce", "صلصة الصويا", "Soy Sauce", "pantry", "tbsp", "volume",
         {"tsp": 6, "tbsp": 18}, _n(53, 8.1, 4.9, 0.6, 0.1, 0.8, 0.4, 5493), 38,
         _tags({"contains_soy", "contains_wheat", "contains_gluten"}), SUPER,
         "Zumra dark 150 ml at 67.50; density 1.2."),
    _ing("ginger_fresh", "زنجبيل طازج", "Fresh Ginger", "produce", "tsp", "volume",
         {"tsp": 2, "tbsp": 6}, _n(80, 1.8, 17.8, 0.75, 0.2, 2.0, 1.7, 13), 17, _tags(),
         ["souk_khodary", "spinneys", "carrefour"], "500 g at 85.00. Grated."),
    _ing("sesame_oil", "زيت سمسم", "Sesame Oil", "pantry", "tsp", "volume",
         {"tsp": 4.5, "tbsp": 13.5}, _n(884, 0, 0, 100, 14.2, 0, 0, 0), 65,
         _tags({"contains_sesame"}), SUPER, "Presto 250 ml at 149.50; density 0.92."),
    _ing("sumac", "سماق", "Sumac", "spice", "tsp", "volume", {"tsp": 2, "tbsp": 6},
         _n(240, 4, 50, 7, 1.2, 25, 2, 10), 38, _tags(), SPICE,
         "Haj Arafa 250 g at 95.00. Nutrition estimated from similar spices.",
         nutrition_source="estimate_similar_spice"),
    _ing("seven_spice", "سبع بهارات", "Seven Spice", "spice", "tsp", "volume",
         {"tsp": 2, "tbsp": 6}, _n(270, 9, 66, 5, 1, 30, 2, 40), 35, _tags(), SPICE,
         "Haj Arafa 100 g at 35.00. Nutrition estimated from similar spices.",
         nutrition_source="estimate_similar_spice"),
    _ing("turmeric", "كركم", "Turmeric", "spice", "tsp", "volume", {"tsp": 3, "tbsp": 9},
         _n(354, 7.8, 64.9, 9.9, 3.1, 21, 3.2, 38), 77, _tags(), SPICE,
         "Rehana 70 g at 53.99. Only pack found."),
    _ing("oregano_dried", "أوريجانو مجفف", "Dried Oregano", "spice", "tsp", "volume",
         {"tsp": 1, "tbsp": 3}, _n(265, 9, 68.9, 4.3, 1.6, 42.5, 4.1, 25), 245, _tags(),
         SPICE, "Bab Elsham 20 g at 48.99. Only pack found."),
    _ing("basil_dried", "ريحان مجفف", "Dried Basil", "spice", "tsp", "volume",
         {"tsp": 0.7, "tbsp": 2}, _n(233, 23, 47.8, 4.1, 2.2, 37.7, 1.7, 76), 130,
         _tags(), SPICE, "Bab Elsham 15 g at 45.50 or 19.50; the pages disagree, low end used."),
    _ing("mint_fresh", "نعناع طازج", "Fresh Mint", "produce", "bunch", "count", {"bunch": 40},
         _n(44, 3.3, 8.4, 0.7, 0.2, 6.8, 0, 30), 14, _tags(),
         ["souk_khodary"], "No retail listing; priced like parsley.",
         estimated_price=True),
    _ing("zaatar", "زعتر (خلطة)", "Zaatar Blend", "spice", "tbsp", "volume",
         {"tsp": 2, "tbsp": 6}, _n(330, 11, 42, 14, 2, 18, 3, 1900), 45,
         _tags({"contains_sesame"}), SPICE,
         "No listing for the mixed spice; the 14.99 found is fresh thyme. Estimate.",
         nutrition_source="estimate_similar_spice", estimated_price=True),
]

IDS = {i["id"] for i in INGREDIENTS}
assert len(INGREDIENTS) == 21 and len(IDS) == 21
