import 'package:shared_preferences/shared_preferences.dart';

import 'phone_normalize.dart';

/// Canonical phone keys in SharedPreferences for operator/farmer sessions.
class PhoneSession {
  PhoneSession._();

  static const _keyPhone = 'phone';
  static const _keyPhoneE164 = 'phone_e164';
  static const _keyPhoneCanonical = 'phone_canonical';
  static const _keyDemoSession = 'demo_session';

  /// Saves display + canonical + E.164 phones after login.
  static Future<void> savePhones({
    required String displayPhone,
    String? e164Phone,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final canonical = normalizePhone(displayPhone);
    await prefs.setString(_keyPhone, formatPhoneDisplay(displayPhone));
    await prefs.setString(_keyPhoneCanonical, canonical);
    await prefs.setString(
      _keyPhoneE164,
      e164Phone ?? toE164Pakistan(displayPhone),
    );
  }

  static Future<void> setDemoSession(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value) {
      await prefs.setBool(_keyDemoSession, true);
    } else {
      await prefs.remove(_keyDemoSession);
    }
  }

  static Future<bool> isDemoSession() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyDemoSession) ?? false;
  }

  /// Operator/farmer DB filter key (10-digit canonical).
  static Future<String> canonicalPhone() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_keyPhoneCanonical);
    if (stored != null && stored.length >= 10) return stored;
    final display = prefs.getString(_keyPhone) ?? '';
    return normalizePhone(display);
  }

  static Future<String> displayPhone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyPhone) ?? '';
  }

  static Future<void> clearPhoneKeys() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyPhone);
    await prefs.remove(_keyPhoneE164);
    await prefs.remove(_keyPhoneCanonical);
    await prefs.remove(_keyDemoSession);
  }
}
