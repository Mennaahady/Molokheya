import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:molokheya/data/models/cooked_meal_entry.dart';
import 'package:molokheya/data/models/enums.dart';
import 'package:molokheya/data/models/meal.dart';
import 'package:molokheya/data/repositories/cooked_meal_repository.dart';
import 'package:molokheya/data/repositories/meal_repository.dart';
import 'package:molokheya/data/repositories/plan_repository.dart' show currentUidProvider;
import 'package:molokheya/data/services/cooked_photo_storage.dart';
import 'package:molokheya/features/history/history_screen.dart';
import 'package:molokheya/l10n/app_localizations.dart';

// 375x812, the same phone the rest of the layout tests use: Android is 88%
// of Egyptian handsets and the history row now carries a photo, "Cook again"
// and an overflow menu all on one line.
const Size _phone = Size(375, 812);

Meal _meal(String id, String nameEn) => Meal(
      id: id,
      nameAr: nameEn,
      nameEn: nameEn,
      category: MealCategory.mainDish,
      prepTimeMin: 20,
      cookTimeMin: 50,
      servingsDefault: 4,
      steps: const [],
      ingredients: const [],
    );

Uint8List _jpeg() {
  final image = img.Image(width: 64, height: 64);
  for (var y = 0; y < 64; y++) {
    for (var x = 0; x < 64; x++) {
      image.setPixelRgb(x, y, x * 4, y * 4, 128);
    }
  }
  return img.encodeJpg(image);
}

/// Records what it was asked to delete, so a test can assert that removing an
/// entry really did reach for its photo rather than only its document.
class _RecordingRepository implements CookedMealRepository {
  final List<CookedMealEntry> deleted = [];

  @override
  Future<void> deleteEntry(String uid, CookedMealEntry entry) async => deleted.add(entry);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _app({
  required List<CookedMealEntry> entries,
  required List<Meal> meals,
  CookedMealRepository? repository,
  Uint8List? photoBytes,
}) =>
    ProviderScope(
      overrides: [
        mealsProvider.overrideWith((ref) async => meals),
        cookedMealsProvider.overrideWith((ref) => Stream.value(entries)),
        currentUidProvider.overrideWithValue('uid1'),
        cookedPhotoProvider.overrideWith((ref, path) async => photoBytes),
        if (repository != null) cookedMealRepositoryProvider.overrideWithValue(repository),
      ],
      child: const MaterialApp(
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: HistoryScreen(),
      ),
    );

/// Specifically the user's photo, and not the app's own texture and icon
/// assets, which TexturedScaffold paints behind every screen.
final _photoFinder = find.byWidgetPredicate((w) => w is Image && w.image is MemoryImage);

void main() {
  setUp(() {
    // Image.memory decodes asynchronously through the engine; in a widget
    // test the fake engine returns a 1x1 image, which is all these assertions
    // need since none of them inspect pixels.
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  testWidgets('an entry with a photo shows it instead of the category icon', (tester) async {
    await tester.binding.setSurfaceSize(_phone);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_app(
      meals: [_meal('koshari', 'Koshari')],
      entries: [
        CookedMealEntry(
          id: 'e1',
          mealId: 'koshari',
          cookedAt: DateTime(2026, 9, 20),
          photoPath: 'users/uid1/cooked/e1.jpg',
        ),
      ],
      photoBytes: _jpeg(),
    ));
    await tester.pumpAndSettle();

    expect(_photoFinder, findsOneWidget);
    expect(find.text('Koshari'), findsOneWidget);
  });

  testWidgets('an entry with no photo keeps the category avatar and draws no food', (tester) async {
    await tester.binding.setSurfaceSize(_phone);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_app(
      meals: [_meal('koshari', 'Koshari')],
      entries: [CookedMealEntry(id: 'e1', mealId: 'koshari', cookedAt: DateTime(2026, 9, 20))],
    ));
    await tester.pumpAndSettle();

    expect(find.byType(CircleAvatar), findsOneWidget);
    expect(_photoFinder, findsNothing);
  });

  testWidgets('a long dish name does not push the row past a 375pt screen', (tester) async {
    await tester.binding.setSurfaceSize(_phone);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_app(
      meals: [_meal('alexandrian', 'Alexandrian Molokheya in Oil with Rabbit')],
      entries: [
        CookedMealEntry(
          id: 'e1',
          mealId: 'alexandrian',
          cookedAt: DateTime(2026, 9, 20),
          rating: 5,
          photoPath: 'users/uid1/cooked/e1.jpg',
        ),
      ],
      photoBytes: _jpeg(),
    ));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('deleting an entry hands the whole entry over, photo path and all', (tester) async {
    await tester.binding.setSurfaceSize(_phone);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repository = _RecordingRepository();
    final entry = CookedMealEntry(
      id: 'e1',
      mealId: 'koshari',
      cookedAt: DateTime(2026, 9, 20),
      photoPath: 'users/uid1/cooked/e1.jpg',
    );

    await tester.pumpWidget(_app(
      meals: [_meal('koshari', 'Koshari')],
      entries: [entry],
      repository: repository,
      photoBytes: _jpeg(),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete entry'));
    await tester.pumpAndSettle();

    // The confirmation is deliberate: this removes the photo from Storage for
    // good, so it must not happen on a stray tap.
    expect(find.text('Delete this entry?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(repository.deleted, hasLength(1));
    expect(repository.deleted.single.photoPath, 'users/uid1/cooked/e1.jpg');
  });
}
