import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/review/review_prompt.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Launcher implements ReviewLauncher {
  _Launcher({this.available = true});
  final bool available;
  int asked = 0;
  @override
  Future<bool> isAvailable() async => available;
  @override
  Future<void> request() async => asked++;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('it waits for enough good moments, then asks exactly once', () async {
    final launcher = _Launcher();
    final prompt = ReviewPrompt(launcher: launcher);
    await prompt.noteCooked(); // 2
    await prompt.notePlanned(); // 3
    expect(launcher.asked, 0);
    await prompt.noteCooked(); // 5: ask
    expect(launcher.asked, 1);
    await prompt.noteCooked();
    await prompt.noteCooked();
    expect(launcher.asked, 1);
  });

  test('a guest is never asked, and is asked once an account exists', () async {
    final launcher = _Launcher();
    var guest = true;
    final prompt = ReviewPrompt(launcher: launcher, isGuest: () => guest);
    for (var i = 0; i < 4; i++) {
      await prompt.noteCooked();
    }
    expect(launcher.asked, 0);
    guest = false;
    await prompt.noteCooked();
    expect(launcher.asked, 1);
  });

  test('when the store cannot show the prompt, it is not marked as asked',
      () async {
    final unavailable = _Launcher(available: false);
    final prompt = ReviewPrompt(launcher: unavailable);
    for (var i = 0; i < 3; i++) {
      await prompt.noteCooked();
    }
    expect(unavailable.asked, 0);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(ReviewPrompt.askedKey), isNot(true));
  });

  test('a failing store or storage never throws', () async {
    final prompt = ReviewPrompt(launcher: _Throwing());
    for (var i = 0; i < 3; i++) {
      await prompt.noteCooked();
    }
    final broken = ReviewPrompt(
        prefs: () async => throw StateError('no storage'),
        launcher: _Launcher());
    await broken.noteCooked();
  });
}

class _Throwing implements ReviewLauncher {
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<void> request() async => throw StateError('store down');
}
