import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../utils/app_info.dart';
import '../../utils/auth_session.dart';
import '../../utils/language_manager.dart';
import '../../widgets/app_logo.dart';
import '../../main.dart';
import '../home/home_screen.dart';
import '../farmers/farmer_home_screen.dart';
import 'login_screen.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  String _selectedLang = 'en';

  final Map<String, Map<String, String>> _strings = {
    'en': {
      'welcome': 'Welcome to HarvestMate',
      'choose': 'Who are you?',
      'operator': 'Operator',
      'operator_desc': 'Manage jobs, workers & profit',
      'farmer': 'Farmer',
      'farmer_desc': 'Share crop status & get deals',
    },
    'ur': {
      'welcome': 'ہارویسٹ میٹ میں خوش آمدید',
      'choose': 'آپ کون ہیں؟',
      'operator': 'آپریٹر',
      'operator_desc': 'کام، مزدور aur munafa manage karein',
      'farmer': 'کسان',
      'farmer_desc': 'فصل کی معلومات شیئر کریں',
    },
    'roman': {
      'welcome': 'HarvestMate mein Khush Amdeed',
      'choose': 'Aap kaun hain?',
      'operator': 'Operator',
      'operator_desc': 'Kaam, mazdoor aur munafa manage karein',
      'farmer': 'Kisan',
      'farmer_desc': 'Fasal ki info share karein',
    },
  };

  String _t(String key) {
    return _strings[_selectedLang]?[key] ?? _strings['en']![key]!;
  }

  @override
  void initState() {
    super.initState();
    _loadLanguage();
    _checkExistingLogin();
    languageNotifier.addListener(_onLanguageChange);
  }

  void _onLanguageChange() {
    if (mounted) {
      setState(() {
        _selectedLang = languageNotifier.value;
      });
    }
  }

  Future<void> _checkExistingLogin() async {
    final valid = await AuthSession.hasValidSession();
    if (!valid) return;

    final prefs = await SharedPreferences.getInstance();
    final role = prefs.getString('role');

    if (role != null && mounted) {
      updateUserRole(role);
      if (role == 'operator') {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
      } else {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const FarmerHomeScreen()));
      }
    }
  }

  Future<void> _loadLanguage() async {
    final lang = await LanguageManager.getSavedLanguage();
    if (mounted) {
      setState(() => _selectedLang = lang);
    }
  }

  Future<void> _changeLanguage(String lang) async {
    await LanguageManager.changeLanguage(lang);
  }

  void _goToLogin(String role) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => LoginScreen(role: role)),
    );
  }

  @override
  void dispose() {
    languageNotifier.removeListener(_onLanguageChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final isUrdu = _selectedLang == 'ur';
    final isRoman = _selectedLang == 'roman';

    return Directionality(
      textDirection: isRoman || !isUrdu ? TextDirection.ltr : TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const SizedBox(height: 16),
                // Language Selector
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _langBtn('EN', 'en', primary, isDark),
                    const SizedBox(width: 8),
                    _langBtn('اردو', 'ur', primary, isDark),
                    const SizedBox(width: 8),
                    _langBtn('Roman', 'roman', primary, isDark),
                    const SizedBox(width: 12),
                    IconButton(
                      icon: Icon(isDark ? Icons.wb_sunny_rounded : Icons.nightlight_rounded),
                      onPressed: toggleTheme,
                      color: isDark ? Colors.amber : Colors.grey[700],
                    ),
                  ],
                ),

                const Spacer(),

                // NEW BRAND LOGO
                const AppLogo(size: 140, showText: false),

                const SizedBox(height: 24),

                Text(
                  _t('welcome'),
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: primary,
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 8),

                Text(
                  _t('choose'),
                  style: TextStyle(
                    fontSize: 16,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                ),

                const SizedBox(height: 40),

                _roleCard(
                  context,
                  icon: Icons.agriculture_rounded,
                  color: const Color(0xFF2E7D32),
                  title: _t('operator'),
                  desc: _t('operator_desc'),
                  isDark: isDark,
                  isUrdu: isUrdu,
                  onTap: () => _goToLogin('operator'),
                ),

                const SizedBox(height: 16),

                _roleCard(
                  context,
                  icon: Icons.person_rounded,
                  color: const Color(0xFFF57C00),
                  title: _t('farmer'),
                  desc: _t('farmer_desc'),
                  isDark: isDark,
                  isUrdu: isUrdu,
                  onTap: () => _goToLogin('farmer'),
                ),

                const Spacer(),

                Text(
                  AppInfo.footer,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[500],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _roleCard(BuildContext context, {required IconData icon, required Color color, required String title, required String desc, required bool isDark, required bool isUrdu, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.3), width: 2),
          boxShadow: [
            BoxShadow(color: color.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 30),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color, fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                  Text(desc, style: TextStyle(fontSize: 13, color: isDark ? Colors.grey[400] : Colors.grey[600], fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, color: color, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _langBtn(String label, String lang, Color primary, bool isDark) {
    final isSelected = _selectedLang == lang;
    return GestureDetector(
      onTap: () => _changeLanguage(lang),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? primary.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? primary : Colors.grey.withOpacity(0.4), width: 1),
        ),
        child: Text(label, style: TextStyle(fontSize: 11, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, color: isSelected ? primary : (isDark ? Colors.grey[400] : Colors.grey[600]))),
      ),
    );
  }
}
