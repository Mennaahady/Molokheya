import 'package:flutter_test/flutter_test.dart';
import 'package:molokheya/core/network/retry.dart';

void main() {
  const fast = Duration(milliseconds: 1);

  test('returns once the action succeeds', () async {
    var calls = 0;
    final result = await withRetry(() async {
      calls++;
      if (calls < 3) throw StateError('offline');
      return 'ok';
    }, baseDelay: fast);
    expect(result, 'ok');
    expect(calls, 3);
  });

  test('rethrows the last failure after the attempts run out', () async {
    var calls = 0;
    await expectLater(
      withRetry<void>(() async {
        calls++;
        throw StateError('offline');
      }, baseDelay: fast),
      throwsStateError,
    );
    expect(calls, 3);
  });
}
