import 'dart:ui' as ui;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../services/firebase_auth_service.dart';
import '../../utils/auth_session.dart';
import '../../utils/language_manager.dart';
import '../../widgets/voice_text_field.dart';
import '../farmers/farmer_home_screen.dart';
import '../home/home_screen.dart';
import 'otp_screen.dart';
import '../../widgets/language_menu_button.dart';

// ─────────────────────────────────────────────────────────────────────────────
// HCI COMPLIANCE NOTES
// ─────────────────────────────────────────────────────────────────────────────
// Norman's Design Principles:
//   1. Visibility        – Role badge + progress indicator always visible
//   2. Feedback          – Button press animation, loading spinner, error snackbar
//   3. Affordance        – Button looks tappable; input has clear border on focus
//   4. Mapping           – Role color carries over from RoleSelectionScreen
//   5. Constraints       – Phone field: only numeric keyboard shown
//   6. Consistency       – Same card shape, fonts, color system as RoleSelectionScreen
//   7. Mental Model      – Standard login flow: phone → OTP (familiar pattern)
//
// Nielsen's Heuristics:
//   H1  Visibility of system status   – Loading spinner during OTP send
//   H2  Match real world              – Pure Urdu script for Urdu mode, PK flag shown
//   H3  User control & freedom        – Back button always accessible
//   H4  Consistency & standards       – Same primary color as role chosen
//   H5  Error prevention              – Min-length validation before submit
//   H6  Recognition over recall       – Role icon + label badge at top
//   H7  Flexibility & efficiency      – Demo login for testing (power users)
//   H8  Aesthetic & minimalist design – One card, one action, no clutter
//   H9  Help users recover from errors– Friendly error + Demo fallback option
//   H10 Help & documentation          – Privacy note + OTP sub-hint shown
//
// Hick's Law:
//   – Only 2 primary actions: "Get Started" and "Demo Login"
//   – Demo login is secondary (outlined) to reduce visual competition
// ─────────────────────────────────────────────────────────────────────────────

class LoginScreen extends StatefulWidget {
  final String role;
  const LoginScreen({super.key, required this.role});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _phoneController = TextEditingController();
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;
  String _selectedLang = 'en';
  bool _isSendingOtp = false;
  bool _mainBtnPressed = false;

  // ─── FULL TRANSLATIONS ──────────────────────────────────────────────────────
  // Nielsen H2: Pure language in each mode — NO Roman/Urdu mixing
  final Map<String, Map<String, String>> _strings = {
    'en': {
      'operator_login': 'Operator Login',
      'farmer_login': 'Farmer Login',
      'tagline': 'Smart harvesting, made easy.',
      'enter_phone': 'Enter your phone number',
      'phone_hint': 'e.g. 03XX XXXXXXX',
      'otp_will_be_sent': 'You will receive an OTP to verify your identity',
      'get_started': 'Get Started',
      'demo_login': 'Demo Login (OTP: 123456)',
      'demo_login_sub': 'No SMS needed — for project demo & testing',
      'privacy_note': 'HarvestMate — your data is safe',
      'phone_error': 'Please enter a valid phone number (min 10 digits)',
    },
    'ur': {
      // ── ALL PURE URDU — NO ROMAN MIX ────────────────────────────────────────
      'operator_login': 'آپریٹر لاگ اِن',
      'farmer_login': 'کسان لاگ اِن',
      'tagline': 'ذہین کاشتکاری، آسان انداز میں۔',
      'enter_phone': 'اپنا فون نمبر درج کریں',
      'phone_hint': 'مثال: 03XX XXXXXXX',
      'otp_will_be_sent': 'آپ کی شناخت کے لیے OTP بھیجا جائے گا',
      'get_started': 'شروع کریں',
      'demo_login': 'ڈیمو لاگ اِن (OTP: 123456)',
      'demo_login_sub': 'SMS کی ضرورت نہیں — پروجیکٹ ڈیمو کے لیے',
      'privacy_note': 'ہارویسٹ میٹ — آپ کا ڈیٹا محفوظ ہے',
      'phone_error': 'درست فون نمبر درج کریں (کم از کم 10 ہندسے)',
    },
    'roman': {
      'operator_login': 'Operator Login',
      'farmer_login': 'Kisan Login',
      'tagline': 'Zeheen kashtkari, aasaan andaaz mein.',
      'enter_phone': 'Apna phone number likhein',
      'phone_hint': 'Misal: 03XX XXXXXXX',
      'otp_will_be_sent': 'Aapki pehchaan ke liye OTP bheja jayega',
      'get_started': 'Shuru Karein',
      'demo_login': 'Demo Login (OTP: 123456)',
      'demo_login_sub': 'SMS ki zaroorat nahi — project demo ke liye',
      'privacy_note': 'HarvestMate — aapka data mehfooz hai',
      'phone_error': 'Sahi phone number likhein (kam az kam 10 digits)',
    },
  };

  String _t(String key) =>
      _strings[_selectedLang]?[key] ?? _strings['en']![key]!;

  String get _loginLabel => widget.role == 'operator'
      ? _t('operator_login')
      : _t('farmer_login');

  Color get _primary => widget.role == 'operator'
      ? const Color(0xFF2E7D32)
      : const Color(0xFFF57C00);

  @override
  void initState() {
    super.initState();
    _loadLanguage();
    // Entrance animation (Norman: Visibility — content appears gracefully)
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeIn),
    );
    _slideAnim =
        Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero).animate(
          CurvedAnimation(parent: _animController, curve: Curves.easeOut),
        );
    _animController.forward();
  }

  Future<void> _loadLanguage() async {
    final lang = await LanguageManager.getSavedLanguage();
    if (mounted) setState(() => _selectedLang = lang);
  }

  @override
  void dispose() {
    _animController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  // ── Error snackbar helper (Nielsen H9: Help users recover from errors) ───────
  void _showError(String msg, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline_rounded,
                color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                msg,
                style: TextStyle(
                  fontFamily: _selectedLang == 'ur' ? 'NotoNastaliqUrdu' : null,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.red[700],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        action: action,
      ),
    );
  }

  // ── Validate phone (Nielsen H5: Error prevention) ────────────────────────────
  bool _validatePhone() {
    final phone = _phoneController.text.trim();
    if (phone.length < 10) {
      _showError(_t('phone_error'));
      return false;
    }
    return true;
  }

  void _openDemoOtp(String displayPhone, String e164) {
    final demo = FirebaseAuthService.demoOtpResult();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OtpScreen(
          phone: displayPhone,
          e164Phone: e164,
          selectedLang: _selectedLang,
          role: widget.role,
          verificationId: demo.verificationId,
          demoMode: true,
        ),
      ),
    );
  }

  Future<void> _continueWithPhone() async {
    if (!_validatePhone()) return;

    final displayPhone = _phoneController.text.trim();
    final e164 = FirebaseAuthService.normalizePakistanPhone(displayPhone);

    setState(() => _isSendingOtp = true);
    try {
      final result = await FirebaseAuthService.sendOtp(e164);
      if (!mounted) return;

      if (result.verificationId == 'auto-verified' &&
          FirebaseAuthService.isSignedIn) {
        await AuthSession.completeLogin(
          displayPhone: displayPhone,
          role: widget.role,
          e164Phone: e164,
        );
        if (!mounted) return;
        final home = widget.role == 'operator'
            ? const HomeScreen()
            : const FarmerHomeScreen();
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => home),
              (_) => false,
        );
        return;
      }

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OtpScreen(
            phone: displayPhone,
            e164Phone: e164,
            selectedLang: _selectedLang,
            role: widget.role,
            verificationId: result.verificationId,
            resendToken: result.resendToken,
            demoMode: result.usedDemoMode,
          ),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      final friendly = FirebaseAuthService.friendlyErrorMessage(e);
      _showError(
        friendly,
        action: SnackBarAction(
          label: _selectedLang == 'ur' ? 'ڈیمو' : 'Demo',
          textColor: Colors.white,
          onPressed: () => _openDemoOtp(displayPhone, e164),
        ),
      );
    } catch (e) {
      if (mounted) {
        _showError(
          '$e',
          action: SnackBarAction(
            label: _selectedLang == 'ur' ? 'ڈیمو' : 'Demo',
            textColor: Colors.white,
            onPressed: () => _openDemoOtp(displayPhone, e164),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSendingOtp = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isUrdu = _selectedLang == 'ur';

    return Directionality(
      // Norman: Mapping — RTL layout for Urdu speakers
      textDirection: isUrdu ? ui.TextDirection.rtl : ui.TextDirection.ltr,
      child: Scaffold(
        backgroundColor:
        isDark ? const Color(0xFF121212) : const Color(0xFFF5F5F5),
        appBar: AppBar(
          actions: const [LanguageMenuButton()],
          foregroundColor: Colors.white,
          backgroundColor: Colors.transparent,
          elevation: 0,
          // Norman: User control — back always reachable
          // RTL: leading becomes trailing automatically via Directionality
          leading: IconButton(
            icon: Icon(
              isUrdu
                  ? Icons.arrow_forward_ios_rounded
                  : Icons.arrow_back_ios_rounded,
              color: isDark ? Colors.white70 : Colors.black54,
              size: 20,
            ),
            onPressed: () => Navigator.pop(context),
            tooltip: isUrdu ? 'واپس' : 'Back',
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(height: 8),

                    // ── ROLE BADGE ───────────────────────────────────────────
                    // Nielsen H6: Recognition over recall — role always visible
                    // Norman: Consistency — same color as chosen role
                    _RoleBadge(
                      role: widget.role,
                      label: _loginLabel,
                      primary: _primary,
                      isUrdu: isUrdu,
                    ),

                    const SizedBox(height: 28),

                    // ── ROLE ICON ────────────────────────────────────────────
                    // Norman: Mapping — icon matches role (tractor / grass)
                    _RoleAvatar(role: widget.role, primary: _primary),

                    const SizedBox(height: 18),

                    Text(
                      'HarvestMate',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: _primary,
                        letterSpacing: 1,
                      ),
                    ),

                    const SizedBox(height: 6),

                    // Tagline — Nielsen H2: Match real world
                    Text(
                      '🌾  ${_t('tagline')}',
                      style: TextStyle(
                        fontSize: isUrdu ? 14 : 13,
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                        height: isUrdu ? 2.0 : 1.4,
                        fontStyle: FontStyle.italic,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 36),

                    // ── LOGIN CARD ───────────────────────────────────────────
                    // Nielsen H8: Aesthetic & minimalist — one card, one job
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E1E1E)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: _primary.withValues(alpha: 0.08),
                            blurRadius: 24,
                            offset: const Offset(0, 6),
                          ),
                        ],
                        border: Border.all(
                          color: _primary.withValues(alpha: 0.12),
                        ),
                      ),
                      child: Directionality(
                        textDirection: isUrdu ? ui.TextDirection.rtl : ui.TextDirection.ltr,
                        child: Column(
                          crossAxisAlignment: isUrdu
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          children: [
                            // Field label (Norman: Visibility)
                            Text(
                              _t('enter_phone'),
                              style: TextStyle(
                                fontSize: isUrdu ? 16 : 17,
                                fontWeight: FontWeight.w700,
                                color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                height: isUrdu ? 2.0 : 1.2,
                              ),
                            ),

                            const SizedBox(height: 4),

                            // Sub-hint (Nielsen H10: Help)
                            Text(
                              _t('otp_will_be_sent'),
                              style: TextStyle(
                                fontSize: isUrdu ? 12 : 13,
                                color: isDark ? Colors.grey[400] : Colors.grey[600],
                                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                height: isUrdu ? 2.0 : 1.4,
                              ),
                            ),

                            const SizedBox(height: 18),

                            // ── PHONE INPUT ──────────────────────────────────
                            // Norman: Constraints — numeric keyboard only
                            // Phone always LTR regardless of language
                            Directionality(
                              textDirection: ui.TextDirection.ltr,
                              child: VoiceTextField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                textAlign: TextAlign.left,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 1.5,
                                ),
                                decoration: InputDecoration(
                                  prefixIcon: _PhonePrefix(primary: _primary),
                                  hintText: '3XX XXXXXXX',
                                  hintStyle: TextStyle(
                                    color: Colors.grey[400],
                                    letterSpacing: 1,
                                    fontSize: 16,
                                  ),
                                  filled: true,
                                  fillColor: isDark
                                      ? const Color(0xFF2A2A2A)
                                      : const Color(0xFFF5F8F5),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide.none,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide(
                                      color: _primary.withValues(alpha: 0.2),
                                    ),
                                  ),
                                  // Norman: Feedback — border highlights on focus
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide:
                                    BorderSide(color: _primary, width: 2),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 20),

                            // ── PRIMARY CTA: GET STARTED ─────────────────────
                            // Hick's Law: This is the dominant action
                            // Norman: Feedback — press animation via _mainBtnPressed
                            GestureDetector(
                              onTapDown: (_) =>
                                  setState(() => _mainBtnPressed = true),
                              onTapUp: (_) {
                                setState(() => _mainBtnPressed = false);
                                if (!_isSendingOtp) _continueWithPhone();
                              },
                              onTapCancel: () =>
                                  setState(() => _mainBtnPressed = false),
                              child: AnimatedScale(
                                scale: _mainBtnPressed ? 0.97 : 1.0,
                                duration: const Duration(milliseconds: 100),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
                                  width: double.infinity,
                                  height: 54,
                                  decoration: BoxDecoration(
                                    color: _isSendingOtp
                                        ? _primary.withValues(alpha: 0.6)
                                        : _primary,
                                    borderRadius: BorderRadius.circular(14),
                                    boxShadow: [
                                      BoxShadow(
                                        color: _primary.withValues(alpha: _mainBtnPressed ? 0.4 : 0.25),
                                        blurRadius: _mainBtnPressed ? 16 : 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    // Nielsen H1: Visibility of status — spinner when loading
                                    child: _isSendingOtp
                                        ? const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white,
                                      ),
                                    )
                                        : Text(
                                      _t('get_started'),
                                      style: TextStyle(
                                        fontSize: isUrdu ? 16 : 17,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                        fontFamily: isUrdu
                                            ? 'NotoNastaliqUrdu'
                                            : null,
                                        height: isUrdu ? 2.0 : 1.2,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 14),

                            // ── SECONDARY CTA: DEMO LOGIN ────────────────────
                            // Nielsen H7: Flexibility — power users / testers
                            // Hick's Law: Outlined (less weight) vs filled primary
                            OutlinedButton(
                              onPressed: _isSendingOtp
                                  ? null
                                  : () {
                                if (!_validatePhone()) return;
                                _openDemoOtp(
                                  _phoneController.text.trim(),
                                  FirebaseAuthService
                                      .normalizePakistanPhone(
                                    _phoneController.text.trim(),
                                  ),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 14),
                                side: BorderSide(
                                    color: _primary.withValues(alpha: 0.6),
                                    width: 1.5),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Directionality(
                                textDirection: isUrdu ? ui.TextDirection.rtl : ui.TextDirection.ltr,
                                child: Row(
                                  children: [
                                    Icon(Icons.phonelink_lock_rounded,
                                        color: _primary, size: 22),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: isUrdu
                                            ? CrossAxisAlignment.end
                                            : CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _t('demo_login'),
                                            style: TextStyle(
                                              color: _primary,
                                              fontSize: isUrdu ? 13 : 14,
                                              fontWeight: FontWeight.w700,
                                              fontFamily: isUrdu
                                                  ? 'NotoNastaliqUrdu'
                                                  : null,
                                              height: isUrdu ? 2.0 : 1.2,
                                            ),
                                          ),
                                          Text(
                                            _t('demo_login_sub'),
                                            style: TextStyle(
                                              color: isDark
                                                  ? Colors.grey[400]
                                                  : Colors.grey[600],
                                              fontSize: isUrdu ? 11 : 12,
                                              fontFamily: isUrdu
                                                  ? 'NotoNastaliqUrdu'
                                                  : null,
                                              height: isUrdu ? 2.0 : 1.3,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      Icons.arrow_forward_ios_rounded,
                                      size: 14,
                                      color: _primary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ), // end Directionality
                    ),

                    const SizedBox(height: 28),

                    // ── PRIVACY NOTE ─────────────────────────────────────────
                    // Nielsen H10: Help — reassures user about data safety
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.lock_outline_rounded,
                            size: 14,
                            color: isDark ? Colors.grey[500] : Colors.grey[400]),
                        const SizedBox(width: 6),
                        Text(
                          _t('privacy_note'),
                          style: TextStyle(
                            fontSize: isUrdu ? 12 : 11,
                            color:
                            isDark ? Colors.grey[500] : Colors.grey[400],
                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                            height: isUrdu ? 2.0 : 1.3,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SUB-WIDGETS (extracted for clarity — Norman: Consistency)
// ─────────────────────────────────────────────────────────────────────────────

/// Role badge at top — Nielsen H6: Recognition over recall
class _RoleBadge extends StatelessWidget {
  final String role;
  final String label;
  final Color primary;
  final bool isUrdu;

  const _RoleBadge({
    required this.role,
    required this.label,
    required this.primary,
    required this.isUrdu,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: primary.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            role == 'operator'
                ? Icons.agriculture_rounded
                : Icons.grass_rounded,
            color: primary,
            size: 18,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: primary,
              fontWeight: FontWeight.w700,
              fontSize: isUrdu ? 14 : 15,
              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
              height: isUrdu ? 2.0 : 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Circular role avatar — Norman: Mapping
class _RoleAvatar extends StatelessWidget {
  final String role;
  final Color primary;

  const _RoleAvatar({required this.role, required this.primary});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.1),
        shape: BoxShape.circle,
        border: Border.all(color: primary.withValues(alpha: 0.3), width: 2),
      ),
      child: Icon(
        role == 'operator' ? Icons.agriculture_rounded : Icons.grass_rounded,
        size: 52,
        color: primary,
      ),
    );
  }
}

/// PK +92 phone prefix — always LTR (Norman: Consistency)
class _PhonePrefix extends StatelessWidget {
  final Color primary;

  const _PhonePrefix({required this.primary});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'PK',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: primary,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '+92',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: primary,
            ),
          ),
          const SizedBox(width: 8),
          Container(width: 1, height: 22, color: Colors.grey[300]),
        ],
      ),
    );
  }
}