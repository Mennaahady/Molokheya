import '../l10n/app_localizations.dart';

/// Formats a body weight for display, with the unit in the reader's own
/// language.
///
/// Takes [l10n] rather than hard-coding ' kg', for the same reason
/// [formatCostEgp] takes it. A Latin unit after a number inside an RTL
/// paragraph gets reordered: the space between them is a neutral, and with
/// digits on one side and a Latin run on the other the algorithm resolves
/// it to the paragraph direction, which splits the two into separate
/// left-to-right runs and then lays them out right to left. Arabic rendered
/// "kg 60", the unit in front of its own number, on the profile dashboard
/// and every progress stat.
///
/// Note that the adjacent gram figures ('75g', '40g') were never affected:
/// with no space there is no neutral to resolve, so the digits and the
/// letter stay one run. The space is the whole bug, which is why this was
/// easy to miss on a screen that otherwise looked right.
///
/// The Arabic unit كجم is strongly right-to-left, so nothing is reordered
/// and the number keeps its place. It is also what the arb already used in
/// every weight *label* — only the values were hard-coded, so Arabic was
/// showing كجم and kg on the same card.
///
/// [decimals] is 1 everywhere a measurement is shown, and 0 on the
/// dashboard's headline weight, which is deliberately coarse. [signed]
/// prefixes a gain with '+'; a loss already carries its own minus. The
/// sign stays with the digits under bidi, being a European terminator
/// next to European numbers.
String formatWeightKg(
  AppLocalizations l10n,
  num kg, {
  int decimals = 1,
  bool signed = false,
}) {
  final value = decimals == 0 ? kg.round().toString() : kg.toStringAsFixed(decimals);
  return l10n.weightAmountKg('${signed && kg > 0 ? '+' : ''}$value');
}
