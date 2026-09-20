import '../l10n/app_localizations.dart';

/// Formats an EGP amount for display, rounded to the nearest whole pound.
/// An estimate is never precise to the piaster, so decimals would be false
/// precision.
///
/// Takes [l10n] rather than hard-coding the unit. The string used to be
/// '$amount EGP' in every locale, which put a Latin run after a number
/// inside an RTL paragraph: bidi then reorders it and Arabic rendered
/// "EGP 1103", with the unit in front of its own number. At four figures
/// that stops being merely wrong and becomes unreadable. The Arabic unit
/// جنيه is strongly right-to-left, so nothing is reordered and the number
/// keeps its place.
///
/// The app was already inconsistent with itself before this: the Arabic
/// arb says جنيه in budgetMealFinderAmountLabel and
/// nutritionBudgetAmountLabel, and the social cards in social/ use جنيه in
/// Arabic and EGP in English. This brings every cost surface into line
/// with both.
String formatCostEgp(AppLocalizations l10n, num egp) =>
    l10n.costAmountEgp(egp.round().toString());
