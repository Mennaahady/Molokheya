import 'dart:ui';

final _arabic = RegExp(r'[؀-ۿ]');
final _latin = RegExp(r'[A-Za-z]');

/// Per-bubble direction: a reply can be Arabic inside an English UI or the
/// other way round, so the ambient direction is not enough.
TextDirection textDirectionFor(String text) {
  final arabic = _arabic.allMatches(text).length;
  final latin = _latin.allMatches(text).length;
  return arabic > 0 && arabic >= latin ? TextDirection.rtl : TextDirection.ltr;
}
