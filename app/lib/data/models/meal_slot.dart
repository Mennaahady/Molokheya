import 'enums.dart';

/// A time-of-day meal slot, used to distribute daily nutrition targets and
/// to decide which recipes are reasonable to suggest for which part of the
/// day. Kept separate from [MealCategory] deliberately — Molokheya's
/// recipe categories (breakfast/mainDish/side/soupStew/dessert) describe
/// what a dish *is*, not which meal time it belongs to.
enum MealSlot { breakfast, lunch, dinner, snacks }

String mealSlotId(MealSlot slot) => slot.name;

MealSlot mealSlotFromId(String id) => MealSlot.values.firstWhere(
      (s) => s.name == id,
      orElse: () => MealSlot.lunch,
    );

/// Which meal slots a recipe category is reasonable to appear in — a
/// flexible many-to-many mapping rather than one fixed slot per category,
/// since e.g. a soup or a side dish is equally at home at lunch or dinner.
const Map<MealCategory, List<MealSlot>> mealSlotsForCategory = {
  MealCategory.breakfast: [MealSlot.breakfast],
  MealCategory.mainDish: [MealSlot.lunch, MealSlot.dinner],
  MealCategory.side: [MealSlot.lunch, MealSlot.dinner],
  MealCategory.soupStew: [MealSlot.lunch, MealSlot.dinner],
  MealCategory.dessert: [MealSlot.snacks, MealSlot.dinner],
};
