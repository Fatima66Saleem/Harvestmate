import 'package:flutter/material.dart';

/// Consistent text styles; Urdu uses Noto Nastaliq from pubspec.
class AppTypography {
  static const String urduFamily = 'NotoNastaliqUrdu';

  static String? familyForLang(String lang) =>
      lang == 'ur' ? urduFamily : null;

  static TextStyle title(
    BuildContext context, {
    required String lang,
    Color? color,
    double size = 18,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: size,
      fontWeight: FontWeight.bold,
      color: color ?? (isDark ? Colors.white : Colors.black87),
      fontFamily: familyForLang(lang),
    );
  }

  static TextStyle body(
    BuildContext context, {
    required String lang,
    Color? color,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextStyle(
      fontSize: 14,
      color: color ?? (isDark ? Colors.white70 : Colors.black87),
      fontFamily: familyForLang(lang),
    );
  }
}
