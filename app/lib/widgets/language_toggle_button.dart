import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/localization/locale_controller.dart';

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

    return TextButton(
      onPressed: () => ref.read(localeControllerProvider.notifier).setLocale(nextLocale),
      style: TextButton.styleFrom(foregroundColor: Colors.white),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
    );
  }
}
