import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'package:molokheya/widgets/format_nutrition_units.dart';
import 'package:molokheya/widgets/format_weight.dart';
import 'package:molokheya/widgets/format_cost.dart';

// A number, a space, and a Latin unit is the single most repeated bug in
// this app. It has been found and fixed four separate times now: 'EGP'
// on the cost figures, ' kg' on the profile dashboard, and ' kcal' /
// ' g' / ' mg' on the recipe nutrition table, twenty instances between
// them, all shipped, all found by a person looking at a screen rather
// than by anything here.
//
// The mechanism. In an RTL paragraph the space between digits and a Latin
// unit is a neutral with European numbers on one side and strong Latin on
// the other. Neither wins, so it resolves to the paragraph direction,
// which splits the number and its unit into two left-to-right runs, and
// those are then laid out right to left. Arabic gets "kg 60" and
// "kcal 1450": the unit in front of its own number, which reads as
// deliberate rather than broken.
//
// The space is the entire bug. '75g' has no neutral to resolve, so it
// stays one run and renders correctly, which is why the same screen could
// show right grams in one widget and reversed grams in another, and why
// this kept surviving review.
//
// So the first test is a source scan rather than a behaviour check. The
// behavioural tests below cannot catch instance twenty-one, written next
// month in a file nobody thought to test. The scan can.

const _unit = r'(kg|g|mg|cm|kcal|ml|EGP|L|min|hr)';

final _numberThenUnit = RegExp(r'\$\{?[A-Za-z_][A-Za-z0-9_.()!\[\]]*\}?[ \u00A0]' + _unit + r'\b');
final _unitThenNumber = RegExp(_unit + r'[ \u00A0]\$\{?[A-Za-z_]');

// The formatters themselves spell the broken form out in their own
// documentation, which is the point of them.
bool _isFormatterDoc(String path) =>
    path.replaceAll(r'\', '/').contains('/widgets/format_');

void main() {
  // Proof the scan above is not passing because its pattern is wrong.
  // These are the exact strings that shipped, taken from the commits that
  // removed them. If a refactor breaks the regex, this fails first and
  // says so, instead of the scan going quietly green forever.
  test('the pattern catches every form that actually shipped', () {
    const shipped = [
      // 19ce487, the profile dashboard and the progress stats
      r"Text('\${profile.currentWeightKg.round()} kg')",
      r"'\${startingWeight.toStringAsFixed(1)} kg'",
      r"'\${change > 0 ? '+' : ''}\${change.toStringAsFixed(1)} kg'",
      // the recipe nutrition table
      r"_row(context, l10n.nutritionCalories, '\${formatQuantity(scaled.calories)} kcal')",
      r"'\${formatQuantity(scaled.proteinGrams)} g'",
      r"'\${formatQuantity(scaled.sodiumMg)} mg'",
      // the "how we calculated this" explanation
      r"'\${result.restingCalories.round()} kcal'",
      // the original currency bug, before formatCostEgp
      r"'\$amount EGP'",
    ];
    for (final line in shipped) {
      expect(_numberThenUnit.hasMatch(line), isTrue,
          reason: 'pattern no longer catches: \$line');
    }
  });

  test('the pattern does not flag the forms that are actually fine', () {
    const fine = [
      // No space, so no neutral to resolve. These were never broken.
      r"'\${formatQuantity(scaled.proteinGrams)}g'",
      r"Text('\${profile.targets.fatGrams.round()}g')",
      // Going through a formatter is the fix, not the bug.
      r"formatKcal(l10n, formatQuantity(scaled.calories))",
      r"formatWeightKg(l10n, profile.currentWeightKg, decimals: 0)",
      // A unit-free number, and a word that merely starts with a unit.
      r"'\${count} meals'",
      r"'\${mins} minutes'",
    ];
    for (final line in fine) {
      expect(_numberThenUnit.hasMatch(line) || _unitThenNumber.hasMatch(line),
          isFalse,
          reason: 'false positive on: \$line');
    }
  });

  test('no widget writes a number and a Latin unit as one string', () {
    final offenders = <String>[];

    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final path = entity.path.replaceAll(r'\', '/');
      // Generated, and the arb is where the localized units belong.
      if (path.contains('/l10n/')) continue;
      if (_isFormatterDoc(path)) continue;

      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.trimLeft().startsWith('//')) continue;
        if (_numberThenUnit.hasMatch(line) || _unitThenNumber.hasMatch(line)) {
          offenders.add('$path:${i + 1}  ${line.trim()}');
        }
      }
    }

    expect(
      offenders,
      isEmpty,
      reason: 'These render with the unit in front of the number in Arabic.\n'
          'Put the unit in the arb with a placeholder and add a formatter\n'
          'beside formatCostEgp / formatWeightKg / formatKcal:\n\n'
          '${offenders.join('\n')}\n',
    );
  });

  group('the formatters put the unit in the reader\'s language', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final ar = lookupAppLocalizations(const Locale('ar'));

    test('English keeps the Latin units', () {
      expect(formatKcal(en, '1450'), '1450 kcal');
      expect(formatGrams(en, '19.5'), '19.5 g');
      expect(formatMilligrams(en, '320'), '320 mg');
      expect(formatWeightKg(en, 72.4), '72.4 kg');
      expect(formatCostEgp(en, 16), '16 EGP');
    });

    test('Arabic carries no Latin unit at all', () {
      final arabic = [
        formatKcal(ar, '1450'),
        formatGrams(ar, '19.5'),
        formatMilligrams(ar, '320'),
        formatWeightKg(ar, 72.4),
        formatCostEgp(ar, 16),
      ];
      for (final text in arabic) {
        expect(RegExp('[A-Za-z]').hasMatch(text), isFalse,
            reason: 'Latin letters left in "$text"');
      }
      expect(formatKcal(ar, '1450'), '1450 سعرة حرارية');
      expect(formatGrams(ar, '19.5'), '19.5 جم');
      expect(formatMilligrams(ar, '320'), '320 مجم');
    });

    test('the number is passed through untouched, sign and all', () {
      // The callers disagree about rounding on purpose, so a formatter
      // must never reformat what it is handed.
      expect(formatKcal(en, '+250'), '+250 kcal');
      expect(formatKcal(en, '-250'), '-250 kcal');
      expect(formatGrams(ar, '0.25'), '0.25 جم');
    });
  });
}
