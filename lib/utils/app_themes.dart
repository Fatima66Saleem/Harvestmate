import 'package:flutter/material.dart';

class AppThemes {
  // ==================== COMMON THEME SETTINGS ====================

  static const Color farmerPrimary = Color(0xFFF57C00);
  static const Color operatorPrimary = Color(0xFF2E7D32);
  static const Color accentColor = Color(0xFFF9A825);
  static const Color errorColor = Color(0xFFD32F2F);

  // ==================== FARMER LIGHT THEME (ORANGE) ====================
  static final farmerLightTheme = ThemeData(
    brightness: Brightness.light,
    primaryColor: farmerPrimary,
    primarySwatch: Colors.orange,
    colorScheme: const ColorScheme.light(
      primary: farmerPrimary,
      secondary: accentColor,
      error: errorColor,
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: const Color(0xFFF8F9FA),

    appBarTheme: const AppBarTheme(
      backgroundColor: farmerPrimary,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: farmerPrimary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: Colors.grey.shade400,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: farmerPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: farmerPrimary,
        side: const BorderSide(color: farmerPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),

    iconTheme: const IconThemeData(
      color: farmerPrimary,
    ),

    // ========== TEXTFIELD BACKGROUND REMOVED ==========
    inputDecorationTheme: InputDecorationTheme(
      filled: false,  // <-- CHANGED: false se background remove
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.grey, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: farmerPrimary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: errorColor, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: errorColor, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    // ====================================================

    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: farmerPrimary,
      selectionColor: farmerPrimary,
      selectionHandleColor: farmerPrimary,
    ),

    tabBarTheme: const TabBarThemeData(
      indicatorColor: farmerPrimary,
      labelColor: farmerPrimary,
      unselectedLabelColor: Colors.grey,
    ),

    cardTheme: const CardThemeData(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
      color: Colors.white,
    ),

    chipTheme: ChipThemeData(
      backgroundColor: const Color(0xFFF5F5F5),
      selectedColor: farmerPrimary.withValues(alpha: 0.1),
      labelStyle: const TextStyle(fontSize: 12),
      secondaryLabelStyle: const TextStyle(fontSize: 12),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
    ),

    dialogTheme: const DialogThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
    ),

    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    ),

    dividerTheme: const DividerThemeData(
      color: Colors.grey,
      thickness: 0.5,
      space: 1,
    ),

    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: farmerPrimary,
    ),
  );

  // ==================== FARMER DARK THEME (ORANGE) ====================
  static final farmerDarkTheme = ThemeData(
    brightness: Brightness.dark,
    primaryColor: farmerPrimary,
    primarySwatch: Colors.orange,
    colorScheme: const ColorScheme.dark(
      primary: farmerPrimary,
      secondary: accentColor,
      error: errorColor,
      surface: Color(0xFF1E1E1E),
    ),
    scaffoldBackgroundColor: const Color(0xFF121212),

    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF1E1E1E),
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: farmerPrimary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: Colors.grey.shade700,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: farmerPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: farmerPrimary,
        side: const BorderSide(color: farmerPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),

    iconTheme: const IconThemeData(
      color: farmerPrimary,
    ),

    // ========== TEXTFIELD BACKGROUND REMOVED ==========
    inputDecorationTheme: InputDecorationTheme(
      filled: false,  // <-- CHANGED: false se background remove
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.grey, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade700, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: farmerPrimary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: errorColor, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: errorColor, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    // ====================================================

    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: farmerPrimary,
      selectionColor: farmerPrimary,
      selectionHandleColor: farmerPrimary,
    ),

    tabBarTheme: const TabBarThemeData(
      indicatorColor: farmerPrimary,
      labelColor: farmerPrimary,
      unselectedLabelColor: Colors.grey,
    ),

    cardTheme: const CardThemeData(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
      color: Color(0xFF1E1E1E),
    ),

    chipTheme: ChipThemeData(
      backgroundColor: const Color(0xFF2A2A2A),
      selectedColor: farmerPrimary.withValues(alpha: 0.2),
      labelStyle: const TextStyle(fontSize: 12, color: Colors.white70),
      secondaryLabelStyle: const TextStyle(fontSize: 12, color: Colors.white70),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
    ),

    dialogTheme: const DialogThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
    ),

    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Color(0xFF1E1E1E),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    ),

    dividerTheme: const DividerThemeData(
      color: Colors.grey,
      thickness: 0.5,
      space: 1,
    ),

    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: farmerPrimary,
    ),
  );

  // ==================== OPERATOR LIGHT THEME (GREEN) ====================
  static final operatorLightTheme = ThemeData(
    brightness: Brightness.light,
    primaryColor: operatorPrimary,
    primarySwatch: Colors.green,
    colorScheme: const ColorScheme.light(
      primary: operatorPrimary,
      secondary: accentColor,
      error: errorColor,
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: const Color(0xFFF8F9FA),

    appBarTheme: const AppBarTheme(
      backgroundColor: operatorPrimary,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: operatorPrimary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: Colors.grey.shade400,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: operatorPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: operatorPrimary,
        side: const BorderSide(color: operatorPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),

    iconTheme: const IconThemeData(
      color: operatorPrimary,
    ),

    // ========== TEXTFIELD BACKGROUND REMOVED ==========
    inputDecorationTheme: InputDecorationTheme(
      filled: false,  // <-- CHANGED: false se background remove
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.grey, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: operatorPrimary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    // ====================================================

    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: operatorPrimary,
      selectionColor: operatorPrimary,
      selectionHandleColor: operatorPrimary,
    ),

    tabBarTheme: const TabBarThemeData(
      indicatorColor: operatorPrimary,
      labelColor: operatorPrimary,
      unselectedLabelColor: Colors.grey,
    ),

    cardTheme: const CardThemeData(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
      color: Colors.white,
    ),

    chipTheme: ChipThemeData(
      backgroundColor: const Color(0xFFF5F5F5),
      selectedColor: operatorPrimary.withValues(alpha: 0.1),
      labelStyle: const TextStyle(fontSize: 12),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
    ),

    dialogTheme: const DialogThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
    ),

    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: operatorPrimary,
    ),
  );

  // ==================== OPERATOR DARK THEME (GREEN) ====================
  static final operatorDarkTheme = ThemeData(
    brightness: Brightness.dark,
    primaryColor: operatorPrimary,
    primarySwatch: Colors.green,
    colorScheme: const ColorScheme.dark(
      primary: operatorPrimary,
      secondary: accentColor,
      error: errorColor,
      surface: Color(0xFF1E1E1E),
    ),
    scaffoldBackgroundColor: const Color(0xFF121212),

    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF1E1E1E),
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: operatorPrimary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: Colors.grey.shade700,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: operatorPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: operatorPrimary,
        side: const BorderSide(color: operatorPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),

    iconTheme: const IconThemeData(
      color: operatorPrimary,
    ),

    // ========== TEXTFIELD BACKGROUND REMOVED ==========
    inputDecorationTheme: InputDecorationTheme(
      filled: false,  // <-- CHANGED: false se background remove
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.grey, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade700, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: operatorPrimary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    // ====================================================

    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: operatorPrimary,
      selectionColor: operatorPrimary,
      selectionHandleColor: operatorPrimary,
    ),

    tabBarTheme: const TabBarThemeData(
      indicatorColor: operatorPrimary,
      labelColor: operatorPrimary,
      unselectedLabelColor: Colors.grey,
    ),

    cardTheme: const CardThemeData(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
      color: Color(0xFF1E1E1E),
    ),

    chipTheme: ChipThemeData(
      backgroundColor: const Color(0xFF2A2A2A),
      selectedColor: operatorPrimary.withValues(alpha: 0.2),
      labelStyle: const TextStyle(fontSize: 12, color: Colors.white70),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
    ),

    dialogTheme: const DialogThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
    ),

    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: operatorPrimary,
    ),
  );
}