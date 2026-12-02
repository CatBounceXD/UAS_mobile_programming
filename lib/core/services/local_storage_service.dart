import 'package:shared_preferences/shared_preferences.dart';

class LocalStorageService {
  static const String _lastUidKey = 'last_logged_in_uid';
  static const String _onboardingPrefix = 'onboarding_completed_';
  static const String _notifyMatchesKey = 'notify_matches_enabled';

  Future<void> saveUserSession({
    required String uid,
    required bool onboardingCompleted,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastUidKey, uid);
    await prefs.setBool('$_onboardingPrefix$uid', onboardingCompleted);
  }

  Future<bool> isOnboardingCompleted(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('$_onboardingPrefix$uid') ?? false;
  }

  Future<void> setNotifyMatches(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notifyMatchesKey, enabled);
  }

  Future<bool> getNotifyMatches() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_notifyMatchesKey) ?? true;
  }

  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_lastUidKey);
  }
}
