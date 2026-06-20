import 'package:flutter/material.dart';

import '../utils/language_manager.dart';
import '../utils/l10n_helper.dart';

/// Language picker without country flags. Rebuilds when language changes.
class LanguageMenuButton extends StatelessWidget {
  final Color? chipBackground;
  final Color? foregroundColor;

  const LanguageMenuButton({
    super.key,
    this.chipBackground,
    this.foregroundColor,
  });

  static String _labelFor(String lang) {
    return switch (lang) {
      'ur' => 'اردو',
      'roman' => 'Roman',
      _ => 'EN',
    };
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: languageNotifier,
      builder: (context, lang, _) {
        final fg = foregroundColor ?? Colors.white;
        final bg = chipBackground ?? Colors.white.withValues(alpha: 0.15);

        return Container(
          margin: const EdgeInsets.only(right: 8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(30),
          ),
          child: PopupMenuButton<String>(
            tooltip: appTr('Language', 'زبان', 'Zubaan'),
            onSelected: LanguageManager.changeLanguage,
            position: PopupMenuPosition.under,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _labelFor(lang),
                    style: TextStyle(
                      color: fg, 
                      fontSize: 14, 
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.keyboard_arrow_down_rounded, color: fg, size: 20),
                ],
              ),
            ),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'en', child: Text('English')),
              PopupMenuItem(value: 'ur', child: Text('اردو')),
              PopupMenuItem(value: 'roman', child: Text('Roman Urdu')),
            ],
          ),
        );
      },
    );
  }
}
