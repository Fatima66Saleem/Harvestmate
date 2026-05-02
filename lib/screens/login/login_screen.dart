import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../utils/language_manager.dart';
import '../home/home_screen.dart';
import '../farmers/farmer_home_screen.dart'; // ← yeh add karo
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

  final Map<String, String> _romanUrdu = {
    'enter_phone': 'Phone Number Likhein',
    'otp_will_be_sent': 'Hum aapko OTP bhejenge',
    'get_started': 'Shuru Karo',
    'privacy_note': 'Aapka data safe hai',
    'tagline': 'Fasal ki katai, asaan tareeqay se',
  };

  String _t(String key) {
    if (_selectedLang == 'roman_ur') {
      return _romanUrdu[key] ?? key.tr();
    }
    return key.tr();
  }

  @override
  void initState() {
    super.initState();
    _checkLogin();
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

  Future<void> _changeLanguage(String lang) async {
    await LanguageManager.changeLanguage(context, lang);
    setState(() => _selectedLang = lang);
  }

  @override
  void dispose() {
    _animController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _checkLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final phone = prefs.getString('phone');
    final savedRole = prefs.getString('role');
    if (phone != null && savedRole != null && mounted) {
      if (savedRole == 'operator') {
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

  void _continueWithPhone() {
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
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OtpScreen(
          phone: _phoneController.text,
          selectedLang: _selectedLang,
          role: widget.role,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = widget.role == 'operator'
        ? const Color(0xFF2E7D32)
        : const Color(0xFFF57C00);
    final isUrdu = _selectedLang == 'ur';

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

                    // ── Language selector ─────────────────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        _langButton('EN', 'en', primary, isDark),
                        const SizedBox(width: 8),
                        _langButton('اردو', 'ur', primary, isDark),
                        const SizedBox(width: 8),
                        _langButton('Roman', 'roman_ur', primary, isDark),
                      ],
                    ),

                    const SizedBox(height: 32),

                    // ── Role badge ────────────────────────────────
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
                                : _selectedLang == 'roman_ur'
                                ? 'Operator Login'
                                : 'Operator Login'
                                : _selectedLang == 'ur'
                                ? 'کسان لاگ ان'
                                : _selectedLang == 'roman_ur'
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

                    // ── Logo ──────────────────────────────────────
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
                      'app_name'.tr(),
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

                    // ── Card ──────────────────────────────────────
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

                          // ── Phone input ───────────────────────
                          TextField(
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
                                    const Text('🇵🇰',
                                        style: TextStyle(fontSize: 20)),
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
                              onPressed: _continueWithPhone,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                _t('get_started'),
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                ),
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

  Widget _langButton(
      String label, String lang, Color primary, bool isDark) {
    final isSelected = _selectedLang == lang;
    return GestureDetector(
      onTap: () => _changeLanguage(lang),
      child: Container(
        padding:
        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? primary.withValues(alpha: 0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? primary
                : Colors.grey.withValues(alpha: 0.4),
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight:
            isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected
                ? primary
                : (isDark ? Colors.grey[400] : Colors.grey[600]),
          ),
        ),
      ),
    );
  }
}