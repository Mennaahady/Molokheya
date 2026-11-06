import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/localization/locale_controller.dart';
import '../core/theme/app_theme.dart';

/// A compact one-tap language switch for the app bar — the full AR/EN
/// segmented control on Settings is still there for anyone who wants a
/// more deliberate place to change it, but this puts the same choice one
/// tap away from anywhere, since it's a setting people reach for often.
/// Shows the *other* language's own name (tapping it is "switch to this"),
/// the same convention almost every app's language switcher uses.
class LanguageToggleButton extends ConsumerWidget {
  const LanguageToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeControllerProvider) ?? const Locale('en');
    final isArabic = locale.languageCode == 'ar';
    final nextLocale = Locale(isArabic ? 'en' : 'ar');
    final label = isArabic ? 'English' : 'عربي';

    // The ink-outlined pill the landing page's nav uses for its language link.
    return TextButton(
      onPressed: () =>
          ref.read(localeControllerProvider.notifier).setLocale(nextLocale),
      style: TextButton.styleFrom(
        foregroundColor: AppTheme.darkColor,
        backgroundColor: Colors.white,
        minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        side: const BorderSide(color: AppTheme.darkColor, width: 2),
        shape: const StadiumBorder(),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }
}
