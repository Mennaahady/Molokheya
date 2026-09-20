import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/data/services/cooked_photo_storage.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'package:molokheya/widgets/mark_cooked_dialog.dart';

// 375x812, the phone the rest of the layout tests use. The dialog now
// carries a photo offer under the stars, so it is worth knowing it still
// fits and still leads with the thing that was already there.
const Size _phone = Size(375, 812);

Widget _app(Widget child) => ProviderScope(
      child: MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    );

void main() {
  testWidgets('offers a photo without demanding one, when it can offer at all', (tester) async {
    await tester.binding.setSurfaceSize(_phone);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_app(const Scaffold(body: MarkCookedDialog(entryId: 'e1'))));
    await tester.pumpAndSettle();

    // Asserted both ways round, because kCookedPhotosEnabled is a
    // compile-time const and cannot be toggled from here. Deleting the
    // enabled branch would lose the assertion that matters the day the
    // bucket exists and the flag flips back.
    if (kCookedPhotosEnabled) {
      // The photo is an offer sitting beside the rating, not a step to get
      // past: "Skip" is still right there and still dismisses the whole thing.
      expect(find.text('Add a photo'), findsOneWidget);
    } else {
      // Nothing is offered that cannot work. There is no bucket, so an
      // upload would fail and blame the user for it.
      expect(find.text('Add a photo'), findsNothing);
    }

    // Either way the dialog is dismissable and does the job it did before
    // photos existed.
    expect(find.text('Skip'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saving a rating is still gated on picking one, photo or not', (tester) async {
    await tester.binding.setSurfaceSize(_phone);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_app(const Scaffold(body: MarkCookedDialog(entryId: 'e1'))));
    await tester.pumpAndSettle();

    final save = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'));
    expect(save.onPressed, isNull, reason: 'Save stays disabled until a star is chosen');
  });

  testWidgets('the photo offer does not push the dialog past a 375pt screen', (tester) async {
    await tester.binding.setSurfaceSize(_phone);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_app(const Scaffold(body: MarkCookedDialog(entryId: 'e1'))));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
