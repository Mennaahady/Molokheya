import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'package:molokheya/widgets/format_nutrition_units.dart';
import 'package:molokheya/widgets/format_weight.dart';
import 'package:molokheya/widgets/format_cost.dart';
import 'package:molokheya/widgets/format_unit.dart';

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

// The two rules above only see a unit spelled out in the source. They were
// blind to the thirteenth instance, found on 2026-09-22 by switching the
// emulator to Arabic and reading the screen:
//
//     TextSpan(text: ' / ${target.round()} $unit')
//
// _metricRow took a String unit and five call sites passed 'kcal' or 'g',
// so nothing in that file contained the text "kcal" beside a number. It
// rendered "kcal 1652 / 1588" on the first card of the premium home, more
// visible than either screen the literal rules had just fixed.
//
// So: carrying a unit through presentation code as a String is itself the
// smell, and these two catch that instead of catching the symptom. The fix
// is to pass a formatter (String Function(AppLocalizations, String)), which
// cannot build the bad shape at all.
//
// Name-based, and therefore defeatable: call it `u` and nothing here fires.
// This is defence in depth, not proof. What actually found instance thirteen
// was a person switching an emulator to Arabic and reading it, and that is
// still the only complete check.
const _unitName = r'(unit|units|symbol|abbrev)';

final _spaceThenUnitVariable = RegExp(r'[ \u00A0]\$\{?' + _unitName + r'\b');
final _unitStringParameter = RegExp(r'String\??\s+' + _unitName + r'\b');

// The formatters themselves spell the broken form out in their own
// documentation, which is the point of them.
bool _isFormatterDoc(String path) =>
    path.replaceAll(r'\', '/').contains('/widgets/format_');

// The String-unit rule applies to presentation code only. In the data and
// domain layers a `String unit` is the seed's unit KEY - 'cup', 'tbsp',
// 'g' - which is the input localizedUnit turns into Arabic, not something
// anyone reads. meal.dart, shopping_list_item.dart, unit_conversion_service
// and planned_nutrition_service each hold one legitimately.
//
// format_unit.dart is the seam between the two and takes that key as a
// String on purpose, so it is excluded with the other formatters above.
bool _isPresentation(String path) =>
    path.contains('/features/') || path.contains('/widgets/');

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

  test('the pattern catches a unit that arrives in a variable', () {
    // Instance thirteen, exactly as it shipped in planner_nutrition_summary.
    const shipped = [
      r"TextSpan(text: ' / ${target.round()} $unit')",
      r"Widget _metricRow(BuildContext context, String label, double planned, double target, String unit) {",
      r"Text('${value} ${unit}')",
      r"String? unit;",
    ];
    for (final line in shipped) {
      expect(
          _spaceThenUnitVariable.hasMatch(line) ||
              _unitStringParameter.hasMatch(line),
          isTrue,
          reason: 'pattern no longer catches: $line');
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
      // localizedUnit returns Arabic in Arabic, so these never flipped:
      // 'g' becomes جرام, which is strongly right-to-left. The space is
      // harmless when what follows it is not Latin.
      r"'\${formatCookingQuantity(item.quantity, direction)} \${localizedUnit(languageCode, item.unit, item.quantity)}'",
      // A URL search query, not anything a person reads.
      r"'query': '\$storeName \$suffix'",
    ];
    for (final line in fine) {
      expect(
          _numberThenUnit.hasMatch(line) ||
              _unitThenNumber.hasMatch(line) ||
              _spaceThenUnitVariable.hasMatch(line) ||
              _unitStringParameter.hasMatch(line),
          isFalse,
          reason: 'false positive on: \$line');
    }
  });

  // A unit glued to the number with no space never flipped, which is why
  // '75g' was listed as fine above. It is still the Latin letter, though, in
  // the middle of an Arabic screen, next to figures that read "75 جم" on the
  // card beside it. The nutrition hub carried six of these until 2026-10-11.
  // Every unit now goes through a formatter so it is written in the reader's
  // own language.
  final gluedUnit = RegExp('\\}(kg|g|mg|cm|kcal|ml|min|hr)[\'"]');

  test('the glued-unit pattern catches the form that shipped and spares the fix', () {
    expect(gluedUnit.hasMatch(r"'${nutrition.proteinGrams.round()}g',"), isTrue);
    expect(gluedUnit.hasMatch(r"'${profile.targets.fatGrams.round()}g')"), isTrue);
    expect(gluedUnit.hasMatch(r"formatGrams(l10n, '${nutrition.proteinGrams.round()}'),"), isFalse);
  });

  test('no presentation string glues a Latin unit onto a number', () {
    final offenders = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final path = entity.path.replaceAll(r'\', '/');
      if (path.contains('/l10n/') || _isFormatterDoc(path)) continue;
      if (!_isPresentation(path)) continue;
      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.trimLeft().startsWith('//')) continue;
        if (gluedUnit.hasMatch(line)) offenders.add('$path:${i + 1}  ${line.trim()}');
      }
    }
    expect(offenders, isEmpty,
        reason: 'These print the Latin unit in an Arabic screen.\n'
            'Use formatGrams / formatKcal / formatMilligrams:\n\n'
            '${offenders.join('\n')}\n');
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
        if (_numberThenUnit.hasMatch(line) ||
            _unitThenNumber.hasMatch(line) ||
            _spaceThenUnitVariable.hasMatch(line) ||
            (_unitStringParameter.hasMatch(line) && _isPresentation(path))) {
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


  // localizedUnit falls back to the English label for any unit with no
  // Arabic form:
  //
  //     return _englishLabels[unit] ?? unit;
  //
  // Today every unit in the seed data has one, so the ingredient
  // quantities and the shopping list are safe and the space before them is
  // harmless. But a unit added to the seed tomorrow would render Latin
  // inside Arabic and flip exactly like ' kg' did, silently, in the one
  // place whose spacing nobody would think to re-check. The seed is the
  // input, so the seed is what this asserts against.
  test('every unit in the seed data has an Arabic form', () {
    final units = <String>{};
    void walk(dynamic node) {
      if (node is Map) {
        final unit = node['unit'];
        if (unit is String) units.add(unit);
        node.values.forEach(walk);
      } else if (node is List) {
        node.forEach(walk);
      }
    }

    for (final file in Directory('../seed/seed_data').listSync()) {
      if (file is File && file.path.endsWith('.json')) {
        walk(jsonDecode(file.readAsStringSync()));
      }
    }
    expect(units, isNotEmpty,
        reason: 'no seed data found, so this test proved nothing');

    final latin = RegExp('[A-Za-z]');
    final untranslated = <String>[];
    for (final unit in units) {
      // Arabic picks a different word for singular, dual, small plural
      // and large plural, so a form can be missing at one count only.
      for (final quantity in [0.5, 1, 2, 5, 20]) {
        final rendered = localizedUnit('ar', unit, quantity);
        if (latin.hasMatch(rendered)) {
          untranslated.add('$unit at $quantity -> "$rendered"');
        }
      }
    }
    expect(untranslated, isEmpty,
        reason: 'These render a Latin unit inside Arabic, which puts it in '
            'front of its own number. Add a form to _arabicForms in '
            'lib/widgets/format_unit.dart:\n${untranslated.join('\n')}');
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
