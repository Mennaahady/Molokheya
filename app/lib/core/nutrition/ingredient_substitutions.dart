/// One substitution option: swap the original ingredient for
/// [substituteIngredientId]. [mayChangeTasteOrTexture] flags swaps that are
/// nutritionally reasonable but noticeably different to eat (e.g. honey for
/// sugar) versus a near-drop-in replacement (e.g. ghee for butter).
class IngredientSubstitutionOption {
  final String substituteIngredientId;
  final bool mayChangeTasteOrTexture;

  const IngredientSubstitutionOption({
    required this.substituteIngredientId,
    this.mayChangeTasteOrTexture = false,
  });
}

/// A small, deliberately limited, hand-curated table of common, genuinely
/// reasonable ingredient swaps — not automatically derived from any
/// similarity heuristic, and not meant to cover every ingredient. Keyed by
/// the original ingredient id. Every substitute id here must already exist
/// in the ingredient catalog; recalculated nutrition/tags for a substituted
/// recipe always come from [RecipeNutritionCalculator]/
/// [AllergenDerivationService] run against the swapped ingredient — never
/// hand-typed here.
const Map<String, List<IngredientSubstitutionOption>> ingredientSubstitutions = {
  'butter': [
    IngredientSubstitutionOption(substituteIngredientId: 'vegetable_oil', mayChangeTasteOrTexture: true),
    IngredientSubstitutionOption(substituteIngredientId: 'ghee_samna'),
  ],
  'ghee_samna': [
    IngredientSubstitutionOption(substituteIngredientId: 'vegetable_oil', mayChangeTasteOrTexture: true),
    IngredientSubstitutionOption(substituteIngredientId: 'butter'),
  ],
  'sugar': [
    IngredientSubstitutionOption(substituteIngredientId: 'honey', mayChangeTasteOrTexture: true),
  ],
  'rice': [
    IngredientSubstitutionOption(substituteIngredientId: 'freekeh', mayChangeTasteOrTexture: true),
    IngredientSubstitutionOption(substituteIngredientId: 'bulgur', mayChangeTasteOrTexture: true),
  ],
  'wheat_berries': [
    IngredientSubstitutionOption(substituteIngredientId: 'bulgur'),
    IngredientSubstitutionOption(substituteIngredientId: 'freekeh'),
  ],
  'pasta_macaroni': [
    IngredientSubstitutionOption(substituteIngredientId: 'orzo_pasta'),
  ],
};
