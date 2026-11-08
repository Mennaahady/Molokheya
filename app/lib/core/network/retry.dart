/// Runs [action], retrying with a doubling delay when it throws. The last
/// failure is rethrown, so callers still see a real error after [attempts].
Future<T> withRetry<T>(
  Future<T> Function() action, {
  int attempts = 3,
  Duration baseDelay = const Duration(milliseconds: 800),
}) async {
  for (var attempt = 1;; attempt++) {
    try {
      return await action();
    } catch (_) {
      if (attempt >= attempts) rethrow;
      await Future<void>.delayed(baseDelay * (1 << (attempt - 1)));
    }
  }
}
