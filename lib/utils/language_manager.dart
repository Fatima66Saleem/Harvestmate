import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Global language notifier — poori app mein kaam karega
final ValueNotifier<String> languageNotifier = ValueNotifier<String>('en');

class LanguageManager {
  static const String _key = 'language';
  static const String _defaultLanguage = 'en';

  static Future<String> getSavedLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key) ?? _defaultLanguage;
  }

  static Future<void> saveLanguage(String lang) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, lang);
    languageNotifier.value = lang;
  }

  static Future<void> changeLanguage(BuildContext context, String lang) async {
    await saveLanguage(lang);

    // Roman Urdu ke liye bhi locale set karein
    if (lang == 'ur') {
      await context.setLocale(const Locale('ur'));
    } else if (lang == 'roman') {
      // Roman Urdu ke liye 'ur' locale use karein (text direction LTR)
      await context.setLocale(const Locale('ur'));
    } else {
      await context.setLocale(const Locale('en'));
    }

    // Force rebuild of UI
    if (context.mounted) {
      // Optional: trigger rebuild
    }
  }

  static Future<void> init() async {
    final lang = await getSavedLanguage();
    languageNotifier.value = lang;
  }
}