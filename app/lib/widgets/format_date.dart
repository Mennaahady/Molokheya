import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// A short date ("23 Sep 2026") in the reader's own language.
///
/// `DateFormat.yMMMd()` with no locale formats in intl's default, which is
/// English, so the Arabic app showed "Sep 23, 2026" on the progress dialog
/// and every history row (tester screenshot, 2026-09-23). The month name
/// now follows the app locale. Digits stay Western: the rest of the app
/// writes 2034 جنيه and 4 أفراد with them, and a date is not the place to
/// switch.
String formatShortDate(BuildContext context, DateTime date) {
  final locale = Localizations.localeOf(context).toString();
  return (DateFormat.yMMMd(locale)..useNativeDigits = false).format(date);
}
