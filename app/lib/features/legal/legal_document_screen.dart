import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../widgets/gradient_app_bar.dart';
import '../../widgets/textured_scaffold.dart';

/// One heading + body pair within a legal document — plain text, no
/// markdown parsing needed since [LegalDocumentScreen] renders the
/// structure directly.
class LegalSection {
  final String headingEn;
  final String bodyEn;
  final String headingAr;
  final String bodyAr;

  const LegalSection(this.headingEn, this.bodyEn, this.headingAr, this.bodyAr);

  /// Same `name(languageCode)` idiom the catalogue models use, so a caller
  /// reads the same way whether it is a meal or a clause.
  String heading(String languageCode) => languageCode == 'ar' ? headingAr : headingEn;
  String body(String languageCode) => languageCode == 'ar' ? bodyAr : bodyEn;
}

/// Renders a full legal document (Terms of Service, Privacy Policy) as a
/// plain scrollable in-app page — no network fetch, no external hosting
/// dependency, so it's always readable even if a hosted copy is ever
/// unreachable. See legal_content.dart for the actual text.
class LegalDocumentScreen extends StatelessWidget {
  final String title;
  final List<LegalSection> sections;

  /// Both documents carry their own translated intro and date, so the
  /// screen takes the pair and picks with the same language code it uses
  /// for the sections.
  final String Function(String languageCode) lastUpdated;
  final String Function(String languageCode) intro;

  /// Opens the reader's mail app. The address is never rendered: it lives
  /// in the mailto URI and only becomes visible once a compose window is
  /// open. Printing it as body text put a personal inbox in front of every
  /// scraper that reads the page.
  final String contactEmail;

  /// Label for the button above, e.g. "Contact us".
  final String contactLabel;

  const LegalDocumentScreen({
    super.key,
    required this.title,
    required this.lastUpdated,
    required this.intro,
    required this.sections,
    required this.contactEmail,
    required this.contactLabel,
  });

  Future<void> _openMail() async {
    final uri = Uri(scheme: 'mailto', path: contactEmail);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final languageCode = Localizations.localeOf(context).languageCode;
    return TexturedScaffold(
      appBar: GradientAppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            lastUpdated(languageCode),
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Text(intro(languageCode), style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 20),
          for (final section in sections) ...[
            Text(
              section.heading(languageCode),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(section.body(languageCode), style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 18),
          ],
          const SizedBox(height: 4),
          OutlinedButton.icon(
            onPressed: _openMail,
            icon: const Icon(Icons.mail_outline, size: 18),
            label: Text(contactLabel),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
