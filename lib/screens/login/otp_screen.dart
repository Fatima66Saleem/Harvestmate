import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/firebase_auth_service.dart';
import '../../utils/auth_session.dart';
import '../farmers/farmer_home_screen.dart';
import '../home/home_screen.dart';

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

class _OtpScreenState extends State<OtpScreen> {
  static const int _otpLength = 6;

  final List<TextEditingController> _controllers =
      List.generate(_otpLength, (_) => TextEditingController());
  final List<FocusNode> _focusNodes =
      List.generate(_otpLength, (_) => FocusNode());
  bool _isLoading = false;
  bool _isVerifying = false;
  late String _verificationId;
  int? _resendToken;
  late bool _demoMode;

  bool get _isOperator => widget.role == 'operator';

  String get _roleLabel => _isOperator ? 'Operator' : 'Farmer';

  Map<String, String> _stringsForLang(String lang) {
    final demo = widget.demoMode || _demoMode;
    if (lang == 'ur') {
      return {
        'title': demo ? 'ڈیمو لاگ اِن' : 'OTP تصدیق',
        'subtitle': demo
            ? 'HarvestMate $_roleLabel — کوڈ درج کریں'
            : '+92 ${widget.phone} پر بھیجا گیا کوڈ',
        'hint': demo
            ? 'ڈیمو کوڈ: 123456 (ہر ہندسہ الگ خانے میں)'
            : '6 ہندسوں کا SMS کوڈ درج کریں',
        'verify': 'تصدیق کریں',
        'resend': 'دوبارہ بھیجیں',
        'wrong': demo
            ? 'غلط کوڈ۔ ڈیمو کے لیے 123456 استعمال کریں۔'
            : 'غلط کوڈ۔ دوبارہ کوشش کریں۔',
        'resent': 'OTP دوبارہ بھیج دیا!',
        'error': 'تصدیق نہیں ہوئی',
        'demo_banner':
            'پروجیکٹ ڈیمو — SMS نہیں آئے گی۔ کوڈ: 123456',
      };
    }
    if (lang == 'roman') {
      return {
        'title': demo ? 'Demo Login' : 'OTP Verify',
        'subtitle': demo
            ? 'HarvestMate $_roleLabel — code likhein'
            : '+92 ${widget.phone} par bheja gaya code',
        'hint': demo
            ? 'Demo code: 123456 (har box mein 1 digit)'
            : '6 digit SMS code darj karein',
        'verify': 'Andar jayein',
        'resend': 'Dobara OTP bhejein',
        'wrong': demo
            ? 'Galat code. Demo ke liye 123456 likhein.'
            : 'Galat code. Dobara try karein.',
        'resent': 'OTP dobara bhej diya!',
        'error': 'Verify nahi hua',
        'demo_banner':
            'FYP / testing demo — SMS nahi. Code: 123456',
      };
    }
    return {
      'title': demo ? 'Demo Login' : 'Verify OTP',
      'subtitle': demo
          ? 'HarvestMate $_roleLabel — enter your code'
          : 'Code sent to +92 ${widget.phone}',
      'hint': demo
          ? 'Demo code: 123456 (one digit per box)'
          : 'Enter the 6-digit SMS code',
      'verify': 'Continue',
      'resend': 'Resend OTP',
      'wrong': demo
          ? 'Wrong code. For demo use 123456.'
          : 'Invalid code. Try again.',
      'resent': 'OTP sent again!',
      'error': 'Verification failed',
      'demo_banner':
          'Project demo — no SMS. Use code: 123456',
    };
  }

  late Map<String, String> _strings;

  String _t(String key) => _strings[key] ?? key;

  @override
  void initState() {
    super.initState();
    _verificationId = widget.verificationId;
    _resendToken = widget.resendToken;
    _demoMode = widget.demoMode;
    _refreshStrings();

    if (_verificationId == 'auto-verified' &&
        FirebaseAuthService.isSignedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _completeLogin());
    }
  }

  void _refreshStrings() {
    final lang = widget.selectedLang == 'roman_ur'
        ? 'roman'
        : widget.selectedLang;
    _strings = _stringsForLang(
      ['en', 'ur', 'roman'].contains(lang) ? lang : 'en',
    );
  }

  void _onOtpChanged(String value, int index) {
    if (value.length == 1 && index < _otpLength - 1) {
      _focusNodes[index + 1].requestFocus();
    }
    if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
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

    if (widget.role == 'operator') {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
        (_) => false,
      );
    } else {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const FarmerHomeScreen()),
        (_) => false,
      );
    }
  }

  Future<void> _verifyOtp(String otp) async {
    if (_isVerifying) return;
    _isVerifying = true;
    setState(() => _isLoading = true);
    try {
      if (_verificationId == 'auto-verified' &&
          FirebaseAuthService.isSignedIn) {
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_t('hint')),
          behavior: SnackBarBehavior.floating,
        ),
      );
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_t('resent')),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      _showError(FirebaseAuthService.friendlyErrorMessage(e));
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
    for (final c in _controllers) {
      c.clear();
    }
    _focusNodes[0].requestFocus();
  }

  Widget _buildOtpBoxes(Color primary, bool isDark) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 8.0;
        final totalGap = gap * (_otpLength - 1);
        final boxWidth = (constraints.maxWidth - totalGap) / _otpLength;
        final boxHeight = boxWidth * 1.12;

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_otpLength, (index) {
            return Padding(
              padding: EdgeInsets.only(left: index == 0 ? 0 : gap / 2, right: gap / 2),
              child: SizedBox(
                width: boxWidth,
                height: boxHeight,
                child: TextField(
                  controller: _controllers[index],
                  focusNode: _focusNodes[index],
                  keyboardType: TextInputType.number,
                  maxLength: 1,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: boxWidth * 0.42,
                    fontWeight: FontWeight.bold,
                    color: primary,
                  ),
                  decoration: InputDecoration(
                    counterText: '',
                    filled: true,
                    contentPadding: EdgeInsets.zero,
                    fillColor: isDark
                        ? const Color(0xFF2A2A2A)
                        : Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: isDark
                            ? Colors.grey[700]!
                            : Colors.grey[300]!,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: isDark
                            ? Colors.grey[700]!
                            : Colors.grey[300]!,
                      ),
                    ),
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
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = _isOperator
        ? const Color(0xFF2E7D32)
        : const Color(0xFFF57C00);
    final isUrdu = widget.selectedLang == 'ur';
    final showDemo = widget.demoMode || _demoMode;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_rounded,
              color: isDark ? Colors.white : Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  showDemo ? Icons.agriculture_rounded : Icons.sms_rounded,
                  size: 44,
                  color: primary,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                _t('title'),
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _t('subtitle'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                  height: 1.45,
                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                ),
              ),
              if (showDemo) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: primary.withValues(alpha: 0.35)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded,
                          color: primary, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _t('demo_banner'),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: primary,
                            height: 1.35,
                            fontFamily:
                                isUrdu ? 'NotoNastaliqUrdu' : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF2A2A2A)
                      : const Color(0xFFF0F4F0),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _t('hint'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.grey[300] : Colors.grey[800],
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                ),
              ),
              const SizedBox(height: 28),
              _buildOtpBoxes(primary, isDark),
              const SizedBox(height: 32),
              _isLoading
                  ? CircularProgressIndicator(color: primary)
                  : SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: () {
                          final otp = _controllers.map((c) => c.text).join();
                          if (otp.length == _otpLength) {
                            _verifyOtp(otp);
                          } else {
                            _showError(_t('wrong'));
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          _t('verify'),
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
              if (!showDemo) ...[
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _isLoading ? null : _resendOtp,
                  child: Text(_t('resend'),
                      style: TextStyle(color: primary, fontSize: 15)),
                ),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
