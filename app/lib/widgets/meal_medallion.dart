import 'package:flutter/material.dart';

import '../data/models/enums.dart';
import 'category_labels.dart';

/// The round category mark shown for a meal: a tinted disc in the
/// category's accent colour with that category's icon centred in it.
///
/// Used at both ends of the card-to-detail [Hero] flight (see
/// [mealMedallionHeroTag]), which is why the icon is sized from the box
/// it's actually given rather than from [size]: during the flight Hero
/// hands this widget an animating rect, and a hard-coded icon size would
/// stay put while the disc around it grew. [size] is only the resting
/// size at each end.
///
/// Deliberately not a per-dish drawing — only a handful of the catalog's
/// meals could have hand-drawn art, so the rest would fall back to a
/// generic picture and the set would read as inconsistent. Every meal has
/// a category, so every meal gets the same quality of mark.
class MealMedallion extends StatelessWidget {
  final MealCategory category;
  final double size;

  const MealMedallion({super.key, required this.category, this.size = 52});

  @override
  Widget build(BuildContext context) {
    final color = colorForMealCategory(category);
    return SizedBox(
      width: size,
      height: size,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final diameter = constraints.biggest.shortestSide;
          return DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.15),
            ),
            child: Center(
              child: Icon(
                iconForMealCategory(category),
                color: color,
                size: diameter * 0.46,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Shared [Hero] tag for a meal's medallion, so the mark on a meal card
/// flies into the detail screen's header instead of both ends popping.
///
/// Keyed on the meal id alone: a given meal appears at most once per list
/// screen, so two heroes never share a tag in one subtree (which Flutter
/// treats as an error).
String mealMedallionHeroTag(String mealId) => 'meal-medallion-$mealId';
