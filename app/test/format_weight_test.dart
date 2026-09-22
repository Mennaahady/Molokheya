import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/l10n/app_localizations.dart';
import 'package:molokheya/widgets/format_weight.dart';

// Shipped in the build taken to the store: the profile dashboard read
// "kg 60" in Arabic, the unit in front of its own number. A hard-coded
// Latin ' kg' after a figure inside an RTL paragraph is split off and
// laid out right to left, exactly as hard-coded ' EGP' was before
// formatCostEgp. These tests are here so the next weight surface added
// cannot quietly do it again.
void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final ar = lookupAppLocalizations(const Locale('ar'));

  test('the unit follows the reader, not the code', () {
    expect(formatWeightKg(en, 72.4), '72.4 kg');
    expect(formatWeightKg(ar, 72.4), '72.4 كجم');
  });

  test('Arabic never carries the Latin unit', () {
    for (final kg in [0.0, 5.5, 60.0, 72.4, 180.0]) {
      for (final decimals in [0, 1]) {
        expect(formatWeightKg(ar, kg, decimals: decimals), isNot(contains('kg')),
            reason: 'Latin unit leaked into Arabic at $kg');
      }
    }
  });

  test('the dashboard headline is whole, every measurement keeps its tenth', () {
    expect(formatWeightKg(en, 59.6, decimals: 0), '60 kg');
    expect(formatWeightKg(en, 60, decimals: 1), '60.0 kg');
  });

  test('a gain is signed, a loss already carries its minus', () {
    expect(formatWeightKg(en, 1.2, signed: true), '+1.2 kg');
    expect(formatWeightKg(en, -1.2, signed: true), '-1.2 kg');
    expect(formatWeightKg(en, 0, signed: true), '0.0 kg');
    expect(formatWeightKg(ar, 1.2, signed: true), '+1.2 كجم');
  });

  test('the sign is not emitted unless asked for', () {
    expect(formatWeightKg(en, 1.2), '1.2 kg');
  });
}
