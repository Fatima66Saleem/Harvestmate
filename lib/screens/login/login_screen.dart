import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../services/firebase_auth_service.dart';
import '../../utils/auth_session.dart';
import '../../utils/language_manager.dart';
import '../../widgets/voice_text_field.dart';
import '../farmers/farmer_home_screen.dart';
import '../home/home_screen.dart';
import 'otp_screen.dart';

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

  final Map<String, String> _romanUrdu = {
    'enter_phone': 'Sahi number likhein (03XX XXXXXXX)',
    'otp_will_be_sent': 'OTP se aap verify honge',
    'get_started': 'Shuru Karo',
    'privacy_note': 'HarvestMate — aapka data safe hai',
    'tagline': 'Fasal ki katai, asaan tareeqay se',
    'demo_login': 'Demo Login (OTP: 123456)',
    'demo_login_sub': 'Bina SMS — university / testing ke liye',
  };

  String _demoLoginLabel() {
    if (_selectedLang == 'ur') {
      return 'ڈیمو لاگ اِن (123456)';
    }
    if (_selectedLang == 'roman') {
      return _romanUrdu['demo_login']!;
    }
    return 'Demo Login (OTP: 123456)';
  }

  String _demoLoginSubtitle() {
    if (_selectedLang == 'ur') {
      return 'بغیر SMS — پروجیکٹ / ٹیسٹنگ';
    }
    if (_selectedLang == 'roman') {
      return _romanUrdu['demo_login_sub']!;
    }
    return 'No SMS needed — for project demo & testing';
  }

  String _t(String key) {
    if (_selectedLang == 'roman') {
      return _romanUrdu[key] ?? key.tr();
    }
    return key.tr();
  }

  @override
  void initState() {
    super.initState();
    _loadLanguage();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeIn),
    );
    _slideAnim =
        Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero)
            .animate(CurvedAnimation(
            parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  Future<void> _loadLanguage() async {
    final lang = await LanguageManager.getSavedLanguage();
    setState(() => _selectedLang = lang);
  }

  @override
  void dispose() {
    _animController.dispose();
    _phoneController.dispose();
    super.dispose();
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
    if (_phoneController.text.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_t('enter_phone')),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendly),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: _selectedLang == 'ur' ? 'ڈیمو' : 'Demo',
            textColor: Colors.white,
            onPressed: () => _openDemoOtp(displayPhone, e164),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$e'),
            backgroundColor: Colors.red,
            action: SnackBarAction(
              label: _selectedLang == 'ur' ? 'ڈیمو' : 'Demo',
              textColor: Colors.white,
              onPressed: () => _openDemoOtp(displayPhone, e164),
            ),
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
    final primary = widget.role == 'operator'
        ? const Color(0xFF2E7D32)
        : const Color(0xFFF57C00);
    final isUrdu = _selectedLang == 'ur';

    // ✅ BILKUL SIMPLE - NO Directionality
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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28.0),
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(height: 8),
                    const SizedBox(height: 32),

                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: primary.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            widget.role == 'operator'
                                ? Icons.agriculture_rounded
                                : Icons.person_rounded,
                            color: primary,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            widget.role == 'operator'
                                ? _selectedLang == 'ur'
                                ? 'آپریٹر لاگ ان'
                                : 'Operator Login'
                                : _selectedLang == 'ur'
                                ? 'کسان لاگ ان'
                                : _selectedLang == 'roman'
                                ? 'Kisan Login'
                                : 'Farmer Login',
                            style: TextStyle(
                              color: primary,
                              fontWeight: FontWeight.w600,
                              fontFamily:
                              isUrdu ? 'NotoNastaliqUrdu' : null,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: primary.withValues(alpha: 0.3),
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: Icon(
                          widget.role == 'operator'
                              ? Icons.agriculture_rounded
                              : Icons.person_rounded,
                          size: 56,
                          color: primary,
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    Text(
                      'HarvestMate',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: primary,
                        letterSpacing: 1.2,
                        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      '🌾 ${_t('tagline')}',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark
                            ? Colors.grey[400]
                            : Colors.grey[600],
                        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    const SizedBox(height: 40),

                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E1E1E)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 20,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _t('enter_phone'),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF1A1A1A),
                              fontFamily:
                              isUrdu ? 'NotoNastaliqUrdu' : null,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _t('otp_will_be_sent'),
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark
                                  ? Colors.grey[400]
                                  : Colors.grey[600],
                              fontFamily:
                              isUrdu ? 'NotoNastaliqUrdu' : null,
                            ),
                          ),
                          const SizedBox(height: 20),

                          VoiceTextField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            textAlign: TextAlign.left,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 1.5,
                            ),
                            decoration: InputDecoration(
                              prefixIcon: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 14),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'PK',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: primary,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '+92',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: primary,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      width: 1,
                                      height: 24,
                                      color: Colors.grey[300],
                                    ),
                                  ],
                                ),
                              ),
                              hintText: '3XX XXXXXXX',
                              hintStyle: TextStyle(
                                color: Colors.grey[400],
                                letterSpacing: 1,
                              ),
                              filled: true,
                              fillColor: isDark
                                  ? const Color(0xFF2A2A2A)
                                  : const Color(0xFFF5F5F5),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide:
                                BorderSide(color: primary, width: 2),
                              ),
                            ),
                          ),

                          const SizedBox(height: 20),

                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: ElevatedButton(
                              onPressed:
                                  _isSendingOtp ? null : _continueWithPhone,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: _isSendingOtp
                                  ? const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      _t('get_started'),
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: _isSendingOtp
                                  ? null
                                  : () {
                                      if (_phoneController.text.length < 10) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(_t('enter_phone')),
                                            backgroundColor: Colors.red,
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                        return;
                                      }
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
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                side: BorderSide(color: primary, width: 1.5),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.agriculture_rounded,
                                      color: primary, size: 26),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _demoLoginLabel(),
                                          style: TextStyle(
                                            color: primary,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _demoLoginSubtitle(),
                                          style: TextStyle(
                                            color: isDark
                                                ? Colors.grey[400]
                                                : Colors.grey[600],
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(Icons.arrow_forward_ios_rounded,
                                      size: 16, color: primary),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.lock_outline,
                            size: 14,
                            color: isDark
                                ? Colors.grey[500]
                                : Colors.grey[400]),
                        const SizedBox(width: 6),
                        Text(
                          _t('privacy_note'),
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? Colors.grey[500]
                                : Colors.grey[400],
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