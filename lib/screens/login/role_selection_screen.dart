import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../utils/app_info.dart';
import '../../utils/auth_session.dart';
import '../../utils/language_manager.dart';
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
      'operator_desc': 'کام، مزدور اور منافع منظم کریں',
      'farmer': 'کسان',
      'farmer_desc': 'فصل کی تازہ ترین معلومات شیئر کریں',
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
    // Listen to language changes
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
    final phone = prefs.getString('phone');
    final role = prefs.getString('role');

    if (phone != null && role != null && mounted) {
      updateUserRole(role);
      if (role == 'operator') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const FarmerHomeScreen()),
        );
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
    // No need to setState here, listener will handle it
  }

  void _goToLogin(String role) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LoginScreen(role: role),
      ),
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

                // Language + Theme selector
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _langBtn('EN', 'en', primary, isDark),
                    const SizedBox(width: 8),
                    _langBtn('اردو', 'ur', primary, isDark),
                    const SizedBox(width: 8),
                    _langBtn('Roman', 'roman', primary, isDark),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () {
                        toggleTheme();
                        setState(() {});
                      },
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: isDark ? Colors.grey[800] : Colors.grey[200],
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          isDark ? Icons.wb_sunny_rounded : Icons.nightlight_rounded,
                          size: 20,
                          color: isDark ? Colors.amber : Colors.grey[700],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                Lottie.asset(
                  'assets/animations/harvest.json',
                  height: 200,
                  fit: BoxFit.contain,
                  errorBuilder: (c, e, s) => Icon(
                    Icons.agriculture_rounded,
                    size: 100,
                    color: primary,
                  ),
                ),

                const SizedBox(height: 16),

                Text(
                  _t('welcome'),
                  style: TextStyle(
                    fontSize: 24,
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
                    color: Colors.grey[400],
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

  Widget _roleCard(
      BuildContext context, {
        required IconData icon,
        required Color color,
        required String title,
        required String desc,
        required bool isDark,
        required bool isUrdu,
        required VoidCallback onTap,
      }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: color.withAlpha(76),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withAlpha(38),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: color.withAlpha(30),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: color, size: 36),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: color,
                      fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    desc,
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                      fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: color,
              size: 20,
            ),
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
          color: isSelected ? primary.withAlpha(38) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? primary : Colors.grey.withAlpha(102),
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected ? primary : (isDark ? Colors.grey[400] : Colors.grey[600]),
          ),
        ),
      ),
    );
  }
}