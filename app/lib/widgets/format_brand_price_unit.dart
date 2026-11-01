import '../l10n/app_localizations.dart';

/// Convert catalog unit identifiers at the localization boundary.
String formatBrandPriceUnit(AppLocalizations l10n, String unitKey) =>
    switch (unitKey) {
      'kg' => l10n.brandPricesKg,
      'l' => l10n.brandPricesLitre,
      _ => l10n.brandPricesPiece,
    };
