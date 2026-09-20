import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import 'legal_content.dart';
import 'legal_document_screen.dart';

class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return LegalDocumentScreen(
      title: l10n.termsOfServiceLabel,
      lastUpdated: legalLastUpdated,
      intro: termsOfServiceIntro,
      contactEmail: legalContactEmail,
      contactLabel: l10n.legalContactCta,
      sections: termsOfServiceSections,
    );
  }
}
