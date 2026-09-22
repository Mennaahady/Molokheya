import '../l10n/app_localizations.dart';

/// Nutrition figures with their unit in the reader's own language.
///
/// Same reason as [formatCostEgp] and [formatWeightKg]: a Latin unit after
/// a number inside an RTL paragraph is reordered. The space between them
/// is a neutral with digits on one side and Latin on the other, so it
/// resolves to the paragraph direction, the two become separate
/// left-to-right runs, and those lay out right to left. Arabic rendered
/// "kcal 1450" and "g 19" on every recipe's nutrition table.
///
/// The space is the whole bug. '75g' on the meal cards has no space, so
/// there is no neutral to resolve and the digits and the letter stay one
/// run. That is why a screen could show correct grams in one widget and
/// reversed grams in another, and why this survived months of use.
///
/// The Arabic units are the ones this repo already settled on: جم and مجم
/// appear in the arb's own nutrition labels, and سعرة حرارية is what
/// social/render_cards.py prints on the cards. A card and the app are read
/// side by side, so they must not write the same figure two ways.
///
/// Each takes the already-formatted number rather than a num, because the
/// callers disagree about precision and rounding on purpose. In
/// particular, recipe figures go through formatQuantity and deliberately
/// not formatCookingQuantity: quarter-step fraction glyphs belong on a
/// tablespoon, never on a calorie count.
String formatKcal(AppLocalizations l10n, String amount) => l10n.kcalAmount(amount);

String formatGrams(AppLocalizations l10n, String amount) => l10n.gramsAmount(amount);

String formatMilligrams(AppLocalizations l10n, String amount) =>
    l10n.milligramsAmount(amount);
