import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'db/database.dart';
import 'utils/app_themes.dart';
import 'utils/language_manager.dart';
import 'screens/login/role_selection_screen.dart';

final AppDatabase database = AppDatabase();

final ValueNotifier<ThemeMode> themeNotifier =
ValueNotifier(ThemeMode.light);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();

  // Language init
  await LanguageManager.init();

  final prefs = await SharedPreferences.getInstance();
  final savedLang = prefs.getString('language') ?? 'en';
  final savedTheme = prefs.getString('theme') ?? 'light';

  themeNotifier.value =
  savedTheme == 'dark' ? ThemeMode.dark : ThemeMode.light;

  Locale initialLocale;
  if (savedLang == 'ur') {
    initialLocale = const Locale('ur');
  } else {
    initialLocale = const Locale('en');
  }

  runApp(
    EasyLocalization(
      supportedLocales: const [
        Locale('en'),
        Locale('ur'),
      ],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: initialLocale,
      child: const HarvestMateApp(),
    ),
  );
}

class HarvestMateApp extends StatelessWidget {
  const HarvestMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, themeMode, _) {
        return MaterialApp(
          title: 'HarvestMate',
          debugShowCheckedModeBanner: false,
          localizationsDelegates: context.localizationDelegates,
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          theme: AppThemes.lightTheme,
          darkTheme: AppThemes.darkTheme,
          themeMode: themeMode,
          home: const RoleSelectionScreen(),
        );
      },
    );
  }
}

void toggleTheme() async {
  final prefs = await SharedPreferences.getInstance();
  if (themeNotifier.value == ThemeMode.light) {
    themeNotifier.value = ThemeMode.dark;
    await prefs.setString('theme', 'dark');
  } else {
    themeNotifier.value = ThemeMode.light;
    await prefs.setString('theme', 'light');
  }
}

