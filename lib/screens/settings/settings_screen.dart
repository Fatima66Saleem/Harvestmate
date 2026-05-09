import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../utils/language_manager.dart';
import '../../main.dart';
import '../login/role_selection_screen.dart';
import '../home/home_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _selectedLang = 'en';
  String _phone = '';
  String _role = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _selectedLang = prefs.getString('language') ?? 'en';
      _phone = prefs.getString('phone') ?? '';
      _role = prefs.getString('role') ?? 'operator';
    });
  }

  String _t(String en, String ur, String roman) {
    if (_selectedLang == 'ur') return ur;
    if (_selectedLang == 'roman_ur') return roman;
    return en;
  }

  bool get isUrdu => _selectedLang == 'ur';

  Future<void> _changeLanguage(String lang) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', lang);
    setState(() => _selectedLang = lang);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          lang == 'ur' ? '✅ زبان تبدیل ہو گئی! اردو' :
          lang == 'roman_ur' ? '✅ Language changed to Roman Urdu!' :
          '✅ Language changed to English!',
        ),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 1),
      ),
    );

    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const SettingsScreenRedirect()),
      );
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              Icon(Icons.logout_rounded, color: Colors.red, size: 28),
              const SizedBox(width: 10),
              Text(
                _t('Logout', 'لاگ آؤٹ', 'Logout'),
                style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
              ),
            ],
          ),
          content: Text(
            _t('Are you sure you want to logout?', 'کیا آپ واقعی لاگ آؤٹ کرنا چاہتے ہیں؟', 'Kya aap logout karna chahte hain?'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(_t('Cancel', 'منسوخ', 'Cancel')),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(_t('Logout', 'لاگ آؤٹ', 'Logout')),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('phone');
      await prefs.remove('role');
      await prefs.remove('language');
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
              (_) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const SizedBox(height: 8),

          // Profile Card - Modern Design
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [const Color(0xFF1B5E20), const Color(0xFF2E7D32), const Color(0xFF43A047)]
                    : [const Color(0xFF2E7D32), const Color(0xFF43A047), const Color(0xFF66BB6A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: primary.withValues(alpha: 0.3),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 65,
                  height: 65,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: Icon(
                    _role == 'operator' ? Icons.agriculture_rounded : Icons.person_rounded,
                    color: Colors.white,
                    size: 34,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _role == 'operator' ? _t('Operator', 'آپریٹر', 'Operator') : _t('Farmer', 'کسان', 'Kisan'),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.phone_rounded, size: 14, color: Colors.white.withValues(alpha: 0.8)),
                          const SizedBox(width: 4),
                          Text(
                            '+92 $_phone',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Language Section
          _sectionHeader(Icons.language_rounded, _t('Language', 'زبان', 'Zabaan'), isDark, primary),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: _cardDecoration(isDark),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.translate_rounded, color: primary, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _t('Select Language', 'زبان منتخب کریں', 'Zabaan Select Karein'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: _langChip('English', 'en', primary, isDark)),
                    const SizedBox(width: 10),
                    Expanded(child: _langChip('اردو', 'ur', primary, isDark)),
                    const SizedBox(width: 10),
                    Expanded(child: _langChip('Roman Urdu', 'roman_ur', primary, isDark)),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Theme Section
          _sectionHeader(Icons.brightness_6_rounded, _t('Theme', 'تھیم', 'Theme'), isDark, primary),
          const SizedBox(height: 12),

          ValueListenableBuilder<ThemeMode>(
            valueListenable: themeNotifier,
            builder: (context, themeMode, _) {
              final isDarkMode = themeMode == ThemeMode.dark;
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: _cardDecoration(isDark),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        isDarkMode ? Icons.wb_sunny_rounded : Icons.nightlight_rounded,
                        color: primary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isDarkMode ? _t('Switch to Light', 'روشن تھیم', 'Light Theme') : _t('Switch to Dark', 'تاریک تھیم', 'Dark Theme'),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isDarkMode ? _t('Currently Dark Mode', 'ابھی تاریک موڈ', 'Abhi Dark Mode') : _t('Currently Light Mode', 'ابھی روشن موڈ', 'Abhi Light Mode'),
                            style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: isDarkMode,
                      onChanged: (_) => toggleTheme(),
                      activeColor: primary,
                      activeTrackColor: primary.withValues(alpha: 0.5),
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 20),

          // About Section
          _sectionHeader(Icons.info_outline_rounded, _t('About', 'معلومات', 'About'), isDark, primary),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: _cardDecoration(isDark),
            child: Column(
              children: [
                _aboutTile(
                  icon: Icons.agriculture_rounded,
                  title: 'HarvestMate',
                  subtitle: _t('Farm Management System', 'فارم مینجمنٹ سسٹم', 'Farm Management System'),
                  isDark: isDark,
                  primary: primary,
                ),
                const Divider(height: 20),
                _aboutTile(
                  icon: Icons.code_rounded,
                  title: _t('Version', 'ورژن', 'Version'),
                  subtitle: '1.0.0',
                  isDark: isDark,
                  primary: primary,
                ),
                const Divider(height: 20),
                _aboutTile(
                  icon: Icons.school_rounded,
                  title: _t('University', 'یونیورسٹی', 'University'),
                  subtitle: 'Riphah International University Sahiwal',
                  isDark: isDark,
                  primary: primary,
                ),
                const Divider(height: 20),
                _aboutTile(
                  icon: Icons.people_rounded,
                  title: _t('Developed by', 'ڈویلپرز', 'Developed by'),
                  subtitle: 'Fatima Saleem & Maham Arshad',
                  isDark: isDark,
                  primary: primary,
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Logout Button
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              onPressed: _logout,
              icon: const Icon(Icons.logout_rounded),
              label: Text(
                _t('Logout', 'لاگ آؤٹ', 'Logout'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                elevation: 2,
                shadowColor: Colors.red.withValues(alpha: 0.3),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _sectionHeader(IconData icon, String title, bool isDark, Color primary) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [primary, primary.withValues(alpha: 0.7)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF1A1A1A),
            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
          ),
        ),
      ],
    );
  }

  Widget _aboutTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isDark,
    required Color primary,
  }) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: primary, size: 18),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  BoxDecoration _cardDecoration(bool isDark) {
    return BoxDecoration(
      color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.05),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
      border: Border.all(
        color: isDark ? Colors.grey.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.2),
      ),
    );
  }

  Widget _langChip(String label, String lang, Color primary, bool isDark) {
    final isSelected = _selectedLang == lang;
    return GestureDetector(
      onTap: () => _changeLanguage(lang),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
            colors: [primary, primary.withValues(alpha: 0.8)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
              : null,
          color: isSelected ? null : (isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5)),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? primary : Colors.grey.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? Colors.white : (isDark ? Colors.grey[400] : Colors.grey[700]),
            fontFamily: lang == 'ur' ? 'NotoNastaliqUrdu' : null,
          ),
        ),
      ),
    );
  }
}

// Redirect to reload home screen with new language
class SettingsScreenRedirect extends StatelessWidget {
  const SettingsScreenRedirect({super.key});

  @override
  Widget build(BuildContext context) {
    return const HomeScreen();
  }
}