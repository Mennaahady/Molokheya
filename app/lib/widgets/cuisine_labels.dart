import 'package:flutter/material.dart';

import '../data/models/enums.dart';
import '../l10n/app_localizations.dart';

/// The picker order: Egypt first, because it is the app, then the four
/// International Kitchens.
const List<Cuisine> kitchenPickerOrder = [
  Cuisine.egyptian,
  Cuisine.italian,
  Cuisine.mexican,
  Cuisine.asian,
  Cuisine.lebanese,
];

/// A flag for the countries that have one, and a globe for Asian, which is a
/// whole continent of cooking and not a country.
String flagForCuisine(Cuisine cuisine) {
  switch (cuisine) {
    case Cuisine.egyptian:
      return '🇪🇬';
    case Cuisine.italian:
      return '🇮🇹';
    case Cuisine.mexican:
      return '🇲🇽';
    case Cuisine.asian:
      return '🌏';
    case Cuisine.lebanese:
      return '🇱🇧';
  }
}

String labelForCuisine(AppLocalizations l10n, Cuisine cuisine) {
  switch (cuisine) {
    case Cuisine.egyptian:
      return l10n.cuisineEgyptian;
    case Cuisine.italian:
      return l10n.cuisineItalian;
    case Cuisine.mexican:
      return l10n.cuisineMexican;
    case Cuisine.asian:
      return l10n.cuisineAsian;
    case Cuisine.lebanese:
      return l10n.cuisineLebanese;
  }
}

/// "🇮🇹 Italian": the flag and the name together, for chips, headings and
/// dropdown rows.
String flaggedCuisineLabel(AppLocalizations l10n, Cuisine cuisine) =>
    '${flagForCuisine(cuisine)}  ${labelForCuisine(l10n, cuisine)}';

/// The kitchen dropdown, with a flag on every row and Egypt first.
///
/// [value] is the chosen kitchen, or null for "All kitchens" when
/// [includeAll] is set. One widget for every place a kitchen is picked, so
/// the order, the flags and the Asian globe are the same everywhere.
class KitchenDropdown extends StatelessWidget {
  final Cuisine? value;
  final ValueChanged<Cuisine?> onChanged;
  final bool includeAll;

  const KitchenDropdown({
    super.key,
    required this.value,
    required this.onChanged,
    this.includeAll = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return InputDecorator(
      decoration: InputDecoration(
        labelText: l10n.kitchenPickerLabel,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<Cuisine?>(
          value: value,
          isExpanded: true,
          items: [
            for (final cuisine in kitchenPickerOrder)
              DropdownMenuItem<Cuisine?>(
                value: cuisine,
                child: Text(flaggedCuisineLabel(l10n, cuisine)),
              ),
            if (includeAll)
              DropdownMenuItem<Cuisine?>(
                value: null,
                child: Text('🍽️  ${l10n.kitchenAllOption}'),
              ),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}
