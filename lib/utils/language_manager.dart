import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Global language notifier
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
    languageNotifier.value = lang; // This triggers all listeners
  }

  static Future<void> changeLanguage(String lang) async {
    await saveLanguage(lang);
  }

  static Future<void> init() async {
    final lang = await getSavedLanguage();
    languageNotifier.value = lang;
  }
}
