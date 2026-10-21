"""Shape of one hand-written recipe. Cost, nutrition and tags are NOT set here:
app/test/tool_compute_world.dart fills them with the app's own calculators."""

CATEGORIES = {"mainDish", "side", "dessert", "breakfast", "soupStew"}
CUISINES = {"italian", "mexican", "asian", "lebanese"}


def meal(id, cuisine, category, en, ar, desc_en, desc_ar, prep, cook, ingredients,
         steps, servings=4):
    """ingredients: (id, quantity, unit) or (id, quantity, unit, consumed_fraction).
    steps: (arabic, english) pairs, numbered in order."""
    assert cuisine in CUISINES and category in CATEGORIES, id
    refs = []
    for row in ingredients:
        ref = {"ingredient_id": row[0], "quantity": row[1], "unit": row[2]}
        if len(row) == 4:
            ref["consumed_fraction"] = row[3]
        refs.append(ref)
    return {
        "id": id,
        "cuisine": cuisine,
        "name_ar": ar,
        "name_en": en,
        "description_ar": desc_ar,
        "description_en": desc_en,
        "category": category,
        "prep_time_min": prep,
        "cook_time_min": cook,
        "servings_default": servings,
        "ingredients": refs,
        "steps": [
            {"order": n, "text_ar": a, "text_en": e}
            for n, (a, e) in enumerate(steps, start=1)
        ],
    }
