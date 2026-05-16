import 'package:flutter/material.dart';
import '../utils/language_manager.dart';

abstract class BaseScreen<T extends StatefulWidget> extends State<T> {
  String _selectedLang = 'en';

  @override
  void initState() {
    super.initState();
    _selectedLang = languageNotifier.value;
    languageNotifier.addListener(_onLanguageChange);
  }

  void _onLanguageChange() {
    if (mounted) {
      setState(() {
        _selectedLang = languageNotifier.value;
      });
    }
  }

  @override
  void dispose() {
    languageNotifier.removeListener(_onLanguageChange);
    super.dispose();
  }

  String get selectedLang => _selectedLang;
  bool get isUrdu => _selectedLang == 'ur';
  bool get isRoman => _selectedLang == 'roman';
  bool get isEnglish => _selectedLang == 'en';

  TextDirection get textDirection {
    if (isUrdu) return TextDirection.rtl;
    return TextDirection.ltr;
  }

  // Helper method for text
  String t(String en, String ur, String roman) {
    if (isUrdu) return ur;
    if (isRoman) return roman;
    return en;
  }

  // Helper method for showing snackbar with proper direction
  void showSnackBar(String message, {Color backgroundColor = Colors.green}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          textDirection: TextDirection.ltr,
          style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
        ),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}