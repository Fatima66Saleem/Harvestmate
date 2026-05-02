import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageManager {
  static const String _key = 'language';

  static Future<String> getSavedLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key) ?? 'en';
  }

  static Future<void> saveLanguage(String lang) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, lang);
  }

  static Future<void> changeLanguage(
      BuildContext context, String lang) async {
    await saveLanguage(lang);
    if (lang == 'ur') {
      await context.setLocale(const Locale('ur'));
    } else {
      await context.setLocale(const Locale('en'));
    }
  }

  static Future<bool> isRomanUrdu() async {
    final lang = await getSavedLanguage();
    return lang == 'roman_ur';
  }
}