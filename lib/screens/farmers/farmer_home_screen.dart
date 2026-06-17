import 'package:flutter/material.dart';

import 'tabs/fasal_status_screen.dart';
import 'tabs/operators_screen.dart';
import 'tabs/my_deals_screen.dart';
import 'tabs/farmer_profile_screen.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'dart:async';
import '../../utils/language_manager.dart';
import '../../utils/data_sync_notifier.dart';
import '../../utils/profile_pic_manager.dart';
import '../../utils/session_helper.dart';
import '../../utils/ui_constants.dart';
import '../../widgets/language_menu_button.dart';
import 'farmer_dashboard_tab.dart';

// ============================================================
// UTILITY EXTENSIONS
// ============================================================

extension StringExtension on String {
  String formatPhoneNumber() {
    String cleaned = replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.length == 10) {
      return cleaned;
    }
    if (cleaned.length == 11 && cleaned.startsWith('0')) {
      return cleaned.substring(1);
    }
    if (cleaned.length == 12 && cleaned.startsWith('92')) {
      return cleaned.substring(2);
    }
    return cleaned;
  }

  String getDisplayPhone() {
    return '+92 ${formatPhoneNumber()}';
  }
}

// ============================================================
// FARMER HOME SCREEN (MAIN CONTAINER)
// ============================================================

class FarmerHomeScreen extends StatefulWidget {
  const FarmerHomeScreen({super.key});

  @override
  State<FarmerHomeScreen> createState() => _FarmerHomeScreenState();
}

class _FarmerHomeScreenState extends State<FarmerHomeScreen> {
  int _currentIndex = 0;
  String _selectedLang = 'en';
  String _farmerPhone = '';
  String _farmerName = '';
  File? _profilePic;
  bool _isLoading = true;
  String? _error;

  static const _navItems = [
    (icon: Icons.home_rounded, label: 'Home', ur: 'ہوم', ro: 'Home'),
    (icon: Icons.eco_rounded, label: 'My Crop', ur: 'میری فصل', ro: 'Meri Fasal'),
    (icon: Icons.agriculture_rounded, label: 'Operators', ur: 'آپریٹرز', ro: 'Operators'),
    (icon: Icons.handshake_rounded, label: 'Deals', ur: 'سودے', ro: 'Saude'),
    (icon: Icons.person_rounded, label: 'Profile', ur: 'پروفائل', ro: 'Profile'),
  ];

  String _getScreenTitle() {
    final item = _navItems[_currentIndex];
    return _t(item.label, item.ur, item.ro);
  }

  String _t(String en, String ur, String roman) {
    if (_selectedLang == 'ur') return ur;
    if (_selectedLang == 'roman') return roman;
    return en;
  }

  @override
  void initState() {
    super.initState();
    _loadData();
    _loadProfilePic();
    languageNotifier.addListener(_onLangChange);
    dataSyncNotifier.addListener(_onDataSync);
  }

  void _onLangChange() {
    if (mounted) setState(() => _selectedLang = languageNotifier.value);
  }

  void _onDataSync() {
    if (mounted) {
      _loadProfilePic();
      setState(() {});
    }
  }

  Future<void> _loadProfilePic() async {
    final pic = await ProfilePicManager.loadForRole('farmer', _farmerPhone);
    if (mounted) setState(() => _profilePic = pic);
  }

  @override
  void dispose() {
    languageNotifier.removeListener(_onLangChange);
    dataSyncNotifier.removeListener(_onDataSync);
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) {
        setState(() {
          _selectedLang = prefs.getString('language') ?? 'en';
          _farmerPhone =
              prefs.getString('phone_canonical') ?? prefs.getString('phone') ?? '';
          _farmerName = prefs.getString('name') ?? 'Farmer';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted)
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
    }
  }

  bool get isUrdu => _selectedLang == 'ur';

  bool get isRoman => _selectedLang == 'roman';

  Future<bool> _onWillPop() async {
    if (_currentIndex != 0) {
      setState(() => _currentIndex = 0);
      return false;
    }
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_t('Exit App', 'ایپ بند کریں', 'App band kareen')),
        content: Text(
          _t('Are you sure?', 'کیا آپ یقین رکھتے ہیں؟', 'Kya aap sure hain?'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_t('Cancel', 'منسوخ', 'Cancel')),
          ),
          ElevatedButton(
            onPressed: () => SystemNavigator.pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(_t('Exit', 'بند کریں', 'Band Kareen')),
          ),
        ],
      ),
    );
    return shouldExit ?? false;
  }

  Future<void> _logout() async {
    await SessionHelper.confirmLogout(
      context,
      title: _t('Logout', 'لاگ آؤٹ', 'Logout'),
      message: _t(
        'Are you sure?',
        'کیا آپ یقین رکھتے ہیں؟',
        'Kya aap yaqeen rakhte hain?',
      ),
      confirmLabel: _t('Logout', 'لاگ آؤٹ', 'Logout'),
      cancelLabel: _t('Cancel', 'منسوخ', 'Cancel'),
    );
  }

  void _navigate(int index) {
    if (_currentIndex == index) return;
    setState(() => _currentIndex = index);
  }

  List<Widget> get _screens {
    final lk = _selectedLang;
    return [
      FarmerDashboard(
        farmerName: _farmerName,
        farmerPhone: _farmerPhone,
        profilePic: _profilePic,
        onNavigate: _navigate,
      ),
      FasalStatusScreen(
        key: ValueKey('fasal-$lk'),
        selectedLang: _selectedLang,
        t: _t,
        isUrdu: isUrdu,
        isRoman: isRoman,
        farmerPhone: _farmerPhone,
        farmerName: _farmerName,
        profilePic: _profilePic,
      ),
      OperatorsScreen(
        key: ValueKey('ops-$lk'),
        selectedLang: _selectedLang,
        t: _t,
        isUrdu: isUrdu,
        isRoman: isRoman,
        farmerPhone: _farmerPhone,
        profilePic: _profilePic,
      ),
      MyDealsScreen(
        key: ValueKey('deals-$lk'),
        selectedLang: _selectedLang,
        t: _t,
        isUrdu: isUrdu,
        isRoman: isRoman,
        farmerPhone: _farmerPhone,
        profilePic: _profilePic,
      ),
      FarmerProfileScreen(
        key: ValueKey('profile-$lk'),
        selectedLang: _selectedLang,
        t: _t,
        isUrdu: isUrdu,
        isRoman: isRoman,
        farmerPhone: _farmerPhone,
        farmerName: _farmerName,
        profilePic: _profilePic,
        onLogout: _logout,
        onNameUpdated: (name) => setState(() => _farmerName = name),
        onProfilePicUpdated: (pic) => setState(() => _profilePic = pic),
      ),
    ];
  }

  Widget _bottomNav(Color primary) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return NavigationBar(
      selectedIndex: _currentIndex,
      onDestinationSelected: (index) {
        HapticFeedback.selectionClick();
        _navigate(index);
      },
      backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      indicatorColor: primary.withValues(alpha: 0.15),
      labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
      destinations: _navItems
          .map(
            (item) => NavigationDestination(
              icon: Icon(item.icon),
              selectedIcon: Icon(item.icon, color: primary),
              label: _t(item.label, item.ur, item.ro),
            ),
          )
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    if (_isLoading) {
      return Scaffold(
        body: Center(child: CircularProgressIndicator(color: primary)),
      );
    }
    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: UIConstants.red),
              const SizedBox(height: 16),
              Text(_t('Error loading data', 'ڈیٹا لوڈ کرنے میں خرابی', 'Error')),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadData,
                child: Text(_t('Retry', 'دوبارہ کوشش کریں', 'Retry')),
              ),
            ],
          ),
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldExit = await _onWillPop();
        if (shouldExit) SystemNavigator.pop();
      },
      child: Directionality(
        textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor:
              isDark ? const Color(0xFF121212) : const Color(0xFFF5F8F5),
          appBar: AppBar(
            title: Text(
              _getScreenTitle(),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
              ),
            ),
            centerTitle: true,
            actions: const [LanguageMenuButton()],
          ),
          body: IndexedStack(
            index: _currentIndex,
            children: _screens,
          ),
          bottomNavigationBar: _bottomNav(primary),
        ),
      ),
    );
  }
}

// FASAL STATUS SCREEN (COMPLETE FIXED VERSION)
// ============================================================


// ============================================================
// Note: Due to length constraints, the OperatorsScreen, MyDealsScreen,
// and FarmerProfileScreen follow the exact same pattern with:
// - Consistent font sizes using UIConstants
// - Profile picture loading from SharedPreferences using ProfilePicManager
// - All text sizes: title=18, heading=16, body=14, small=12, caption=11, extraSmall=10
// - All icons properly sized
// - Proper RTL support for Urdu
// ============================================================
// ============================================================
// OPERATORS SCREEN (CONSISTENT UI)
// ============================================================
// ============================================================
// UPDATED OPERATORS SCREEN - WITH FARMER PROFILE PICTURES
// ===========================================================

// ============================================================
// OPERATORS SCREEN (Farmer Side)
// ============================================================

// ============================================================
// OPERATORS SCREEN — IMPROVED UI + FULL ALIGNMENT
// ============================================================



// ============================================================
// MY DEALS SCREEN (Farmer Side) - WITH OPERATOR PICTURE & NAME
// ============================================================
// ============================================================
// MY DEALS SCREEN (Farmer Side) - IMPROVED UI + ALIGNMENT
// ============================================================




// ============================================================
// DEAL DETAIL SCREEN
// ============================================================


// ============================================================
// CROP DETAIL SCREEN
// ============================================================


// ============================================================
// FARMER PROFILE SCREEN
// ============================================================


