import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Consistent text styles; Urdu uses Noto Nastaliq from pubspec.
/// English/Roman Urdu uses GoogleFonts.poppins for a modern, rounded, premium look.
class AppTypography {
  static const String urduFamily = 'NotoNastaliqUrdu';

  static String? familyForLang(String lang) =>
      lang == 'ur' ? urduFamily : null;

  /// Get the base text style based on language.
  static TextStyle _baseStyle(String lang, TextStyle? defaultStyle) {
    if (lang == 'ur') {
      return TextStyle(fontFamily: urduFamily);
    }
    // Use Poppins for a bubbly, modern, geometric look
    return GoogleFonts.poppins(textStyle: defaultStyle);
  }

  static TextStyle title(
    BuildContext context, {
    required String lang,
    Color? color,
    double size = 20,
    FontWeight weight = FontWeight.w700,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return _baseStyle(lang, const TextStyle()).copyWith(
      fontSize: size,
      fontWeight: weight,
      color: color ?? (isDark ? Colors.white : const Color(0xFF1F2937)), // Gray 800
      letterSpacing: lang == 'ur' ? 0 : -0.5, // Tighter tracking for modern English headings
    );
  }

  static TextStyle body(
    BuildContext context, {
    required String lang,
    Color? color,
    double size = 14,
    FontWeight weight = FontWeight.w400,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return _baseStyle(lang, const TextStyle()).copyWith(
      fontSize: size,
      fontWeight: weight,
      color: color ?? (isDark ? Colors.white70 : const Color(0xFF4B5563)), // Gray 600
      height: lang == 'ur' ? 1.8 : 1.5, // Better line height for readability
    );
  }

  static TextStyle caption(
    BuildContext context, {
    required String lang,
    Color? color,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return _baseStyle(lang, const TextStyle()).copyWith(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: color ?? (isDark ? Colors.white54 : const Color(0xFF9CA3AF)), // Gray 400
    );
  }
}
