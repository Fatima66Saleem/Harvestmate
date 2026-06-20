import 'dart:ui' as ui;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/firebase_auth_service.dart';
import '../../utils/auth_session.dart';
import '../farmers/farmer_home_screen.dart';
import '../home/home_screen.dart';
import '../../widgets/language_menu_button.dart';

// ─────────────────────────────────────────────────────────────────────────────
// HCI COMPLIANCE NOTES
// ─────────────────────────────────────────────────────────────────────────────
// Norman's Design Principles:
//   1. Visibility        – OTP boxes clearly show filled/empty state
//   2. Feedback          – Auto-advance focus on digit entry; scale on verify press
//   3. Affordance        – Each box looks like an input field (border, fill)
//   4. Mapping           – 6 separate boxes = 6-digit code (1:1 mapping)
//   5. Constraints       – maxLength:1 + numeric keyboard = no wrong input possible
//   6. Consistency       – Same role color, card style, font rules as LoginScreen
//   7. Mental Model      – OTP boxes are universally understood pattern
//
// Nielsen's Heuristics:
//   H1  Visibility of system status   – Loading spinner replaces verify button
//   H2  Match real world              – Pure Urdu for Urdu mode; demo banner in lang
//   H3  User control & freedom        – Back button; resend option
//   H4  Consistency & standards       – Role color, RTL, font = same as prev screens
//   H5  Error prevention              – Auto-verify when 6 digits filled
//   H6  Recognition over recall       – Demo banner shows code: 123456 visibly
//   H9  Help users recover            – On wrong code: boxes clear, focus on box 1
//   H10 Help & documentation          – Hint bar always visible above boxes
//
// Hick's Law:
//   – Only 1 primary action: Verify
//   – Resend is secondary (text button, lower weight)
//   – Auto-verify removes need to press button at all (reduces to 0 decisions)
// ─────────────────────────────────────────────────────────────────────────────

class OtpScreen extends StatefulWidget {
  final String phone;
  final String e164Phone;
  final String selectedLang;
  final String role;
  final String verificationId;
  final int? resendToken;
  final bool demoMode;

  const OtpScreen({
    super.key,
    required this.phone,
    required this.e164Phone,
    required this.selectedLang,
    required this.role,
    required this.verificationId,
    this.resendToken,
    this.demoMode = false,
  });

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen>
    with SingleTickerProviderStateMixin {
  static const int _otpLength = 6;

  final List<TextEditingController> _controllers =
  List.generate(_otpLength, (_) => TextEditingController());
  final List<FocusNode> _focusNodes =
  List.generate(_otpLength, (_) => FocusNode());

  bool _isLoading = false;
  bool _isVerifying = false;
  bool _verifyPressed = false;
  late String _verificationId;
  int? _resendToken;
  late bool _demoMode;

  // Entrance animation (Norman: Visibility)
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  bool get _isOperator => widget.role == 'operator';
  String get _roleLabel => _isOperator
      ? (_lang == 'ur' ? 'آپریٹر' : 'Operator')
      : (_lang == 'ur' ? 'کسان' : _lang == 'roman' ? 'Kisan' : 'Farmer');

  String get _lang {
    final l = widget.selectedLang == 'roman_ur' ? 'roman' : widget.selectedLang;
    return ['en', 'ur', 'roman'].contains(l) ? l : 'en';
  }

  // ─── FULL TRANSLATIONS — ALL PURE IN EACH LANGUAGE ──────────────────────────
  Map<String, String> _stringsForLang(String lang) {
    final demo = widget.demoMode || _demoMode;
    if (lang == 'ur') {
      return {
        'title': demo ? 'ڈیمو لاگ اِن' : 'OTP تصدیق',
        'subtitle': demo
            ? 'ہارویسٹ میٹ $_roleLabel — اپنا کوڈ درج کریں'
            : 'کوڈ +92 ${widget.phone} پر بھیجا گیا',
        'hint': demo
            ? 'ڈیمو کوڈ: 123456 (ہر خانے میں ایک ہندسہ)'
            : '6 ہندسوں کا SMS کوڈ درج کریں',
        'verify': 'تصدیق کریں',
        'resend': 'دوبارہ OTP بھیجیں',
        'wrong': demo
            ? 'غلط کوڈ۔ ڈیمو کے لیے 123456 استعمال کریں۔'
            : 'غلط کوڈ۔ دوبارہ کوشش کریں۔',
        'resent': 'OTP دوبارہ بھیج دیا گیا!',
        'error': 'تصدیق نہیں ہو سکی',
        'demo_banner': 'پروجیکٹ ڈیمو — SMS نہیں آئے گی۔ کوڈ: 123456',
        'incomplete': 'براہ کرم تمام 6 خانے بھریں',
      };
    }
    if (lang == 'roman') {
      return {
        'title': demo ? 'Demo Login' : 'OTP Verify karein',
        'subtitle': demo
            ? 'HarvestMate $_roleLabel — apna code likhein'
            : 'Code +92 ${widget.phone} par bheja gaya',
        'hint': demo
            ? 'Demo code: 123456 (har khaane mein ek digit)'
            : '6 digit SMS code darj karein',
        'verify': 'Andar Jayein',
        'resend': 'Dobara OTP bhejein',
        'wrong': demo
            ? 'Galat code. Demo ke liye 123456 likhein.'
            : 'Galat code. Dobara koshish karein.',
        'resent': 'OTP dobara bhej diya gaya!',
        'error': 'Tasdeeq nahi ho saki',
        'demo_banner': 'Project demo — SMS nahi aayegi. Code: 123456',
        'incomplete': 'Meherbani kar ke tamam 6 khaane bharein',
      };
    }
    // English (default)
    return {
      'title': demo ? 'Demo Login' : 'Verify OTP',
      'subtitle': demo
          ? 'HarvestMate $_roleLabel — enter your code'
          : 'Code sent to +92 ${widget.phone}',
      'hint': demo
          ? 'Demo code: 123456 (one digit per box)'
          : 'Enter the 6-digit SMS code',
      'verify': 'Verify & Continue',
      'resend': 'Resend OTP',
      'wrong': demo
          ? 'Wrong code. Use 123456 for demo.'
          : 'Invalid code. Please try again.',
      'resent': 'OTP has been resent!',
      'error': 'Verification failed',
      'demo_banner': 'Project demo — no SMS. Use code: 123456',
      'incomplete': 'Please fill all 6 boxes',
    };
  }

  late Map<String, String> _strings;
  String _t(String key) => _strings[key] ?? key;

  void _refreshStrings() {
    _strings = _stringsForLang(_lang);
  }

  @override
  void initState() {
    super.initState();
    _verificationId = widget.verificationId;
    _resendToken = widget.resendToken;
    _demoMode = widget.demoMode;
    _refreshStrings();

    // Entrance animation
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeIn);
    _slideAnim =
        Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero).animate(
            CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut));
    _fadeCtrl.forward();

    if (_verificationId == 'auto-verified' && FirebaseAuthService.isSignedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _completeLogin());
    }
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  // ── OTP box input handler (Norman: Feedback + Constraints) ──────────────────
  void _onOtpChanged(String value, int index) {
    if (value.length == 1 && index < _otpLength - 1) {
      _focusNodes[index + 1].requestFocus();
    }
    if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
    // Hick's Law: auto-verify — removes the need to press button
    final otp = _controllers.map((c) => c.text).join();
    if (otp.length == _otpLength && !_isVerifying) _verifyOtp(otp);
  }

  Future<void> _completeLogin() async {
    await AuthSession.completeLogin(
      displayPhone: widget.phone,
      role: widget.role,
      e164Phone: widget.e164Phone,
      demoMode: _demoMode,
    );
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => widget.role == 'operator'
            ? const HomeScreen()
            : const FarmerHomeScreen(),
      ),
          (_) => false,
    );
  }

  Future<void> _verifyOtp(String otp) async {
    if (_isVerifying) return;
    _isVerifying = true;
    setState(() => _isLoading = true);
    try {
      if (_verificationId == 'auto-verified' && FirebaseAuthService.isSignedIn) {
        await _completeLogin();
        return;
      }
      if (_demoMode && (otp == '123456' || otp == '1234')) {
        await _completeLogin();
        return;
      }
      await FirebaseAuthService.verifyOtp(
        verificationId: _verificationId,
        smsCode: otp,
        demoMode: _demoMode,
      );
      await _completeLogin();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'already-signed-in' || e.code == 'offline-demo') {
        await _completeLogin();
        return;
      }
      // Nielsen H9: Help user recover — clear boxes, refocus box 1
      _showError(_t('wrong'));
    } catch (e) {
      _showError('${_t('error')}: $e');
    } finally {
      _isVerifying = false;
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resendOtp() async {
    if (_demoMode) {
      _showInfo(_t('hint'));
      return;
    }
    setState(() => _isLoading = true);
    try {
      final result = await FirebaseAuthService.sendOtp(
        widget.e164Phone,
        forceResendingToken: _resendToken,
      );
      setState(() {
        _verificationId = result.verificationId;
        _resendToken = result.resendToken;
        _demoMode = result.usedDemoMode;
        _refreshStrings();
      });
      if (mounted) _showInfo(_t('resent'));
    } on FirebaseAuthException catch (e) {
      _showError(FirebaseAuthService.friendlyErrorMessage(e));
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Nielsen H9: Error snackbar — clear boxes + icon
  void _showError(String message) {
    final isUrdu = _lang == 'ur';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline_rounded,
                color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                  height: isUrdu ? 2.0 : 1.3,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.red[700],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 4),
      ),
    );
    // Clear all boxes and refocus first (Norman: Feedback)
    for (final c in _controllers) {
      c.clear();
    }
    _focusNodes[0].requestFocus();
  }

  void _showInfo(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ── OTP BOXES (Norman: Mapping — 6 boxes = 6 digits, 1:1) ───────────────────
  Widget _buildOtpBoxes(Color primary, bool isDark) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 10.0;
        final totalGap = gap * (_otpLength - 1);
        final boxWidth = (constraints.maxWidth - totalGap) / _otpLength;
        final boxHeight = boxWidth * 1.15;

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_otpLength, (index) {
            return Padding(
              padding: EdgeInsets.only(
                left: index == 0 ? 0 : gap / 2,
                right: index == _otpLength - 1 ? 0 : gap / 2,
              ),
              child: SizedBox(
                width: boxWidth,
                height: boxHeight,
                child: TextField(
                  controller: _controllers[index],
                  focusNode: _focusNodes[index],
                  keyboardType: TextInputType.number,
                  maxLength: 1,
                  textAlign: TextAlign.center,
                  // Norman: Constraints — only 1 digit possible per box
                  style: TextStyle(
                    fontSize: boxWidth * 0.44,
                    fontWeight: FontWeight.w800,
                    color: primary,
                  ),
                  decoration: InputDecoration(
                    counterText: '',
                    filled: true,
                    contentPadding: EdgeInsets.zero,
                    fillColor: isDark
                        ? const Color(0xFF1E1E1E)
                        : const Color(0xFFF5F5F5),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: isDark ? Colors.grey[700]! : Colors.grey[300]!,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: primary.withValues(alpha: 0.25),
                        width: 1.5,
                      ),
                    ),
                    // Norman: Feedback — focus border thickens visibly
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: primary, width: 2.5),
                    ),
                  ),
                  onChanged: (value) => _onOtpChanged(value, index),
                ),
              ),
            );
          }),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary =
    _isOperator ? const Color(0xFF2E7D32) : const Color(0xFFF57C00);
    final isUrdu = _lang == 'ur';
    final showDemo = widget.demoMode || _demoMode;

    return Directionality(
      // Norman: Mapping — RTL for Urdu
      textDirection: isUrdu ? ui.TextDirection.rtl : ui.TextDirection.ltr,
      child: Scaffold(
        backgroundColor:
        isDark ? const Color(0xFF121212) : const Color(0xFFF5F5F5),
        appBar: AppBar(
          actions: const [LanguageMenuButton()],
          foregroundColor: Colors.white,
          backgroundColor: Colors.transparent,
          elevation: 0,
          // Norman: User control — back always available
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
                    const SizedBox(height: 12),

                    // ── STATUS ICON ───────────────────────────────────────────
                    // Norman: Visibility — icon changes for demo vs real OTP
                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                        border:
                        Border.all(color: primary.withValues(alpha: 0.25), width: 2),
                      ),
                      child: Icon(
                        showDemo
                            ? Icons.phonelink_lock_rounded
                            : Icons.sms_rounded,
                        size: 44,
                        color: primary,
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Title
                    Text(
                      _t('title'),
                      style: TextStyle(
                        fontSize: isUrdu ? 22 : 24,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                        height: isUrdu ? 2.0 : 1.2,
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Subtitle — Nielsen H2: Match real world
                    Text(
                      _t('subtitle'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: isUrdu ? 13 : 14,
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                        height: isUrdu ? 2.0 : 1.5,
                      ),
                    ),

                    // ── DEMO BANNER ───────────────────────────────────────────
                    // Nielsen H6: Recognition — code 123456 always visible
                    if (showDemo) ...[
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: primary.withValues(alpha: 0.35)),
                        ),
                        child: Directionality(
                          textDirection: isUrdu ? ui.TextDirection.rtl : ui.TextDirection.ltr,
                          child: Row(
                            children: [
                              Icon(Icons.info_outline_rounded,
                                  color: primary, size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _t('demo_banner'),
                                  style: TextStyle(
                                    fontSize: isUrdu ? 12 : 13,
                                    fontWeight: FontWeight.w600,
                                    color: primary,
                                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                    height: isUrdu ? 2.0 : 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    // ── HINT BAR ──────────────────────────────────────────────
                    // Nielsen H10: Help always visible
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E1E1E)
                            : const Color(0xFFF0F0F0),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Directionality(
                        textDirection: isUrdu ? ui.TextDirection.rtl : ui.TextDirection.ltr,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.lightbulb_outline_rounded,
                                size: 14,
                                color: isDark ? Colors.grey[400] : Colors.grey[700]),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                _t('hint'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: isUrdu ? 12 : 13,
                                  fontWeight: FontWeight.w500,
                                  color: isDark
                                      ? Colors.grey[300]
                                      : Colors.grey[800],
                                  fontFamily:
                                  isUrdu ? 'NotoNastaliqUrdu' : null,
                                  height: isUrdu ? 2.0 : 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ), // end Directionality hint bar
                    ),

                    const SizedBox(height: 28),

                    // ── OTP BOXES ────────────────────────────────────────────
                    // Norman: Mapping + Constraints + Feedback
                    _buildOtpBoxes(primary, isDark),

                    const SizedBox(height: 32),

                    // ── VERIFY BUTTON ────────────────────────────────────────
                    // Nielsen H1: Status visible — spinner replaces button
                    // Hick's Law: Only 1 primary action
                    _isLoading
                        ? CircularProgressIndicator(color: primary)
                        : GestureDetector(
                      onTapDown: (_) =>
                          setState(() => _verifyPressed = true),
                      onTapUp: (_) {
                        setState(() => _verifyPressed = false);
                        final otp =
                        _controllers.map((c) => c.text).join();
                        if (otp.length == _otpLength) {
                          _verifyOtp(otp);
                        } else {
                          _showError(_t('incomplete'));
                        }
                      },
                      onTapCancel: () =>
                          setState(() => _verifyPressed = false),
                      child: AnimatedScale(
                        // Norman: Feedback — scale on press
                        scale: _verifyPressed ? 0.97 : 1.0,
                        duration: const Duration(milliseconds: 100),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: double.infinity,
                          height: 54,
                          decoration: BoxDecoration(
                            color: primary,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: primary.withValues(alpha: _verifyPressed ? 0.4 : 0.25),
                                blurRadius:
                                _verifyPressed ? 18 : 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              _t('verify'),
                              style: TextStyle(
                                fontSize: isUrdu ? 16 : 17,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                fontFamily:
                                isUrdu ? 'NotoNastaliqUrdu' : null,
                                height: isUrdu ? 2.0 : 1.2,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // ── RESEND (secondary — Hick's Law: less visual weight) ──
                    if (!showDemo) ...[
                      const SizedBox(height: 10),
                      TextButton.icon(
                        onPressed: _isLoading ? null : _resendOtp,
                        icon: Icon(Icons.refresh_rounded,
                            color: primary, size: 18),
                        label: Text(
                          _t('resend'),
                          style: TextStyle(
                            color: primary,
                            fontSize: isUrdu ? 13 : 14,
                            fontFamily:
                            isUrdu ? 'NotoNastaliqUrdu' : null,
                            height: isUrdu ? 2.0 : 1.3,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 32),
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