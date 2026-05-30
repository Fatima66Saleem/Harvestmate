import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../main.dart';
import '../home/home_screen.dart';
import '../farmers/farmer_home_screen.dart';

class OtpScreen extends StatefulWidget {
  final String phone;
  final String selectedLang;
  final String role;
  const OtpScreen({
    super.key,
    required this.phone,
    required this.selectedLang,
    required this.role,
  });

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final List<TextEditingController> _controllers =
  List.generate(4, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(4, (_) => FocusNode());
  bool _isLoading = false;
  final String _demoOtp = '1234';

  final Map<String, Map<String, String>> _strings = {
    'en': {
      'title': 'Verify OTP',
      'subtitle': 'A 4-digit code was sent to',
      'demo': '🔑 Demo OTP: 1234',
      'verify': 'Verify ✓',
      'resend': 'Resend OTP',
      'wrong': 'Wrong OTP! Demo OTP: 1234',
      'resent': 'OTP sent again!',
    },
    'ur': {
      'title': 'OTP تصدیق کریں',
      'subtitle': 'کوڈ بھیجا گیا',
      'demo': '🔑 ڈیمو OTP: 1234',
      'verify': 'تصدیق کریں ✓',
      'resend': 'دوبارہ بھیجیں',
      'wrong': 'غلط OTP! ڈیمو OTP: 1234',
      'resent': 'OTP دوبارہ بھیج دیا!',
    },
    'roman': {
      'title': 'OTP Verify Karein',
      'subtitle': '4-digit code bheja gaya',
      'demo': '🔑 Demo OTP: 1234',
      'verify': 'Verify Karein ✓',
      'resend': 'Dobara Bhejein',
      'wrong': 'Galat OTP! Demo OTP: 1234',
      'resent': 'OTP dobara bhej diya!',
    },
  };

  String _t(String key) {
    final lang = widget.selectedLang == 'roman_ur' ? 'roman' : widget.selectedLang;
    return _strings[lang]?[key] ?? _strings['en']![key]!;
  }

  void _onOtpChanged(String value, int index) {
    if (value.length == 1 && index < 3) {
      _focusNodes[index + 1].requestFocus();
    }
    if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
    final otp = _controllers.map((c) => c.text).join();
    if (otp.length == 4) _verifyOtp(otp);
  }

  Future<void> _verifyOtp(String otp) async {
    if (otp == _demoOtp) {
      setState(() => _isLoading = true);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('phone', widget.phone);
      await prefs.setString('role', widget.role);
      updateUserRole(widget.role);
      if (mounted) {
        if (widget.role == 'operator') {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const HomeScreen()),
                (_) => false,
          );
        } else {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
                builder: (_) => const FarmerHomeScreen()),
                (_) => false,
          );
        }
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_t('wrong')),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      );
      for (var c in _controllers) c.clear();
      _focusNodes[0].requestFocus();
    }
  }

  @override
  void dispose() {
    for (var c in _controllers) c.dispose();
    for (var f in _focusNodes) f.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = widget.role == 'operator'
        ? const Color(0xFF2E7D32)
        : const Color(0xFFF57C00);
    final isUrdu = widget.selectedLang == 'ur';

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
          padding: const EdgeInsets.symmetric(horizontal: 28.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 20),

              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.sms_rounded, size: 40, color: primary),
              ),

              const SizedBox(height: 24),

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
                '+92 ${widget.phone}\n${_t('subtitle')}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                  height: 1.5,
                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                ),
              ),

              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _t('demo'),
                  style: TextStyle(
                    fontSize: 13,
                    color: primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),

              const SizedBox(height: 40),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(4, (index) {
                  return SizedBox(
                    width: 65,
                    height: 65,
                    child: TextField(
                      controller: _controllers[index],
                      focusNode: _focusNodes[index],
                      keyboardType: TextInputType.number,
                      maxLength: 1,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: primary,
                      ),
                      decoration: InputDecoration(
                        counterText: '',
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
                      onChanged: (value) => _onOtpChanged(value, index),
                    ),
                  );
                }),
              ),

              const SizedBox(height: 40),

              _isLoading
                  ? CircularProgressIndicator(color: primary)
                  : SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: () {
                    final otp =
                    _controllers.map((c) => c.text).join();
                    if (otp.length == 4) _verifyOtp(otp);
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

              const SizedBox(height: 20),

              TextButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(_t('resent')),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  );
                },
                child: Text(
                  _t('resend'),
                  style: TextStyle(color: primary),
                ),
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}