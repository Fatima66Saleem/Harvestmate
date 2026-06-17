import 'dart:ui' as ui;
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

// ─────────────────────────────────────────────────────────────────────────────
// HCI COMPLIANCE NOTES
// ─────────────────────────────────────────────────────────────────────────────
// Norman's Design Principles:
//   1. Visibility        – Active language badge and clear role icons visible
//   2. Feedback          – Tap ripple + scale animation on role cards
//   3. Affordance        – Cards look tappable (shadow + arrow icon)
//   4. Mapping           – Icons map to real-world roles (tractor=operator, person=farmer)
//   5. Constraints       – Only 2 role choices (Hick's Law: reduces decision time)
//   6. Consistency       – Same card shape, spacing, color scheme throughout
//   7. Mental Model      – Language stays top-right where users expect settings
//
// Nielsen's Heuristics:
//   H1  Visibility of system status      – selected language highlighted
//   H2  Match real world                 – Urdu script for Urdu speakers
//   H3  User control & freedom           – Can change language anytime
//   H4  Consistency & standards          – uniform card design
//   H5  Error prevention                 – auto-login check before showing screen
//   H6  Recognition over recall          – icons + labels (not just text)
//   H8  Aesthetic & minimalist design    – only 2 cards, no clutter
//   H10 Help & documentation             – desc text under each role
//
// Hick's Law:
//   – Only 2 role options presented → minimal decision time
//   – Language selector: 3 options (unavoidable but grouped together)
// ─────────────────────────────────────────────────────────────────────────────

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen>
    with SingleTickerProviderStateMixin {
  String _selectedLang = 'en';

  // ── Pressed state for feedback (Norman: Feedback) ──────────────────────────
  bool _operatorPressed = false;
  bool _farmerPressed = false;

  // ── Animation controller for entrance (Norman: Visibility) ─────────────────
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  // ─── FULL TRANSLATIONS ──────────────────────────────────────────────────────
  // Heuristic H2: Match real world language — pure Urdu (no Roman mix in Urdu mode)
  final Map<String, Map<String, String>> _strings = {
    'en': {
      'welcome': 'Welcome to HarvestMate',
      'tagline': 'Smart farming, simplified.',
      'choose': 'Select your role to continue',
      'operator': 'Operator',
      'operator_desc': 'Manage jobs, workers & profit',
      'farmer': 'Farmer',
      'farmer_desc': 'Share crop info & get deals',
      'hint': 'Tap a card to get started',
      'lang_label': 'Language',
    },
    'ur': {
      // ── ALL STRINGS IN PURE URDU — NO ROMAN MIXING ──────────────────────────
      'welcome': 'ہارویسٹ میٹ میں خوش آمدید',
      'tagline': 'ذہین کاشتکاری، آسان انداز میں۔',
      'choose': 'جاری رکھنے کے لیے اپنا کردار منتخب کریں',
      'operator': 'آپریٹر',
      'operator_desc': 'کام، مزدور اور منافع منظم کریں',
      'farmer': 'کسان',
      'farmer_desc': 'فصل کی معلومات شیئر کریں اور سودے حاصل کریں',
      'hint': 'شروع کرنے کے لیے کارڈ پر تھپکی دیں',
      'lang_label': 'زبان',
    },
    'roman': {
      'welcome': 'HarvestMate mein Khush Amdeed',
      'tagline': 'Zeheen kashtkari, aasaan andaaz mein.',
      'choose': 'Jaari rakhne ke liye apna kirdar chunein',
      'operator': 'Operator',
      'operator_desc': 'Kaam, mazdoor aur munafa manage karein',
      'farmer': 'Kisan',
      'farmer_desc': 'Fasal ki info share karein aur saude hasil karein',
      'hint': 'Shuru karne ke liye card tap karein',
      'lang_label': 'Zuban',
    },
  };

  String _t(String key) =>
      _strings[_selectedLang]?[key] ?? _strings['en']![key]!;

  @override
  void initState() {
    super.initState();

    // Entrance fade animation (Norman: Visibility — content appears gracefully)
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeIn);
    _fadeCtrl.forward();

    _loadLanguage();
    _checkExistingLogin();
    languageNotifier.addListener(_onLanguageChange);
  }

  void _onLanguageChange() {
    if (mounted) setState(() => _selectedLang = languageNotifier.value);
  }

  Future<void> _checkExistingLogin() async {
    final valid = await AuthSession.hasValidSession();
    if (!valid) return;
    final prefs = await SharedPreferences.getInstance();
    final role = prefs.getString('role');
    if (role != null && mounted) {
      updateUserRole(role);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
          role == 'operator' ? const HomeScreen() : const FarmerHomeScreen(),
        ),
      );
    }
  }

  Future<void> _loadLanguage() async {
    final lang = await LanguageManager.getSavedLanguage();
    if (mounted) setState(() => _selectedLang = lang);
  }

  Future<void> _changeLanguage(String lang) async {
    await LanguageManager.changeLanguage(lang);
  }

  void _goToLogin(String role) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => LoginScreen(role: role)),
    );
  }

  @override
  void dispose() {
    languageNotifier.removeListener(_onLanguageChange);
    _fadeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final isUrdu = _selectedLang == 'ur';

    return Directionality(
      // Norman: Mapping — RTL only for Urdu, LTR for others
      textDirection: isUrdu ? ui.TextDirection.rtl : ui.TextDirection.ltr,
      child: Scaffold(
        backgroundColor:
        isDark ? const Color(0xFF121212) : const Color(0xFFF5F5F5),
        body: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 16),

                  // ── TOP BAR: Language + Theme ────────────────────────────────
                  // Nielsen H3: User control — language & theme switchable always
                  // Nielsen H1: Status visible — active language highlighted
                  _buildTopBar(isDark, primary, isUrdu),

                  const Spacer(flex: 1),

                  // ── LOGO + HEADLINE ──────────────────────────────────────────
                  // Norman: Visibility — brand identity clear at top
                  const AppLogo(size: 100, showText: false),
                  const SizedBox(height: 20),

                  Text(
                    _t('welcome'),
                    style: TextStyle(
                      fontSize: isUrdu ? 24 : 26,
                      fontWeight: FontWeight.w800,
                      color: primary,
                      fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                      height: isUrdu ? 2.0 : 1.2,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 6),

                  // Tagline — Nielsen H2: Match real world with friendly copy
                  Text(
                    _t('tagline'),
                    style: TextStyle(
                      fontSize: isUrdu ? 14 : 13,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                      fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                      height: isUrdu ? 2.0 : 1.4,
                      fontStyle: FontStyle.italic,
                    ),
                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 30),

                  // ── ROLE INSTRUCTION ─────────────────────────────────────────
                  // Nielsen H6: Recognition over recall — explicit instruction
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: primary.withValues(alpha: 0.2)),
                    ),
                    child: Text(
                      _t('choose'),
                      style: TextStyle(
                        fontSize: isUrdu ? 13 : 12,
                        color: primary,
                        fontWeight: FontWeight.w600,
                        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                        height: isUrdu ? 2.0 : 1.3,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── ROLE CARDS ───────────────────────────────────────────────
                  // Hick's Law: Only 2 choices → fastest possible decision
                  // Norman: Affordance — cards look tappable
                  // Norman: Feedback — scale animation on press
                  _roleCard(
                    icon: Icons.agriculture_rounded,
                    color: const Color(0xFF2E7D32),
                    title: _t('operator'),
                    desc: _t('operator_desc'),
                    isDark: isDark,
                    isUrdu: isUrdu,
                    isPressed: _operatorPressed,
                    onTapDown: () =>
                        setState(() => _operatorPressed = true),
                    onTapUp: () {
                      setState(() => _operatorPressed = false);
                      _goToLogin('operator');
                    },
                    onTapCancel: () =>
                        setState(() => _operatorPressed = false),
                  ),

                  const SizedBox(height: 16),

                  _roleCard(
                    icon: Icons.grass_rounded,
                    color: const Color(0xFFF57C00),
                    title: _t('farmer'),
                    desc: _t('farmer_desc'),
                    isDark: isDark,
                    isUrdu: isUrdu,
                    isPressed: _farmerPressed,
                    onTapDown: () => setState(() => _farmerPressed = true),
                    onTapUp: () {
                      setState(() => _farmerPressed = false);
                      _goToLogin('farmer');
                    },
                    onTapCancel: () => setState(() => _farmerPressed = false),
                  ),

                  const SizedBox(height: 20),

                  // ── HINT TEXT ─────────────────────────────────────────────────
                  // Nielsen H10: Help — subtle guidance for new users
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.touch_app_rounded,
                          size: 14, color: Colors.grey[500]),
                      const SizedBox(width: 4),
                      Text(
                        _t('hint'),
                        style: TextStyle(
                          fontSize: isUrdu ? 12 : 11,
                          color: Colors.grey[500],
                          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                          height: isUrdu ? 2.0 : 1.3,
                        ),
                      ),
                    ],
                  ),

                  const Spacer(flex: 2),

                  // ── FOOTER ────────────────────────────────────────────────────
                  Text(
                    AppInfo.footer,
                    style: TextStyle(fontSize: 11, color: Colors.grey[400]),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── TOP BAR WIDGET ──────────────────────────────────────────────────────────
  Widget _buildTopBar(bool isDark, Color primary, bool isUrdu) {
    return Row(
      // Norman: Consistency — language label + buttons grouped clearly
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Language label on left (Nielsen H2: match real world labeling)
        Text(
          _t('lang_label'),
          style: TextStyle(
            fontSize: isUrdu ? 12 : 11,
            color: isDark ? Colors.grey[500] : Colors.grey[600],
            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
          ),
        ),

        Row(
          children: [
            _langBtn('EN', 'en', primary, isDark),
            const SizedBox(width: 6),
            _langBtn('اردو', 'ur', primary, isDark),
            const SizedBox(width: 6),
            _langBtn('Roman', 'roman', primary, isDark),
            const SizedBox(width: 8),
            // Theme toggle — Norman: User control & freedom
            GestureDetector(
              onTap: toggleTheme,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.amber.withValues(alpha: 0.15)
                      : Colors.grey.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isDark
                        ? Colors.amber.withValues(alpha: 0.4)
                        : Colors.grey.withValues(alpha: 0.3),
                  ),
                ),
                child: Icon(
                  isDark ? Icons.wb_sunny_rounded : Icons.nightlight_rounded,
                  size: 16,
                  color: isDark ? Colors.amber : Colors.grey[700],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── ROLE CARD WIDGET ────────────────────────────────────────────────────────
  Widget _roleCard({
    required IconData icon,
    required Color color,
    required String title,
    required String desc,
    required bool isDark,
    required bool isUrdu,
    required bool isPressed,
    required VoidCallback onTapDown,
    required VoidCallback onTapUp,
    required VoidCallback onTapCancel,
  }) {
    return GestureDetector(
      // Norman: Feedback — immediate visual response on press
      onTapDown: (_) => onTapDown(),
      onTapUp: (_) => onTapUp(),
      onTapCancel: onTapCancel,
      child: AnimatedScale(
        // Norman: Feedback — scale down on press like a real button
        scale: isPressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: isPressed
                ? (isDark
                ? color.withValues(alpha: 0.15)
                : color.withValues(alpha: 0.07))
                : (isDark ? const Color(0xFF1E1E1E) : Colors.white),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isPressed ? color : color.withValues(alpha: 0.25),
              width: isPressed ? 2.5 : 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: isPressed ? 0.2 : 0.08),
                blurRadius: isPressed ? 16 : 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          // Directionality on Row ensures RTL order: arrow | text | icon (Urdu)
          child: Directionality(
            textDirection: isUrdu ? ui.TextDirection.rtl : ui.TextDirection.ltr,
            child: Row(
              children: [
                // Icon container — Norman: Mapping (icon represents the role)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: isPressed ? 0.2 : 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: color, size: 28),
                ),

                const SizedBox(width: 16),

                Expanded(
                  child: Column(
                    crossAxisAlignment: isUrdu
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        textDirection: isUrdu ? ui.TextDirection.rtl : ui.TextDirection.ltr,
                        style: TextStyle(
                          fontSize: isUrdu ? 17 : 18,
                          fontWeight: FontWeight.w700,
                          color: color,
                          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                          height: isUrdu ? 2.0 : 1.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        desc,
                        textDirection: isUrdu ? ui.TextDirection.rtl : ui.TextDirection.ltr,
                        style: TextStyle(
                          fontSize: isUrdu ? 12 : 13,
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                          height: isUrdu ? 2.0 : 1.4,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                // Arrow icon — Norman: Affordance (shows it's navigable)
                // In RTL: arrow auto-flips to left side via Directionality
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: color,
                    size: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── LANGUAGE BUTTON ─────────────────────────────────────────────────────────
  // Nielsen H1: Visibility of system status — active lang clearly shown
  Widget _langBtn(String label, String lang, Color primary, bool isDark) {
    final isSelected = _selectedLang == lang;
    return GestureDetector(
      onTap: () => _changeLanguage(lang),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? primary.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? primary : Colors.grey.withValues(alpha: 0.35),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.normal,
            color: isSelected
                ? primary
                : (isDark ? Colors.grey[400] : Colors.grey[600]),
          ),
        ),
      ),
    );
  }
}