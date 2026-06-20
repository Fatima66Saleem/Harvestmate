import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/firebase_bootstrap.dart';
import 'services/notification_service.dart';
import 'services/live_location_service.dart';
import 'utils/app_themes.dart';
import 'utils/language_manager.dart';
import 'utils/voice_input_helper.dart';
import 'screens/splash/splash_screen.dart';

final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.light);
final ValueNotifier<String> userRoleNotifier = ValueNotifier('');

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseBootstrap.initialize();
  await EasyLocalization.ensureInitialized();
  await LanguageManager.init();
  await VoiceInputHelper.initialize();
  await NotificationService.instance.initialize();
  await NotificationService.instance.requestPermissions();
  await LiveLocationService().initialize();

  final prefs = await SharedPreferences.getInstance();
  final savedLang = prefs.getString('language') ?? 'en';
  final savedTheme = prefs.getString('theme') ?? 'light';
  final savedRole = prefs.getString('role') ?? '';

  themeNotifier.value = savedTheme == 'dark' ? ThemeMode.dark : ThemeMode.light;
  userRoleNotifier.value = savedRole;

  Locale initialLocale = savedLang == 'ur' ? const Locale('ur') : const Locale('en');

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('ur')],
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
        return ValueListenableBuilder<String>(
          valueListenable: userRoleNotifier,
          builder: (context, role, _) {
            final isDark = themeMode == ThemeMode.dark;

            ThemeData selectedTheme;
            if (role == 'farmer') {
              selectedTheme = isDark ? AppThemes.farmerDarkTheme : AppThemes.farmerLightTheme;
            } else {
              selectedTheme = isDark ? AppThemes.operatorDarkTheme : AppThemes.operatorLightTheme;
            }

            return MaterialApp(
              title: 'HarvestMate',
              debugShowCheckedModeBanner: false,
              localizationsDelegates: context.localizationDelegates,
              supportedLocales: context.supportedLocales,
              locale: context.locale,
              theme: selectedTheme,
              darkTheme: selectedTheme,
              themeMode: themeMode,
              home: const SplashScreen(),
            );
          },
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

void updateUserRole(String role) {
  userRoleNotifier.value = role;
}