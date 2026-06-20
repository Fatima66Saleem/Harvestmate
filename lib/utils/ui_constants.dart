import 'package:flutter/material.dart';

class UIConstants {
  // Vibrant, tailored branding colors
  static const Color primaryOrange = Color(0xFFF57C00); // Amber 800 - More vibrant
  static const Color primaryOrangeLight = Color(0xFFF57C00); // Amber 600
  static const Color primaryOrangeDark = Color(0xFFF57C00); // Orange 900
  
  static const Color green = Color(0xFF2E7D32); // Emerald Green - Very fresh
  static const Color greenLight = Color(0xFF2E7D32); 
  static const Color greenDark = Color(0xFF2E7D32);

  static const Color amber = Color(0xFFF59E0B);
  static const Color blue = Color(0xFF3B82F6);
  static const Color purple = Color(0xFF8B5CF6);
  static const Color red = Color(0xFFEF4444);

  // Modern, large border radii for "bubbly" / smooth look
  static const double borderRadiusSmall = 12.0;
  static const double borderRadiusMedium = 20.0;
  static const double borderRadiusLarge = 28.0;

  static const double paddingExtraSmall = 8.0;
  static const double paddingSmall = 12.0;
  static const double paddingMedium = 16.0;
  static const double paddingLarge = 24.0;
  static const double paddingExtraLarge = 32.0;

  static const double fontSizeTitle = 18.0;
  static const double fontSizeHeading = 16.0;
  static const double fontSizeBody = 14.0;
  static const double fontSizeSmall = 12.0;
  static const double fontSizeCaption = 11.0;
  static const double fontSizeExtraSmall = 10.0;

  static const double iconSizeSmall = 18.0;
  static const double iconSizeMedium = 24.0;
  static const double iconSizeLarge = 32.0;
  static const double iconSizeExtraLarge = 48.0;

  // Smoother, slightly slower animation for a premium feel
  static const Duration animationDuration = Duration(milliseconds: 350);
  
  // Soft shadows for cards
  static List<BoxShadow> get softShadow => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.04),
      blurRadius: 16,
      offset: const Offset(0, 4),
      spreadRadius: 0,
    ),
  ];

  static List<BoxShadow> get glowShadowOrange => [
    BoxShadow(
      color: primaryOrange.withValues(alpha: 0.3),
      blurRadius: 12,
      offset: const Offset(0, 6),
      spreadRadius: 2,
    ),
  ];
  
  static List<BoxShadow> get glowShadowGreen => [
    BoxShadow(
      color: green.withValues(alpha: 0.3),
      blurRadius: 12,
      offset: const Offset(0, 6),
      spreadRadius: 2,
    ),
  ];
}