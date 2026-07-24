import '../l10n/app_localizations.dart';

String labelForDay(AppLocalizations l10n, String day) {
  switch (day) {
    case 'sun':
      return l10n.daySun;
    case 'mon':
      return l10n.dayMon;
    case 'tue':
      return l10n.dayTue;
    case 'wed':
      return l10n.dayWed;
    case 'thu':
      return l10n.dayThu;
    case 'fri':
      return l10n.dayFri;
    case 'sat':
      return l10n.daySat;
    default:
      return day;
  }
}
