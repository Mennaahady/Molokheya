import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:molokheya/core/theme/app_theme.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/ingredient.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/repositories/brand_price_repository.dart';
import 'package:molokheya/data/services/auth_service.dart';
import 'package:molokheya/features/auth/auth_gate_screen.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'package:molokheya/widgets/ingredient_brand_prices.dart';

class _AuthFake extends Fake implements AuthService {}

const _capture = ValueKey('launch-capture');

/// Set by the Codemagic builds only (`--dart-define=SKIP_GOLDEN=true`). The
/// references were reviewed on Windows and on a GitHub macos-15 runner, and
/// the exact pixel comparison fails on Codemagic's Mac image, whose text
/// rendering differs. Everything else in these tests, tap targets, contrast
/// and overflow, still runs there; the comparison stays on everywhere else.
const _skipGolden = bool.fromEnvironment('SKIP_GOLDEN');

void main() {
  setUpAll(() async {
    final loader = FontLoader('IBM Plex Sans Arabic');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      loader.addFont(
          rootBundle.load('assets/fonts/IBMPlexSansArabic-$weight.ttf'));
    }
    await loader.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));
  Widget shell(String language, double scale, Widget child) => RepaintBoundary(
        key: _capture,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          locale: Locale(language),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, widget) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: widget!,
          ),
          home: child,
        ),
      );
  void phone(WidgetTester tester, double width) {
    tester.view.physicalSize = Size(width, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  for (final language in ['en', 'ar']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
          '$language sign-in at 320px and ${scale}x text is accessible and scrolls',
          (tester) async {
        phone(tester, 320);
        final semantics = tester.ensureSemantics();
        try {
          await tester.pumpWidget(ProviderScope(
              overrides: [authServiceProvider.overrideWithValue(_AuthFake())],
              child: shell(language, scale, const AuthGateScreen())));
          await tester.pumpAndSettle();
          final l10n =
              AppLocalizations.of(tester.element(find.byType(AuthGateScreen)))!;
          // Contrast is read from the rendered pixels inside each text's box. With the
          // screen scrolled down, the hero above is half out of view and its box takes in
          // pixels of the green sign beside it, which the macOS runner then reports as a
          // 4.39 text colour. Checked where the whole hero is on screen instead.
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          await tester.ensureVisible(find.text(l10n.authForgotPassword));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        } finally {
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
          semantics.dispose();
        }
      });
    }
    for (final width in [320.0, 375.0, 768.0]) {
      testWidgets(
          '$language comparison at ${width}px has a reviewed visual contract',
          (tester) async {
        phone(tester, width);
        final semantics = tester.ensureSemantics();
        try {
          final json = jsonDecode(
                  File('assets/data/brand_prices.json').readAsStringSync())
              as Map<String, dynamic>;
          for (final row in json['products'] as List) {
            row['checked_at_utc'] = '2000-01-01T00:00:00Z';
          }
          final catalog = BrandPriceCatalog.fromJson(json);
          const cumin = Ingredient(
              id: 'cumin',
              nameAr: 'كمون',
              nameEn: 'Cumin',
              category: IngredientCategory.spice,
              defaultUnit: 'g',
              unitType: UnitType.weight,
              commonStoreTypeIds: []);
          const meal = Meal(
              id: 'qa-visual',
              nameAr: 'وجبة',
              nameEn: 'Meal',
              category: MealCategory.mainDish,
              prepTimeMin: 1,
              cookTimeMin: 1,
              servingsDefault: 1,
              steps: [],
              ingredients: [
                MealIngredientRef(ingredientId: 'cumin', quantity: 5, unit: 'g')
              ]);
          await tester.pumpWidget(ProviderScope(
              overrides: [
                brandPriceCatalogProvider.overrideWith((ref) async => catalog)
              ],
              child: shell(
                  language,
                  1,
                  const Scaffold(
                      body: SingleChildScrollView(
                          child: IngredientBrandPrices(
                              meal: meal,
                              ingredientsById: {'cumin': cumin}))))));
          await tester.pumpAndSettle();
          await tester.tap(find.byType(ExpansionTile));
          await tester.pumpAndSettle();
          await tester.tap(find.text(language == 'ar' ? 'كمون' : 'Cumin'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          if (!_skipGolden) {
            await expectLater(
                find.byKey(_capture),
                matchesGoldenFile(
                    'goldens/${Platform.operatingSystem}/prices_${language}_${width.toInt()}.png'));
          }
        } finally {
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
          semantics.dispose();
        }
      });
    }
  }
}
