/// Formats an EGP amount for display — rounded to the nearest whole pound
/// (an estimate is never precise to the piaster, so showing decimals would
/// be false precision), plain-string idiom matching how
/// subscription_screen.dart already shows prices, not a locale-aware
/// currency formatter.
String formatCostEgp(num egp) => '${egp.round()} EGP';
