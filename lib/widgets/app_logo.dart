import 'package:flutter/material.dart';

class AppLogo extends StatelessWidget {
  final double size;
  final bool showText;
  final Color? color;

  const AppLogo({
    super.key,
    this.size = 120,
    this.showText = true,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = color ?? const Color(0xFF2E7D32); // Operator Green
    final accentColor = const Color(0xFFF57C00); // Farmer Orange

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // The Tractor Brand Icon
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: primaryColor.withValues(alpha: 0.1),
            shape: BoxShape.circle,
            border: Border.all(
              color: primaryColor.withValues(alpha: 0.2),
              width: 2,
            ),
          ),
          child: Center(
            child: Icon(
              Icons.agriculture_rounded, // Official Tractor/Agriculture Icon
              size: size * 0.65,
              color: primaryColor,
            ),
          ),
        ),
        if (showText) ...[
          const SizedBox(height: 16),
          // Professional Branding Text
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Harvest",
                style: TextStyle(
                  fontSize: size * 0.22,
                  fontWeight: FontWeight.w900,
                  color: primaryColor,
                  letterSpacing: 1.2,
                ),
              ),
              Text(
                "Mate",
                style: TextStyle(
                  fontSize: size * 0.22,
                  fontWeight: FontWeight.w900,
                  color: accentColor,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          Container(
            margin: const EdgeInsets.only(top: 4),
            height: 3,
            width: size * 0.8,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [primaryColor, accentColor],
              ),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ],
    );
  }
}
