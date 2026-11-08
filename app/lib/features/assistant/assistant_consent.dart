import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where the user's yes is remembered. Per account, so a second person who
/// signs in on the same phone is asked for themselves.
abstract class AssistantConsentStore {
  Future<bool> read(String uid);
  Future<void> write(String uid, bool granted);
}

class PrefsAssistantConsentStore implements AssistantConsentStore {
  static String _key(String uid) => 'assistant_consent_v1_$uid';

  @override
  Future<bool> read(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key(uid)) ?? false;
  }

  @override
  Future<void> write(String uid, bool granted) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key(uid), granted);
  }
}

enum AssistantConsentState { unknown, granted, notGranted }

/// Explicit permission before any message goes to the AI service (Apple
/// Guideline 5.1.2(i)). Fails closed: anything unreadable, or a grant that
/// could not be saved, counts as "not granted".
class AssistantConsentController extends StateNotifier<AssistantConsentState> {
  AssistantConsentController({required AssistantConsentStore store, required String uid})
      : _store = store,
        _uid = uid,
        super(AssistantConsentState.unknown) {
    _load();
  }

  final AssistantConsentStore _store;
  final String _uid;

  Future<void> _load() async {
    try {
      final granted = await _store.read(_uid);
      if (mounted) state = granted ? AssistantConsentState.granted : AssistantConsentState.notGranted;
    } catch (_) {
      if (mounted) state = AssistantConsentState.notGranted;
    }
  }

  Future<void> grant() async {
    try {
      await _store.write(_uid, true);
      if (mounted) state = AssistantConsentState.granted;
    } catch (_) {
      if (mounted) state = AssistantConsentState.notGranted;
    }
  }

  /// Takes effect at once, even if the write behind it fails.
  Future<void> withdraw() async {
    state = AssistantConsentState.notGranted;
    try {
      await _store.write(_uid, false);
    } catch (_) {
      // Already withdrawn for this session; the next launch asks again.
    }
  }
}
