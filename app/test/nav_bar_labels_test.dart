import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/l10n/app_localizations.dart';

// A bottom-nav label that wraps is the most-seen layout bug in the app:
// it sits in the bottom fifth of every screen, in every screenshot, on
// every store listing. "Shopping List" wrapped to two lines on a real
// iPhone while the other four tabs stayed on one.
//
// This measures the labels against the width they actually get. Flutter's
// NavigationBar puts each destination in an Expanded with no horizontal
// padding and a labelPadding of only EdgeInsets.only(top: 4), so a label's
// budget is exactly the bar width divided by the number of tabs.
//
// It has to load the real typeface. flutter_test otherwise substitutes a
// fixed-width face much wider than IBM Plex Sans Arabic, which makes every
// measurement here meaningless — and in the wrong direction, so the test
// would pass on a device and fail in CI or vice versa.

// The narrow end of what the app has to work on. Android is 88% of
// Egyptian handsets and 375 is the width the cost-figure wrap was found
// at, so it is the number this project already measures against.
const double _narrowPhone = 375;

// Five is the premium bar: Meals, Planner, Shopping, Profile, Molokheya+.
// A free account drops Profile and gets more room, so five is the case
// that has to fit.
const int _tabs = 5;

// Measured at the default text scale. 375 is already narrower than the
// iPhone the bug was found on (393pt, a 78.6px tab), so the margin this
// budget leaves is the margin a real device gets and then some. It is not
// generous: "Shopping List" needed 76.4px and lost by 1.4.

Future<void> _loadRealFont() async {
  final loader = FontLoader('IBM Plex Sans Arabic');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    loader.addFont(
      File('assets/fonts/IBMPlexSansArabic-$weight.ttf')
          .readAsBytes()
          .then((bytes) => ByteData.view(Uint8List.fromList(bytes).buffer)),
    );
  }
  await loader.load();
}

double _labelWidth(String text, {required bool selected, required TextDirection direction}) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      // Mirrors AppTheme.navigationBarTheme.labelTextStyle exactly. If that
      // style changes, change it here: the point of this test is that the
      // two agree.
      style: TextStyle(
        fontFamily: 'IBM Plex Sans Arabic',
        fontSize: 12,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
      ),
    ),
    textDirection: direction,
  )..layout();
  return painter.width;
}

void main() {
  const budget = _narrowPhone / _tabs;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadRealFont();
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    test('every nav label fits one line in ${locale.languageCode}', () {
      final l10n = lookupAppLocalizations(locale);
      final direction =
          locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr;
      final labels = {
        'tabHome': l10n.tabHome,
        'tabPlanner': l10n.tabPlanner,
        'tabShoppingList': l10n.tabShoppingList,
        'tabNutrition': l10n.tabNutrition,
        'tabMolokheyaPlus': l10n.tabMolokheyaPlus,
      };

      final tooWide = <String>[];
      labels.forEach((key, text) {
        // Selected is the wide case: the style goes to w700.
        final width = _labelWidth(text, selected: true, direction: direction);
        if (width > budget) {
          tooWide.add('$key "$text" ${width.toStringAsFixed(1)}px');
        }
      });

      expect(
        tooWide,
        isEmpty,
        reason: 'wraps to two lines in a ${budget.toStringAsFixed(1)}px tab: '
            '${tooWide.join(', ')}',
      );
    });
  }
}
