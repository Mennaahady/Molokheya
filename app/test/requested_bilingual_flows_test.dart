import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/ingredient.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/repositories/brand_price_repository.dart';
import 'package:molokheya/data/services/auth_service.dart';
import 'package:molokheya/features/auth/forgot_password_dialog.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'package:molokheya/widgets/ingredient_brand_prices.dart';

class RecoveryFake extends Fake implements AuthService {
  int calls = 0;
  String? email, language;
  final pending = Completer<void>();
  @override
  Future<void> sendPasswordReset(
      {required String email, required String languageCode}) {
    calls++;
    this.email = email;
    language = languageCode;
    return pending.future;
  }
}

Widget shell(String language, Widget child) => MaterialApp(
      locale: Locale(language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: child),
    );

void main() {
  final catalog = BrandPriceCatalog.fromJson(
      jsonDecode(File('assets/data/brand_prices.json').readAsStringSync())
          as Map<String, dynamic>);
  for (final language in ['en', 'ar']) {
    testWidgets(
        '$language recovery validates email, prevents duplicate sends and confirms generically',
        (tester) async {
      final fake = RecoveryFake();
      await tester.pumpWidget(ProviderScope(
          overrides: [authServiceProvider.overrideWithValue(fake)],
          child: shell(
              language, const ForgotPasswordDialog(initialEmail: 'invalid'))));
      await tester.pumpAndSettle();
      final l10n = AppLocalizations.of(
          tester.element(find.byType(ForgotPasswordDialog)))!;
      expect(find.text(l10n.authForgotPassword), findsOneWidget);
      await tester.tap(find.text(l10n.authResetSend));
      await tester.pumpAndSettle();
      expect(find.text(l10n.authInvalidEmail), findsOneWidget);
      expect(fake.calls, 0);
      await tester.enterText(find.byType(TextFormField), 'person@example.com');
      await tester.tap(find.text(l10n.authResetSend));
      await tester.pump();
      expect(fake.calls, 1);
      expect(fake.email, 'person@example.com');
      expect(fake.language, language);
      expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull);
      fake.pending.complete();
      await tester.pumpAndSettle();
      expect(find.text(l10n.authResetSentMessage), findsOneWidget);
      expect(find.text(l10n.authResetDone), findsOneWidget);
    });

    testWidgets('$language recovery displays localized network errors',
        (tester) async {
      final fake = RecoveryFake();
      await tester.pumpWidget(ProviderScope(
          overrides: [authServiceProvider.overrideWithValue(fake)],
          child: shell(language,
              const ForgotPasswordDialog(initialEmail: 'person@example.com'))));
      await tester.pumpAndSettle();
      final l10n = AppLocalizations.of(
          tester.element(find.byType(ForgotPasswordDialog)))!;
      await tester.tap(find.text(l10n.authResetSend));
      await tester.pump();
      fake.pending
          .completeError(FirebaseAuthException(code: 'network-request-failed'));
      await tester.pumpAndSettle();
      expect(find.text(l10n.authResetNetworkError), findsOneWidget);
      expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNotNull);
    });

    testWidgets(
        '$language brand cards stay open while scrolling and keep the simplified layout',
        (tester) async {
      const cumin = Ingredient(
          id: 'cumin',
          nameAr: 'كمون',
          nameEn: 'Cumin',
          category: IngredientCategory.spice,
          defaultUnit: 'g',
          unitType: UnitType.weight,
          commonStoreTypeIds: []);
      const meal = Meal(
          id: 'fixture',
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
      final recipeScroll = ScrollController();
      await tester.pumpWidget(ProviderScope(
          overrides: [
            brandPriceCatalogProvider.overrideWith((ref) async => catalog),
          ],
          child: shell(
              language,
              ListView.builder(
                controller: recipeScroll,
                itemCount: 30,
                itemBuilder: (_, index) => index == 0
                    ? const IngredientBrandPrices(
                        meal: meal, ingredientsById: {'cumin': cumin})
                    : const SizedBox(height: 150),
              ))));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ExpansionTile));
      await tester.pumpAndSettle();
      recipeScroll.jumpTo(2000);
      await tester.pumpAndSettle();
      expect(find.byType(ExpansionTile), findsNothing);
      recipeScroll.jumpTo(0);
      await tester.pumpAndSettle();
      expect(find.text(language == 'ar' ? 'كمون' : 'Cumin'), findsOneWidget);
      await tester.tap(find.text(language == 'ar' ? 'كمون' : 'Cumin'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).last, const Offset(0, 350));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.close), findsOneWidget);
      await tester.dragFrom(
          tester.getCenter(find.text(language == 'ar' ? 'كمون' : 'Cumin').last),
          const Offset(0, 350));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.close), findsOneWidget);
      expect(find.byType(Chip), findsNothing);
      expect(find.byType(DropdownButtonFormField<String>), findsNothing);
      expect(find.text(language == 'ar' ? 'الحاج عرفة' : 'Haj Arafa'),
          findsOneWidget);
      expect(find.text(language == 'ar' ? 'الكمية: 250 جم' : 'Quantity: 250 g'),
          findsOneWidget);
      final cards = tester.widgetList<Card>(find.byType(Card)).toList();
      expect(cards, isNotEmpty);
      expect(
          cards.every(
              (card) => card.margin == const EdgeInsets.only(bottom: 16)),
          isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      recipeScroll.dispose();
    });
  }
}
