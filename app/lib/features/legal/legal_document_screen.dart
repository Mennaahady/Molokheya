import 'package:flutter/material.dart';

import '../../widgets/gradient_app_bar.dart';
import '../../widgets/textured_scaffold.dart';

/// One heading + body pair within a legal document — plain text, no
/// markdown parsing needed since [LegalDocumentScreen] renders the
/// structure directly.
class LegalSection {
  final String heading;
  final String body;

  const LegalSection(this.heading, this.body);
}

/// Renders a full legal document (Terms of Service, Privacy Policy) as a
/// plain scrollable in-app page — no network fetch, no external hosting
/// dependency, so it's always readable even if a hosted copy is ever
/// unreachable. See legal_content.dart for the actual text.
class LegalDocumentScreen extends StatelessWidget {
  final String title;
  final String lastUpdated;
  final String intro;
  final List<LegalSection> sections;

  const LegalDocumentScreen({
    super.key,
    required this.title,
    required this.lastUpdated,
    required this.intro,
    required this.sections,
  });

  @override
  Widget build(BuildContext context) {
    return TexturedScaffold(
      appBar: GradientAppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            lastUpdated,
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Text(intro, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 20),
          for (final section in sections) ...[
            Text(
              section.heading,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(section.body, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 18),
          ],
        ],
      ),
    );
  }
}
