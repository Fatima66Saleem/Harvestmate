import 'language_manager.dart';

/// Pick English, Urdu, or Roman Urdu from [languageNotifier].
String appTr(String en, String ur, String roman) {
  final lang = languageNotifier.value;
  if (lang == 'ur') return ur;
  if (lang == 'roman') return roman;
  return en;
}

bool get isAppUrdu => languageNotifier.value == 'ur';

bool get isAppRoman => languageNotifier.value == 'roman';

String? urduFontFamily() =>
    languageNotifier.value == 'ur' ? 'NotoNastaliqUrdu' : null;
