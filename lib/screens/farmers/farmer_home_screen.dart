import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'dart:async';
import 'dart:convert';
import '../../utils/language_manager.dart';
import '../../main.dart';
import '../../db/database.dart';
import '../../screens/login/role_selection_screen.dart';
import 'package:drift/drift.dart' show Value;
import '../../db/database_instance.dart';
import 'package:fl_chart/fl_chart.dart';

// ============================================================
// SYNC NOTIFIER - For cross-screen data synchronization
// ============================================================

class DataSyncNotifier extends ChangeNotifier {
  static final DataSyncNotifier _instance = DataSyncNotifier._internal();

  factory DataSyncNotifier() => _instance;

  DataSyncNotifier._internal();

  int _refreshCounter = 0;
  String? _lastUpdatedScreen;

  int get refreshCounter => _refreshCounter;

  String? get lastUpdatedScreen => _lastUpdatedScreen;

  void notifyDataChanged({required String screenName}) {
    _refreshCounter++;
    _lastUpdatedScreen = screenName;
    notifyListeners();
  }

  void refreshScreen(String screenName) {
    notifyDataChanged(screenName: screenName);
  }
}

final dataSyncNotifier = DataSyncNotifier();

// ============================================================
// CONSTANTS FOR CONSISTENT UI
// ============================================================

class UIConstants {
  static const Color primaryOrange = Color(0xFFF57C00);
  static const Color green = Color(0xFF2E7D32);
  static const Color amber = Color(0xFFF9A825);
  static const Color blue = Color(0xFF1976D2);
  static const Color purple = Color(0xFF7B1FA2);
  static const Color red = Color(0xFFD32F2F);

  static const double borderRadiusMedium = 20.0;
  static const double borderRadiusSmall = 12.0;
  static const double borderRadiusLarge = 24.0;

  static const double paddingMedium = 16.0;
  static const double paddingLarge = 20.0;
  static const double paddingSmall = 12.0;
  static const double paddingExtraSmall = 8.0;

  static const double fontSizeTitle = 18.0;
  static const double fontSizeHeading = 16.0;
  static const double fontSizeBody = 14.0;
  static const double fontSizeSmall = 12.0;
  static const double fontSizeCaption = 11.0;
  static const double fontSizeExtraSmall = 10.0;

  static const double iconSizeMedium = 22.0;
  static const double iconSizeSmall = 18.0;
  static const double iconSizeLarge = 30.0;
  static const double iconSizeExtraLarge = 48.0;

  static const Duration animationDuration = Duration(milliseconds: 300);
}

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
// PROFILE PICTURE UTILITY
// ============================================================

class ProfilePicManager {
  static Future<File?> getProfilePic(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    final picPath = prefs.getString('profile_pic_$phone');
    if (picPath != null && File(picPath).existsSync()) {
      return File(picPath);
    }
    return null;
  }

  static Future<void> saveProfilePic(String phone, String path) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('profile_pic_$phone', path);
  }

  static Future<void> deleteProfilePic(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('profile_pic_$phone');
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

class _FarmerHomeScreenState extends State<FarmerHomeScreen>
    with TickerProviderStateMixin {
  int _currentIndex = 0;
  String _selectedLang = 'en';
  String _farmerPhone = '';
  String _farmerName = '';
  File? _profilePic;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnim;
  bool _isLoading = true;
  String? _error;

  List<String> _getNavTitles() {
    if (_selectedLang == 'ur') {
      return ['ہوم', 'میری فصل', 'آپریٹرز', 'سودے', 'پروفائل'];
    } else if (_selectedLang == 'roman') {
      return ['Ghar', 'Meri Fasal', 'Operators', 'Saude', 'Profile'];
    }
    return ['Home', 'My Crop', 'Operators', 'Deals', 'Profile'];
  }

  String _getScreenTitle() {
    final titles = _getNavTitles();
    return titles[_currentIndex];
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
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _fadeAnim = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _fadeController, curve: Curves.easeIn));
    _fadeController.forward();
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
    final pic = await ProfilePicManager.getProfilePic(_farmerPhone);
    if (mounted && pic != null) {
      setState(() => _profilePic = pic);
    }
  }

  @override
  void dispose() {
    languageNotifier.removeListener(_onLangChange);
    dataSyncNotifier.removeListener(_onDataSync);
    _fadeController.dispose();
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
          _farmerPhone = prefs.getString('phone') ?? '';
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
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_t('Logout', 'لاگ آؤٹ', 'Logout')),
        content: Text(
          _t('Are you sure?', 'کیا آپ یقین رکھتے ہیں؟', 'Sure hain?'),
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
            ),
            child: Text(_t('Logout', 'لاگ آؤٹ', 'Logout')),
          ),
        ],
      ),
    );
    if (confirm == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('phone');
      await prefs.remove('role');
      await prefs.remove('name');
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
          (route) => false,
        );
      }
    }
  }

  void _navigate(int index) {
    if (_currentIndex == index) return;
    setState(() => _currentIndex = index);
    _fadeController.reset();
    _fadeController.forward();
  }

  List<Widget> get _screens => [
    FarmerDashboard(
      selectedLang: _selectedLang,
      t: _t,
      isUrdu: isUrdu,
      isRoman: isRoman,
      farmerName: _farmerName,
      farmerPhone: _farmerPhone,
      profilePic: _profilePic,
      onNavigate: _navigate,
    ),
    FasalStatusScreen(
      selectedLang: _selectedLang,
      t: _t,
      isUrdu: isUrdu,
      isRoman: isRoman,
      farmerPhone: _farmerPhone,
      farmerName: _farmerName,
      profilePic: _profilePic,
    ),
    OperatorsScreen(
      selectedLang: _selectedLang,
      t: _t,
      isUrdu: isUrdu,
      isRoman: isRoman,
      farmerPhone: _farmerPhone,
      profilePic: _profilePic,
    ),
    MyDealsScreen(
      selectedLang: _selectedLang,
      t: _t,
      isUrdu: isUrdu,
      isRoman: isRoman,
      farmerPhone: _farmerPhone,
      profilePic: _profilePic,
    ),
    FarmerProfileScreen(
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

  Widget _buildLanguageToggle() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const orange = Color(0xFFE87722);

    return Container(
      margin: const EdgeInsets.only(right: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: PopupMenuButton<String>(
        offset: const Offset(0, 45),
        color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: EdgeInsets.zero,
        icon: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _selectedLang == 'en'
                    ? '🇬🇧'
                    : (_selectedLang == 'ur' ? '🇵🇰' : '🇮🇳'),
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(width: 6),
              Text(
                _selectedLang == 'en'
                    ? 'EN'
                    : (_selectedLang == 'ur' ? 'اردو' : 'ROM'),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
              const Icon(Icons.arrow_drop_down, color: Colors.white, size: 20),
            ],
          ),
        ),
        onSelected: (String value) {
          languageNotifier.value = value;
          SharedPreferences.getInstance().then((prefs) {
            prefs.setString('language', value);
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                value == 'ur'
                    ? '✅ زبان تبدیل ہو گئی! اردو'
                    : value == 'roman'
                    ? '✅ Language changed to Roman Urdu!'
                    : '✅ Language changed to English!',
              ),
              backgroundColor: const Color(0xFF2E7D32),
              duration: const Duration(seconds: 1),
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
        itemBuilder: (context) => [
          const PopupMenuItem(
            value: 'en',
            child: Row(
              children: [Text('🇬🇧'), SizedBox(width: 12), Text('English')],
            ),
          ),
          const PopupMenuItem(
            value: 'ur',
            child: Row(
              children: [Text('🇵🇰'), SizedBox(width: 12), Text('اردو')],
            ),
          ),
          const PopupMenuItem(
            value: 'roman',
            child: Row(
              children: [Text('🇮🇳'), SizedBox(width: 12), Text('Roman Urdu')],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const orange = Color(0xFFE87722);

    if (_isLoading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                _t('Loading...', 'لوڈ ہو رہا ہے...', 'Loading...'),
                style: const TextStyle(fontSize: 15),
              ),
            ],
          ),
        ),
      );
    }
    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                _t(
                  'Error loading data',
                  'ڈیٹا لوڈ کرنے میں خرابی',
                  'Error loading data',
                ),
                style: const TextStyle(fontSize: 15),
              ),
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
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) {
          final shouldExit = await _onWillPop();
          if (shouldExit) SystemNavigator.pop();
        }
      },
      child: Directionality(
        textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          appBar: AppBar(
            title: Text(
              _getScreenTitle(),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            centerTitle: true,
            elevation: 0,
            backgroundColor: orange,
            foregroundColor: Colors.white,
            actions: [_buildLanguageToggle()],
          ),
          drawer: Drawer(
            backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            width: 280,
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 50, 20, 24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [orange, orange.withOpacity(0.8)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Hero(
                        tag: 'profileHero',
                        child: CircleAvatar(
                          radius: 40,
                          backgroundColor: Colors.white.withOpacity(0.2),
                          backgroundImage: _profilePic != null
                              ? FileImage(_profilePic!)
                              : null,
                          child: _profilePic == null
                              ? Icon(
                                  Icons.agriculture_rounded,
                                  size: 40,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        child: Text(
                          _farmerName,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Container(
                          child: Text(
                            '+92 ${_farmerPhone}',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.white.withOpacity(0.8),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _t('Farmer', 'کسان', 'Kisan'),
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      ...List.generate(5, (i) {
                        final icons = [
                          Icons.home_outlined,
                          Icons.grass_outlined,
                          Icons.people_outline,
                          Icons.handshake_outlined,
                          Icons.person_outline,
                        ];
                        final selIcons = [
                          Icons.home_rounded,
                          Icons.grass_rounded,
                          Icons.people_rounded,
                          Icons.handshake_rounded,
                          Icons.person_rounded,
                        ];
                        final navTitles = _getNavTitles();
                        final isSelected = _currentIndex == i;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(vertical: 2),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? orange.withOpacity(0.1)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            leading: Icon(
                              isSelected ? selIcons[i] : icons[i],
                              color: isSelected
                                  ? orange
                                  : (isDark
                                        ? Colors.white70
                                        : Colors.grey[700]),
                              size: 24,
                            ),
                            title: Text(
                              navTitles[i],
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: isSelected
                                    ? orange
                                    : (isDark
                                          ? Colors.white70
                                          : Colors.grey[800]),
                                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () {
                              _navigate(i);
                              Navigator.pop(context);
                            },
                          ),
                        );
                      }),
                      const Divider(height: 24, thickness: 1),
                      ListTile(
                        leading: Icon(
                          Icons.logout_rounded,
                          color: Colors.red.withOpacity(0.8),
                          size: 24,
                        ),
                        title: Text(
                          _t('Logout', 'لاگ آؤٹ', 'Logout'),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: Colors.red.withOpacity(0.8),
                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                          ),
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          _logout();
                        },
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.agriculture_rounded,
                            size: 14,
                            color: Color(0xFFE87722),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'HarvestMate 🌾',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFFE87722),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'v1.0 | Riphah International University',
                        style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          body: FadeTransition(
            opacity: _fadeAnim,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) =>
                  FadeTransition(opacity: animation, child: child),
              child: KeyedSubtree(
                key: ValueKey(_currentIndex),
                child: _screens[_currentIndex],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
// ============================================================
// FARMER DASHBOARD (NO OVERFLOW - FULLY RESPONSIVE)
// ============================================================

class FarmerDashboard extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final bool isRoman;
  final String farmerName;
  final String farmerPhone;
  final File? profilePic;
  final Function(int) onNavigate;

  const FarmerDashboard({
    super.key,
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.isRoman,
    required this.farmerName,
    required this.farmerPhone,
    this.profilePic,
    required this.onNavigate,
  });

  @override
  State<FarmerDashboard> createState() => _FarmerDashboardState();
}

class _FarmerDashboardState extends State<FarmerDashboard>
    with SingleTickerProviderStateMixin {
  int _activeCrops = 0;
  int _activeDeals = 0;
  int _totalReviews = 0;
  bool _isLoading = true;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  static const Color _orange = Color(0xFFE87722);
  static const Color _green = Color(0xFF2D7A45);
  static const Color _amber = Color(0xFFD4870F);
  static const Color _blue = Color(0xFF1976D2);
  static const Color _purple = Color(0xFF7B1FA2);

  bool get isUrdu => widget.isUrdu;

  bool get isRoman => widget.isRoman;

  String _t(String en, String ur, String roman) {
    if (widget.isUrdu) return ur;
    if (widget.isRoman) return roman;
    return en;
  }

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOutCubic,
    );
    _fadeController.forward();
    _loadStats();
    dataSyncNotifier.addListener(_onDataSync);
  }

  void _onDataSync() {
    if (mounted) _loadStats();
  }

  @override
  void dispose() {
    dataSyncNotifier.removeListener(_onDataSync);
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _loadStats() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final crops = await database.getFasalInfoByFarmer(widget.farmerPhone);
      final deals = await database.getDealsByFarmer(widget.farmerPhone);
      final acceptedDeals = deals.where((d) => d.status == 'accepted').length;
      final reviews = await database.getReviewsByFarmer(widget.farmerPhone);

      if (mounted) {
        setState(() {
          _activeCrops = crops.length;
          _activeDeals = acceptedDeals;
          _totalReviews = reviews.length;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF6F3EE);
    final cardBg = isDark ? const Color(0xFF2A2A2D) : Colors.white;

    return Directionality(
      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: bg,
        body: FadeTransition(
          opacity: _fadeAnimation,
          child: RefreshIndicator(
            onRefresh: _loadStats,
            color: _orange,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Profile Card
                  TweenAnimationBuilder(
                    tween: Tween<double>(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 600),
                    builder: (context, double value, child) {
                      return Transform.scale(
                        scale: value.clamp(0.0, 1.0),
                        child: Opacity(
                          opacity: value.clamp(0.0, 1.0),
                          child: child,
                        ),
                      );
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [_orange, _orange.withOpacity(0.85)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: _orange.withOpacity(0.4),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 75,
                            height: 75,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                            ),
                            child: ClipOval(
                              child: widget.profilePic != null
                                  ? Image.file(
                                      widget.profilePic!,
                                      fit: BoxFit.cover,
                                    )
                                  : Icon(
                                      Icons.person_rounded,
                                      size: 42,
                                      color: Colors.white,
                                    ),
                            ),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.waving_hand,
                                      color: Colors.white.withOpacity(0.9),
                                      size: 18,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        _t(
                                          'Welcome back!',
                                          'خوش آمدید!',
                                          'Welcome back!',
                                        ),
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.white.withOpacity(0.9),
                                          fontFamily: isUrdu
                                              ? 'NotoNastaliqUrdu'
                                              : null,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  widget.farmerName,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.phone,
                                          size: 12,
                                          color: Colors.white.withOpacity(0.8),
                                        ),
                                        const SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                            widget.farmerPhone
                                                .getDisplayPhone(),
                                            style: const TextStyle(
                                              fontSize: 13,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Statistics Section (Horizontal Scroll - No Overflow)
                  TweenAnimationBuilder(
                    tween: Tween<double>(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 700),
                    builder: (context, double value, child) {
                      return Transform.translate(
                        offset: Offset(0, 20 * (1 - value.clamp(0.0, 1.0))),
                        child: Opacity(
                          opacity: value.clamp(0.0, 1.0),
                          child: child,
                        ),
                      );
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.06),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: _orange.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  Icons.analytics_rounded,
                                  color: _orange,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                _t('Statistics', 'اعدادوشمار', 'Statistics'),
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? Colors.white : Colors.black87,
                                  fontFamily: isUrdu
                                      ? 'NotoNastaliqUrdu'
                                      : null,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (_isLoading)
                            const Center(child: CircularProgressIndicator())
                          else
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              child: Row(
                                children: [
                                  _buildStatCard(
                                    Icons.grass_rounded,
                                    _activeCrops.toString(),
                                    _t('Crops', 'فصلیں', 'Fasalein'),
                                    _green,
                                    isDark,
                                  ),
                                  const SizedBox(width: 12),
                                  _buildStatCard(
                                    Icons.handshake_rounded,
                                    _activeDeals.toString(),
                                    _t(
                                      'Active Deals',
                                      'فعال سودے',
                                      'Active Saude',
                                    ),
                                    _orange,
                                    isDark,
                                  ),
                                  const SizedBox(width: 12),
                                  _buildStatCard(
                                    Icons.star_rounded,
                                    _totalReviews.toString(),
                                    _t('Reviews', 'جائزے', 'Reviews'),
                                    _amber,
                                    isDark,
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Quick Actions Section (Responsive Grid - No Overflow)
                  TweenAnimationBuilder(
                    tween: Tween<double>(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 800),
                    builder: (context, double value, child) {
                      return Transform.scale(
                        scale: value.clamp(0.0, 1.0),
                        child: Opacity(
                          opacity: value.clamp(0.0, 1.0),
                          child: child,
                        ),
                      );
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.06),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: _orange.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  Icons.flash_on_rounded,
                                  color: _orange,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                _t(
                                  'Quick Actions',
                                  'فوری اقدامات',
                                  'Quick Actions',
                                ),
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? Colors.white : Colors.black87,
                                  fontFamily: isUrdu
                                      ? 'NotoNastaliqUrdu'
                                      : null,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              // Responsive columns
                              int crossAxisCount = constraints.maxWidth > 550 ? 4 : 2;

                              // URDU CHECK: Agar Urdu hai toh aspect ratio kam (matlab card ki height zyada) karni padegi
                              double childAspectRatio = constraints.maxWidth > 550
                                  ? 1.1
                                  : (isUrdu ? 0.85 : 1.0); // Urdu ke liye height barha di (0.85 kiya)

                              return GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  childAspectRatio: childAspectRatio,
                                ),
                                itemCount: 4,
                                itemBuilder: (context, index) {
                                  final actions = [
                                    {'icon': Icons.grass_rounded, 'color': _green, 'title': _t('My Crop', 'میری فصل', 'Meri Fasal'), 'subtitle': _t('Upload & edit', 'اپ لوڈ اور ترمیم', 'Upload & edit'), 'onTap': () => widget.onNavigate(1)},
                                    {'icon': Icons.people_rounded, 'color': _blue, 'title': _t('Operators', 'آپریٹرز', 'Operators'), 'subtitle': _t('Find operators', 'آپریٹرز ڈھونڈیں', 'Operators dhundein'), 'onTap': () => widget.onNavigate(2)},
                                    {'icon': Icons.handshake_rounded, 'color': _orange, 'title': _t('My Deals', 'میرے سودے', 'Mere Saude'), 'subtitle': _t('View deals', 'سودے دیکھیں', 'Saude dekhein'), 'onTap': () => widget.onNavigate(3)},
                                    {'icon': Icons.person_rounded, 'color': _purple, 'title': _t('Profile', 'پروفائل', 'Profile'), 'subtitle': _t('My account', 'میرا اکاؤنٹ', 'Mera account'), 'onTap': () => widget.onNavigate(4)},
                                  ];
                                  final action = actions[index];
                                  return TweenAnimationBuilder(
                                    tween: Tween<double>(begin: 0, end: 1),
                                    duration: Duration(milliseconds: 300 + (index * 80)),
                                    curve: Curves.easeOutBack,
                                    builder: (context, double value, child) {
                                      return Transform.scale(
                                        scale: value.clamp(0.0, 1.0),
                                        child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
                                      );
                                    },
                                    child: GestureDetector(
                                      onTap: action['onTap'] as VoidCallback,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6), // Padding thodi optimize ki
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: isDark
                                                ? [const Color(0xFF1E1E1E), const Color(0xFF2A2A2A)]
                                                : [Colors.white, const Color(0xFFF8F9FA)],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ),
                                          borderRadius: BorderRadius.circular(20),
                                          boxShadow: [
                                            BoxShadow(
                                              color: (action['color'] as Color).withOpacity(0.15),
                                              blurRadius: 10,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                          border: Border.all(color: (action['color'] as Color).withOpacity(0.2)),
                                        ),
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(10), // Safe icon padding
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  colors: [(action['color'] as Color).withOpacity(0.15), (action['color'] as Color).withOpacity(0.05)],
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                ),
                                                borderRadius: BorderRadius.circular(18),
                                              ),
                                              child: Icon(action['icon'] as IconData, color: action['color'] as Color, size: 28), // Icon size thoda responsive kiya
                                            ),
                                            const SizedBox(height: 8),
                                            Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 4), // Text spacing safety
                                              child: Text(
                                                action['title'] as String,
                                                style: TextStyle(
                                                  fontSize: isUrdu ? 13 : 14, // Urdu font size thoda chota kiya taake wrap na ho
                                                  fontWeight: FontWeight.w700,
                                                  color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                                                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                                ),
                                                textAlign: TextAlign.center,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 4),
                                              child: Text(
                                                action['subtitle'] as String,
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  color: Colors.grey[500],
                                                  fontWeight: FontWeight.w500,
                                                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                                ),
                                                textAlign: TextAlign.center,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Tips Section
                  TweenAnimationBuilder(
                    tween: Tween<double>(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 900),
                    builder: (context, double value, child) {
                      return Transform.translate(
                        offset: Offset(0, 30 * (1 - value.clamp(0.0, 1.0))),
                        child: Opacity(
                          opacity: value.clamp(0.0, 1.0),
                          child: child,
                        ),
                      );
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.06),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: _orange.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  Icons.lightbulb_rounded,
                                  color: _orange,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                _t(
                                  'Tips & Insights',
                                  'نکات اور بصیرت',
                                  'Tips aur Baseerat',
                                ),
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: isDark ? Colors.white : Colors.black87,
                                  fontFamily: isUrdu
                                      ? 'NotoNastaliqUrdu'
                                      : null,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _buildTipCard(
                            icon: Icons.photo_camera,
                            title: _t(
                              'Clear Photos',
                              'واضح تصاویر',
                              'Wazeh Tasaveer',
                            ),
                            description: _t(
                              'Upload clear crop photos for better matching',
                              'بہتر میچنگ کے لیے واضح تصاویر اپ لوڈ کریں',
                              'Behtar matching ke liye wazeh tasaveer upload karein',
                            ),
                            isDark: isDark,
                          ),
                          const SizedBox(height: 12),
                          _buildTipCard(
                            icon: Icons.star_rate,
                            title: _t(
                              'Rate Operators',
                              'آپریٹرز کو ریٹ کریں',
                              'Operators Ko Rate Karein',
                            ),
                            description: _t(
                              'Rate operators after harvest for better service',
                              'کٹائی کے بعد آپریٹر کو ریٹ کریں',
                              'Katai ke baad operator ko rate karein',
                            ),
                            isDark: isDark,
                          ),
                          const SizedBox(height: 12),
                          _buildTipCard(
                            icon: Icons.notifications_active,
                            title: _t(
                              'Stay Updated',
                              'اپ ڈیٹ رہیں',
                              'Update Rahein',
                            ),
                            description: _t(
                              'Enable notifications for new deals',
                              'نئے سودوں کے لیے اطلاعات کو فعال کریں',
                              'Naye saudon ke liye ittilaat ko faaal karein',
                            ),
                            isDark: isDark,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(
    IconData icon,
    String value,
    String label,
    Color color,
    bool isDark,
  ) {
    return Container(
      width: 115,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: isDark ? color.withOpacity(0.12) : color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2), width: 1),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(isDark ? 0.25 : 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : const Color(0xFF1A1A1A),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey[500],
              fontWeight: FontWeight.w500,
              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildTipCard({
    required IconData icon,
    required String title,
    required String description,
    required bool isDark,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1E1E1E), const Color(0xFF2A2A2A)]
              : [Colors.white, const Color(0xFFF8F9FA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _orange.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: _orange, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[500],
                    height: 1.4,
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
// ============================================================
// FASAL STATUS SCREEN (COMPLETE FIXED VERSION)
// ============================================================

class FasalStatusScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final bool isRoman;
  final String farmerPhone;
  final String farmerName;
  final File? profilePic;

  const FasalStatusScreen({
    super.key,
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.isRoman,
    required this.farmerPhone,
    required this.farmerName,
    this.profilePic,
  });

  @override
  State<FasalStatusScreen> createState() => _FasalStatusScreenState();
}

class _FasalStatusScreenState extends State<FasalStatusScreen>
    with TickerProviderStateMixin {
  List<File> _cropImages = [];
  double _readyPercent = 50;
  String _cropType = '';
  bool _isCustom = false;
  late TabController _tabController;

  final _customCtrl = TextEditingController();
  final _acresCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  bool _isSaving = false;
  bool _isLoading = false;
  List<FasalInfoData> _myFasals = [];
  FasalInfoData? _editingFasal;
  FasalInfoData? _lastDeletedCrop;
  Timer? _undoTimer;
  File? _profilePic;

  Map<int, File?> _cropFarmerProfilePics = {};

  final FocusNode _nameFocus = FocusNode();
  final FocusNode _acresFocus = FocusNode();
  final FocusNode _locationFocus = FocusNode();
  final FocusNode _notesFocus = FocusNode();

  List<String> _getCropsList() {
    if (widget.isUrdu) {
      return ['گندم', 'چاول', 'کپاس', 'گنا', 'مکئی', 'سورج مکھی', 'دیگر'];
    } else if (widget.isRoman) {
      return [
        'Gandum',
        'Chawal',
        'Kapas',
        'Ganna',
        'Makai',
        'Suraj Mukhi',
        'Other',
      ];
    }
    return [
      'Wheat',
      'Rice',
      'Cotton',
      'Sugarcane',
      'Corn',
      'Sunflower',
      'Other',
    ];
  }

  String _getValidCropType() {
    final cropsList = _getCropsList();
    if (cropsList.contains(_cropType)) return _cropType;
    return cropsList[0];
  }

  void _updateCropTypeForLanguage() {
    final displayCrop = _getDisplayCrop(_getEnglishCrop(_cropType));
    final cropsList = _getCropsList();
    if (cropsList.contains(displayCrop)) {
      setState(() => _cropType = displayCrop);
    } else {
      setState(() => _cropType = cropsList[0]);
    }
  }

  String _getEnglishCrop(String displayCrop) {
    final Map<String, String> cropMap = {
      'گندم': 'Wheat',
      'چاول': 'Rice',
      'کپاس': 'Cotton',
      'گنا': 'Sugarcane',
      'مکئی': 'Corn',
      'سورج مکھی': 'Sunflower',
      'دیگر': 'Other',
      'Gandum': 'Wheat',
      'Chawal': 'Rice',
      'Kapas': 'Cotton',
      'Ganna': 'Sugarcane',
      'Makai': 'Corn',
      'Suraj Mukhi': 'Sunflower',
      'Other': 'Other',
    };
    return cropMap[displayCrop] ?? displayCrop;
  }

  String _getDisplayCrop(String englishCrop) {
    if (widget.isUrdu) {
      switch (englishCrop) {
        case 'Wheat':
          return 'گندم';
        case 'Rice':
          return 'چاول';
        case 'Cotton':
          return 'کپاس';
        case 'Sugarcane':
          return 'گنا';
        case 'Corn':
          return 'مکئی';
        case 'Sunflower':
          return 'سورج مکھی';
        default:
          return englishCrop;
      }
    } else if (widget.isRoman) {
      switch (englishCrop) {
        case 'Wheat':
          return 'Gandum';
        case 'Rice':
          return 'Chawal';
        case 'Cotton':
          return 'Kapas';
        case 'Sugarcane':
          return 'Ganna';
        case 'Corn':
          return 'Makai';
        case 'Sunflower':
          return 'Suraj Mukhi';
        default:
          return englishCrop;
      }
    }
    return englishCrop;
  }

  String _t(String en, String ur, String roman) {
    if (widget.isUrdu) return ur;
    if (widget.isRoman) return roman;
    return en;
  }

  Color _getReadyColor(double percent) {
    if (percent < 40) return const Color(0xFFCB3333);
    if (percent < 70) return Colors.orange;
    return const Color(0xFF2D7A45);
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (widget.isUrdu) {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} سال پہلے';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} مہینے پہلے';
      if (diff.inDays > 0) return '${diff.inDays} دن پہلے';
      if (diff.inHours > 0) return '${diff.inHours} گھنٹے پہلے';
      if (diff.inMinutes > 0) return '${diff.inMinutes} منٹ پہلے';
      return 'ابھی ابھی';
    } else if (widget.isRoman) {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} saal pehle';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} mahine pehle';
      if (diff.inDays > 0) return '${diff.inDays} din pehle';
      if (diff.inHours > 0) return '${diff.inHours} ghante pehle';
      if (diff.inMinutes > 0) return '${diff.inMinutes} minute pehle';
      return 'abhi abhi';
    } else {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()}y ago';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()}mo ago';
      if (diff.inDays > 0) return '${diff.inDays}d ago';
      if (diff.inHours > 0) return '${diff.inHours}h ago';
      if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
      return 'Just now';
    }
  }

  void _showSnackBar(String message, Color color, {int duration = 2}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
            fontSize: 14,
          ),
        ),
        backgroundColor: color,
        duration: Duration(seconds: duration),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _loadPersonalInfo() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _nameCtrl.text = prefs.getString('name') ?? widget.farmerName;
        _phoneCtrl.text = prefs.getString('phone') ?? widget.farmerPhone;
        _addressCtrl.text = prefs.getString('address') ?? '';
      });
    }
  }

  Future<void> _loadProfilePic() async {
    final pic = await ProfilePicManager.getProfilePic(widget.farmerPhone);
    if (mounted && pic != null) {
      setState(() => _profilePic = pic);
    } else if (widget.profilePic != null) {
      setState(() => _profilePic = widget.profilePic);
    }
  }

  Future<void> _loadFarmerProfilePicsForCrops() async {
    for (final crop in _myFasals) {
      final pic = await ProfilePicManager.getProfilePic(crop.farmerPhone);
      if (pic != null) {
        _cropFarmerProfilePics[crop.id] = pic;
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _savePersonalInfo() async {
    if (_nameCtrl.text.trim().isEmpty) {
      _showSnackBar(
        _t('Name is required', 'نام ضروری ہے', 'Naam zaroori hai'),
        const Color(0xFFCB3333),
      );
      return;
    }
    setState(() => _isSaving = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('name', _nameCtrl.text.trim());
      await prefs.setString('address', _addressCtrl.text.trim());

      for (final crop in _myFasals) {
        await database.updateFasalInfo(
          FasalInfoCompanion(
            id: Value(crop.id),
            farmerPhone: Value(crop.farmerPhone),
            farmerName: Value(_nameCtrl.text.trim()),
            cropType: Value(crop.cropType),
            acres: Value(crop.acres),
            readyPercent: Value(crop.readyPercent),
            location: Value(crop.location),
            photoPath: Value(crop.photoPath),
            notes: Value(crop.notes),
            isAvailable: Value(crop.isAvailable),
            updatedAt: Value(crop.updatedAt),
          ),
        );
      }

      _showSnackBar(
        _t('Info saved!', 'معلومات محفوظ!', 'Info save!'),
        const Color(0xFF2D7A45),
      );
      dataSyncNotifier.notifyDataChanged(screenName: 'FasalStatusScreen');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickProfilePic() async {
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          _t('Select Source', 'ماخذ منتخب کریں', 'Source Choose Karein'),
          style: TextStyle(
            fontSize: 18,
            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(context, ImageSource.gallery),
            icon: const Icon(Icons.photo_library, size: 22),
            label: Text(
              _t('Gallery', 'گیلری', 'Gallery'),
              style: const TextStyle(fontSize: 16),
            ),
          ),
          TextButton.icon(
            onPressed: () => Navigator.pop(context, ImageSource.camera),
            icon: const Icon(Icons.camera_alt, size: 22),
            label: Text(
              _t('Camera', 'کیمرہ', 'Camera'),
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
    if (source != null) {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 70,
      );
      if (picked != null) {
        await ProfilePicManager.saveProfilePic(widget.farmerPhone, picked.path);
        if (mounted) {
          setState(() => _profilePic = File(picked.path));
          dataSyncNotifier.notifyDataChanged(screenName: 'FasalStatusScreen');
        }
        _showSnackBar(
          _t('Profile updated!', 'تصویر اپ ڈیٹ!', 'Photo updated!'),
          const Color(0xFF2D7A45),
        );
      }
    }
  }

  Future<void> _deleteProfilePic() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          _t('Remove Photo', 'تصویر ہٹائیں', 'Photo Hataein'),
          style: TextStyle(
            fontSize: 18,
            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
          ),
        ),
        content: Text(
          _t(
            'Remove profile picture?',
            'پروفائل تصویر ہٹائیں؟',
            'Profile photo hataein?',
          ),
          style: TextStyle(
            fontSize: 16,
            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              _t('No', 'نہیں', 'No'),
              style: const TextStyle(fontSize: 15),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              _t('Yes', 'ہاں', 'Yes'),
              style: const TextStyle(color: Color(0xFFCB3333), fontSize: 15),
            ),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ProfilePicManager.deleteProfilePic(widget.farmerPhone);
      if (mounted) {
        setState(() => _profilePic = null);
        dataSyncNotifier.notifyDataChanged(screenName: 'FasalStatusScreen');
      }
      _showSnackBar(
        _t('Photo removed', 'تصویر ہٹا دی', 'Photo hata di'),
        Colors.orange,
      );
    }
  }

  Future<void> _loadFasals() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final data = await database.getFasalInfoByFarmer(widget.farmerPhone);
      if (mounted) {
        setState(() => _myFasals = data);
        await _loadFarmerProfilePicsForCrops();
      }
    } catch (e) {
      if (mounted) _showSnackBar('Error: $e', const Color(0xFFCB3333));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _onRefresh() async {
    await _loadFasals();
    await _loadProfilePic();
  }

  void _startEdit(FasalInfoData fasal) {
    final displayCrop = _getDisplayCrop(fasal.cropType);
    final cropsList = _getCropsList();

    setState(() {
      _editingFasal = fasal;
      _acresCtrl.text = fasal.acres.toStringAsFixed(1);
      _locationCtrl.text = fasal.location;
      _notesCtrl.text = fasal.notes;
      _readyPercent = fasal.readyPercent.clamp(0.0, 100.0);

      if (fasal.photoPath != null && fasal.photoPath!.isNotEmpty) {
        try {
          final List<dynamic> paths = jsonDecode(fasal.photoPath!);
          _cropImages = paths
              .map((p) => File(p.toString()))
              .where((f) => f.existsSync())
              .toList();
        } catch (e) {
          if (File(fasal.photoPath!).existsSync()) {
            _cropImages = [File(fasal.photoPath!)];
          }
        }
      } else {
        _cropImages = [];
      }

      if (cropsList.contains(displayCrop)) {
        _cropType = displayCrop;
        _isCustom = false;
      } else {
        _isCustom = true;
        _customCtrl.text = displayCrop;
        _cropType = cropsList[0];
      }
    });

    _tabController.animateTo(0);
  }

  void _cancelEdit() {
    setState(() {
      _editingFasal = null;
      _acresCtrl.clear();
      _locationCtrl.clear();
      _notesCtrl.clear();
      _cropImages.clear();
      _readyPercent = 50;
      _cropType = _getCropsList()[0];
      _isCustom = false;
      _customCtrl.clear();
    });
  }

  Future<void> _pickMultipleImages() async {
    final List<XFile>? pickedImages = await ImagePicker().pickMultiImage(
      imageQuality: 70,
      limit: 5 - _cropImages.length,
    );
    if (pickedImages != null && pickedImages.isNotEmpty) {
      setState(
        () => _cropImages.addAll(pickedImages.map((img) => File(img.path))),
      );
      _showSnackBar(
        '${_cropImages.length}/5 ${_t('photos selected', 'تصاویر منتخب', 'photos selected')}',
        const Color(0xFF2D7A45),
        duration: 1,
      );
    }
  }

  Future<void> _deleteFasalWithUndo(FasalInfoData fasal) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          _t('Delete Crop', 'فصل حذف کریں', 'Fasal Hatao'),
          style: TextStyle(
            fontSize: 18,
            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
          ),
        ),
        content: Text(
          _t('Are you sure?', 'کیا آپ یقین رکھتے ہیں؟', 'Kya aap sure hain?'),
          style: TextStyle(
            fontSize: 16,
            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              _t('Cancel', 'منسوخ', 'Cancel'),
              style: const TextStyle(fontSize: 15),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFCB3333),
              foregroundColor: Colors.white,
            ),
            child: Text(
              _t('Delete', 'حذف', 'Delete'),
              style: const TextStyle(fontSize: 15),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        _lastDeletedCrop = fasal;
        await database.deleteFasalInfo(fasal.id);
        await _loadFasals();
        dataSyncNotifier.notifyDataChanged(screenName: 'FasalStatusScreen');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                _t('Crop deleted', 'فصل حذف ہو گئی', 'Fasal delete ho gayi'),
                style: TextStyle(
                  fontSize: 14,
                  fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                ),
              ),
              action: SnackBarAction(
                label: _t('UNDO', 'واپس', 'UNDO'),
                onPressed: () => _undoDeleteCrop(),
                textColor: Colors.orange,
              ),
              duration: const Duration(seconds: 5),
              behavior: SnackBarBehavior.floating,
            ),
          );
          _undoTimer?.cancel();
          _undoTimer = Timer(const Duration(seconds: 5), () {
            if (mounted) _lastDeletedCrop = null;
          });
        }
      } catch (e) {
        if (mounted)
          _showSnackBar(_t('Error', 'خرابی', 'Error'), const Color(0xFFCB3333));
      }
    }
  }

  Future<void> _undoDeleteCrop() async {
    if (_lastDeletedCrop == null) return;
    try {
      await database.insertFasalInfo(
        FasalInfoCompanion(
          farmerPhone: Value(_lastDeletedCrop!.farmerPhone),
          farmerName: Value(_lastDeletedCrop!.farmerName),
          cropType: Value(_lastDeletedCrop!.cropType),
          acres: Value(_lastDeletedCrop!.acres),
          readyPercent: Value(_lastDeletedCrop!.readyPercent),
          location: Value(_lastDeletedCrop!.location),
          photoPath: Value(_lastDeletedCrop!.photoPath),
          notes: Value(_lastDeletedCrop!.notes),
          isAvailable: const Value(true),
        ),
      );
      await _loadFasals();
      dataSyncNotifier.notifyDataChanged(screenName: 'FasalStatusScreen');
      if (mounted)
        _showSnackBar(
          _t('Crop restored!', 'فصل واپس آ گئی!', 'Fasal wapas aa gayi!'),
          const Color(0xFF2D7A45),
        );
    } catch (e) {
      if (mounted)
        _showSnackBar(_t('Error', 'خرابی', 'Error'), const Color(0xFFCB3333));
    } finally {
      _lastDeletedCrop = null;
      _undoTimer?.cancel();
    }
  }

  void _showCropDetails(FasalInfoData fasal) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final displayCrop = _getDisplayCrop(fasal.cropType);
    final readyColor = _getReadyColor(fasal.readyPercent);
    final farmerProfilePic = _cropFarmerProfilePics[fasal.id];

    List<String> photoPaths = [];
    if (fasal.photoPath != null && fasal.photoPath!.isNotEmpty) {
      try {
        photoPaths = List<String>.from(jsonDecode(fasal.photoPath!));
      } catch (e) {
        photoPaths = [fasal.photoPath!];
      }
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => Directionality(
        textDirection: widget.isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: DraggableScrollableSheet(
          initialChildSize: 0.9,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) => Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                // Drag Indicator
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Container(
                    width: 50,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: scrollController,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Crop Name with Icon
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                const Color(0xFFE87722).withOpacity(0.15),
                                const Color(0xFFE87722).withOpacity(0.05),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFE87722).withOpacity(0.3)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.grass_rounded, color: const Color(0xFFE87722), size: 28),
                              const SizedBox(width: 12),
                              Text(
                                displayCrop,
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFFE87722),
                                  fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Farmer Information Card
                        Container(
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF8F9FA),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Header
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE87722).withOpacity(0.1),
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(20),
                                    topRight: Radius.circular(20),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.person_rounded, color: const Color(0xFFE87722), size: 22),
                                    const SizedBox(width: 10),
                                    Text(
                                      _t('Farmer Information', 'کسان کی معلومات', 'Kisan Ki Maloomat'),
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFFE87722),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Farmer Details
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  children: [
                                    // Profile Row
                                    Row(
                                      children: [
                                        Container(
                                          width: 65,
                                          height: 65,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE87722).withOpacity(0.1),
                                            shape: BoxShape.circle,
                                            border: Border.all(color: const Color(0xFFE87722), width: 2),
                                          ),
                                          child: ClipOval(
                                            child: farmerProfilePic != null
                                                ? Image.file(
                                              farmerProfilePic,
                                              fit: BoxFit.cover,
                                              width: 65,
                                              height: 65,
                                            )
                                                : Icon(
                                              Icons.person_rounded,
                                              size: 38,
                                              color: const Color(0xFFE87722),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 18),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                _t('Name', 'نام', 'Naam'),
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  color: Colors.grey[500],
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                              const SizedBox(height: 5),
                                              Text(
                                                fasal.farmerName,
                                                style: TextStyle(
                                                  fontSize: 17,
                                                  fontWeight: FontWeight.bold,
                                                  color: isDark ? Colors.white : Colors.black,
                                                  fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 18),
                                    Divider(color: Colors.grey.withOpacity(0.2)),
                                    const SizedBox(height: 14),

                                    // Phone Number
                                    Container(
                                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                                      decoration: BoxDecoration(
                                        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(color: Colors.grey.withOpacity(0.2)),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFE87722).withOpacity(0.1),
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Icon(Icons.phone_rounded, size: 20, color: const Color(0xFFE87722)),
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  _t('Phone Number', 'فون نمبر', 'Phone Number'),
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    color: Colors.grey[500],
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                                const SizedBox(height: 3),
                                                Directionality(
                                                  textDirection: TextDirection.ltr,
                                                  child: Text(
                                                    fasal.farmerPhone.getDisplayPhone(),
                                                    style: TextStyle(
                                                      fontSize: 15,
                                                      fontWeight: FontWeight.w600,
                                                      color: isDark ? Colors.white : Colors.black,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    if (_addressCtrl.text.isNotEmpty) ...[
                                      const SizedBox(height: 14),
                                      // Address
                                      Container(
                                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                                        decoration: BoxDecoration(
                                          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(color: Colors.grey.withOpacity(0.2)),
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(10),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFE87722).withOpacity(0.1),
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: Icon(Icons.location_on_rounded, size: 20, color: const Color(0xFFE87722)),
                                            ),
                                            const SizedBox(width: 14),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    _t('Address', 'پتہ', 'Pata'),
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      color: Colors.grey[500],
                                                      fontWeight: FontWeight.w500,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 3),
                                                  Text(
                                                    _addressCtrl.text,
                                                    style: TextStyle(
                                                      fontSize: 15,
                                                      fontWeight: FontWeight.w500,
                                                      color: isDark ? Colors.white : Colors.black,
                                                      fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Crop Photos Section
                        if (photoPaths.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF8F9FA),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.photo_library_rounded, color: const Color(0xFFE87722), size: 20),
                                    const SizedBox(width: 10),
                                    Text(
                                      _t('Crop Photos', 'فصل کی تصاویر', 'Fasal Ki Tasaveer'),
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: isDark ? Colors.white : Colors.black,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                SizedBox(
                                  height: 130,
                                  child: ListView.builder(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: photoPaths.length,
                                    itemBuilder: (context, index) => Container(
                                      margin: const EdgeInsets.only(right: 12),
                                      width: 130,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(0.1),
                                            blurRadius: 8,
                                          ),
                                        ],
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(14),
                                        child: Image.file(
                                          File(photoPaths[index]),
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                        ],

                        // Crop Details Card
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF8F9FA),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.agriculture_rounded, color: const Color(0xFFE87722), size: 22),
                                  const SizedBox(width: 10),
                                  Text(
                                    _t('Crop Details', 'فصل کی تفصیلات', 'Fasal Ki Tafseelat'),
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? Colors.white : Colors.black,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),

                              // Crop Info
                              _buildDetailCardImproved(
                                icon: Icons.crop_square_rounded,
                                label: _t('Total Area', 'کل رقبہ', 'Total Raqba'),
                                value: '${fasal.acres.toStringAsFixed(1)} ${_t('Acres', 'ایکڑ', 'Acres')}',
                                isDark: isDark,
                              ),
                              _buildDetailCardImproved(
                                icon: Icons.location_on_rounded,
                                label: _t('Crop Location', 'فصل کا مقام', 'Fasal Ka Muqam'),
                                value: fasal.location,
                                isDark: isDark,
                              ),
                              _buildDetailCardImproved(
                                icon: Icons.percent_rounded,
                                label: _t('Ready Percentage', 'تیاری کا تناسب', 'Tayari Ka Tanasub'),
                                value: '${fasal.readyPercent.toInt()}%',
                                isDark: isDark,
                                valueColor: readyColor,
                              ),
                              _buildDetailCardImproved(
                                icon: Icons.calendar_today_rounded,
                                label: _t('Last Updated', 'آخری اپ ڈیٹ', 'Aakhri Update'),
                                value: _formatDateTime(fasal.updatedAt),
                                isDark: isDark,
                              ),
                              if (fasal.notes.isNotEmpty)
                                _buildDetailCardImproved(
                                  icon: Icons.note_rounded,
                                  label: _t('Additional Notes', 'اضافی نوٹس', 'Izafi Notes'),
                                  value: fasal.notes,
                                  isDark: isDark,
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),

                        // Progress Bar
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: readyColor.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: readyColor.withOpacity(0.25)),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    _t('Harvest Readiness', 'کٹائی کی تیاری', 'Katai Ki Tayari'),
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: isDark ? Colors.white : Colors.black,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: readyColor.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(25),
                                    ),
                                    child: Text(
                                      '${fasal.readyPercent.toInt()}%',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: readyColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: LinearProgressIndicator(
                                  value: fasal.readyPercent / 100,
                                  backgroundColor: Colors.grey.withOpacity(0.2),
                                  valueColor: AlwaysStoppedAnimation<Color>(readyColor),
                                  minHeight: 10,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    _t('Just Planted', 'ابھی لگائی', 'Abhi Lagai'),
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey[500],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  Text(
                                    _t('Ready to Harvest', 'کٹائی کے لیے تیار', 'Katai Kay Liye Tayar'),
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey[500],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Action Buttons
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => Navigator.pop(context),
                                style: OutlinedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  side: BorderSide(color: Colors.grey.withOpacity(0.5)),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.close_rounded, size: 20, color: Colors.grey[600]),
                                    const SizedBox(width: 10),
                                    Text(
                                      _t('Close', 'بند کریں', 'Band Karein'),
                                      style: TextStyle(fontSize: 16, color: Colors.grey[600], fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  Navigator.pop(context);
                                  _startEdit(fasal);
                                },
                                icon: const Icon(Icons.edit_rounded, size: 20),
                                label: Text(
                                  _t('Edit Crop', 'فصل ترمیم کریں', 'Fasal Tarmeem Karein'),
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF1976D2),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailCardImproved({
    required IconData icon,
    required String label,
    required String value,
    required bool isDark,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFE87722).withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 22, color: const Color(0xFFE87722)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[500],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: valueColor ?? (isDark ? Colors.white : Colors.black),
                    fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      _showSnackBar(
        _t(
          'Save your name first',
          'پہلے نام محفوظ کریں',
          'Pehle naam save karein',
        ),
        const Color(0xFFCB3333),
      );
      return;
    }
    if (_acresCtrl.text.trim().isEmpty) {
      _showSnackBar(
        _t('Acres required', 'ایکڑ ضروری ہے', 'Acre zaroori hai'),
        const Color(0xFFCB3333),
      );
      return;
    }
    if (_locationCtrl.text.trim().isEmpty) {
      _showSnackBar(
        _t('Location required', 'مقام ضروری ہے', 'Muqam zaroori hai'),
        const Color(0xFFCB3333),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      String cropVal = _isCustom
          ? _customCtrl.text.trim()
          : _getEnglishCrop(_cropType);
      String? photoPathsJson = _cropImages.isNotEmpty
          ? jsonEncode(_cropImages.map((f) => f.path).toList())
          : (_editingFasal?.photoPath ?? null);
      final now = DateTime.now();

      if (_editingFasal != null) {
        await database.updateFasalInfo(
          FasalInfoCompanion(
            id: Value(_editingFasal!.id),
            farmerPhone: Value(widget.farmerPhone),
            farmerName: Value(_nameCtrl.text.trim()),
            cropType: Value(cropVal),
            acres: Value(double.tryParse(_acresCtrl.text.trim()) ?? 0),
            readyPercent: Value(_readyPercent.clamp(0.0, 100.0)),
            location: Value(_locationCtrl.text.trim()),
            photoPath: Value(photoPathsJson),
            notes: Value(_notesCtrl.text.trim()),
            isAvailable: const Value(true),
            updatedAt: Value(now),
          ),
        );
        setState(() => _editingFasal = null);
        _showSnackBar(
          _t('Crop updated!', 'فصل اپ ڈیٹ!', 'Fasal update!'),
          const Color(0xFF2D7A45),
        );
      } else {
        await database.insertFasalInfo(
          FasalInfoCompanion(
            farmerPhone: Value(widget.farmerPhone),
            farmerName: Value(_nameCtrl.text.trim()),
            cropType: Value(cropVal),
            acres: Value(double.tryParse(_acresCtrl.text.trim()) ?? 0),
            readyPercent: Value(_readyPercent.clamp(0.0, 100.0)),
            location: Value(_locationCtrl.text.trim()),
            photoPath: Value(photoPathsJson),
            notes: Value(_notesCtrl.text.trim()),
            isAvailable: const Value(true),
            updatedAt: Value(now),
          ),
        );
        _showSnackBar(
          _t('Crop saved!', 'فصل محفوظ!', 'Fasal save!'),
          const Color(0xFF2D7A45),
        );
      }
      await _loadFasals();
      _cancelEdit();
      _tabController.animateTo(1);
      dataSyncNotifier.notifyDataChanged(screenName: 'FasalStatusScreen');
    } catch (e) {
      _showSnackBar('Error: $e', const Color(0xFFCB3333));
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Widget _getCropThumbnail(FasalInfoData fasal) {
    if (fasal.photoPath != null && fasal.photoPath!.isNotEmpty) {
      try {
        final List<String> paths = List<String>.from(
          jsonDecode(fasal.photoPath!),
        );
        if (paths.isNotEmpty && File(paths.first).existsSync()) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              File(paths.first),
              fit: BoxFit.cover,
              width: 55,
              height: 55,
            ),
          );
        }
      } catch (e) {
        if (File(fasal.photoPath!).existsSync()) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              File(fasal.photoPath!),
              fit: BoxFit.cover,
              width: 55,
              height: 55,
            ),
          );
        }
      }
    }
    return Icon(Icons.grass_rounded, color: const Color(0xFFE87722), size: 32);
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required bool isDark,
    bool isRequired = false,
    TextInputType keyboardType = TextInputType.text,
    TextInputAction textInputAction = TextInputAction.next,
    FocusNode? focusNode,
    VoidCallback? onSubmitted,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : Colors.grey[700],
                fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
              ),
            ),
            if (isRequired)
              const Text(
                ' *',
                style: TextStyle(color: Color(0xFFCB3333), fontSize: 16),
              ),
          ],
        ),
        const SizedBox(height: 10),
        TextField(
          controller: controller,
          focusNode: focusNode,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          onEditingComplete: onSubmitted,
          maxLines: maxLines,
          style: TextStyle(
            fontSize: 16,
            color: isDark ? Colors.white : Colors.black,
          ),
          textAlign: widget.isUrdu ? TextAlign.right : TextAlign.left,
          decoration: InputDecoration(
            hintText: label,
            hintStyle: TextStyle(fontSize: 14, color: Colors.grey[500]),
            prefixIcon: widget.isUrdu
                ? null
                : Icon(icon, size: 22, color: const Color(0xFFE87722)),
            suffixIcon: widget.isUrdu
                ? Icon(icon, size: 22, color: const Color(0xFFE87722))
                : null,
            filled: true,
            fillColor: isDark
                ? const Color(0xFF2A2A2A)
                : const Color(0xFFF5F5F5),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
        ),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    _cropType = _getCropsList()[0];
    _tabController = TabController(length: 2, vsync: this);
    _loadFasals();
    _loadPersonalInfo();
    _loadProfilePic();
  }

  @override
  void didUpdateWidget(covariant FasalStatusScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedLang != widget.selectedLang) {
      _updateCropTypeForLanguage();
      _loadFasals();
    }
    if (oldWidget.profilePic != widget.profilePic) {
      setState(() => _profilePic = widget.profilePic);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _customCtrl.dispose();
    _acresCtrl.dispose();
    _locationCtrl.dispose();
    _notesCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _nameFocus.dispose();
    _acresFocus.dispose();
    _locationFocus.dispose();
    _notesFocus.dispose();
    _undoTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cropsList = _getCropsList();
    final validCropType = _getValidCropType();

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          title: null,
          centerTitle: true,
          elevation: 0,
          backgroundColor: Colors.transparent,
          foregroundColor: const Color(0xFFE87722),
          toolbarHeight: 35,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(45),
            child: TabBar(
              controller: _tabController,
              indicatorColor: const Color(0xFFE87722),
              labelColor: const Color(0xFFE87722),
              unselectedLabelColor: Colors.grey,

              // Selected Tab ka Style (No zoom effect, size is fixed)
              labelStyle: TextStyle(
                fontSize: widget.isUrdu ? 14 : 16, // isUrdu ko widget.isUrdu se replace kiya
                fontWeight: FontWeight.bold,
                fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
              ),

              // Unselected Tab ka Style (Same size as selected)
              unselectedLabelStyle: TextStyle(
                fontSize: widget.isUrdu ? 14 : 16,
                fontWeight: FontWeight.bold,
                fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
              ),

              isScrollable: false, // Tabs ko center mein lane ke liye
              indicatorWeight: 3,
              indicatorPadding: EdgeInsets.zero,
              padding: EdgeInsets.zero,
              labelPadding: const EdgeInsets.symmetric(
                vertical: 8,
              ),
              tabs: [
                Tab(
                  text: _t('Add Crop', 'فصل شامل کریں', 'Fasal Shamil Karein'),
                ),
                Tab(
                  text: _t('My Crops', 'میری فصلیں', 'Meri Fasalein'),
                ),
              ],
            ),
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            // Tab 1: Add Crop
            RefreshIndicator(
              onRefresh: _onRefresh,
              color: const Color(0xFFE87722),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_editingFasal != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1976D2).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFF1976D2).withOpacity(0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.edit_rounded,
                              color: Color(0xFF1976D2),
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _t(
                                  'Editing mode - Save to update',
                                  'ترمیم موڈ - محفوظ کریں',
                                  'Edit mode - Save karein',
                                ),
                                style: const TextStyle(
                                  color: Color(0xFF1976D2),
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _cancelEdit,
                              child: Text(
                                _t('Cancel', 'منسوخ', 'Cancel'),
                                style: const TextStyle(
                                  color: Color(0xFFCB3333),
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Profile Card
                    Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.06),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          const SizedBox(height: 20),
                          Center(
                            child: Stack(
                              children: [
                                GestureDetector(
                                  onTap: _pickProfilePic,
                                  onLongPress: _profilePic != null
                                      ? _deleteProfilePic
                                      : null,
                                  child: Container(
                                    width: 90,
                                    height: 90,
                                    decoration: BoxDecoration(
                                      color: const Color(
                                        0xFFE87722,
                                      ).withOpacity(0.1),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: const Color(0xFFE87722),
                                        width: 2.5,
                                      ),
                                    ),
                                    child: ClipOval(
                                      child: _profilePic != null
                                          ? Image.file(
                                              _profilePic!,
                                              fit: BoxFit.cover,
                                            )
                                          : Icon(
                                              Icons.person_rounded,
                                              size: 50,
                                              color: const Color(0xFFE87722),
                                            ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 0,
                                  right: 5,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE87722),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt_rounded,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                if (_profilePic != null)
                                  Positioned(
                                    top: 0,
                                    right: 5,
                                    child: GestureDetector(
                                      onTap: _deleteProfilePic,
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFCB3333),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.close_rounded,
                                          size: 12,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              children: [
                                _buildTextField(
                                  controller: _nameCtrl,
                                  label: _t(
                                    'Full Name',
                                    'پورا نام',
                                    'Pura Naam',
                                  ),
                                  icon: Icons.person_rounded,
                                  isDark: isDark,
                                  isRequired: true,
                                  textInputAction: TextInputAction.next,
                                  focusNode: _nameFocus,
                                  onSubmitted: () => FocusScope.of(
                                    context,
                                  ).requestFocus(_acresFocus),
                                ),
                                const SizedBox(height: 14),
                                // Ye code Profile Card ke andar phone number display karne wali jagah pe lagayein
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.phone_rounded,
                                        size: 18,
                                        color: Colors.grey[500],
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        widget.farmerPhone.getDisplayPhone(),
                                        // Chahe Urdu ho ya Roman, number hamesha Left-to-Right (+92 333...) hi show hoga
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: Colors.grey[600],
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                _buildTextField(
                                  controller: _addressCtrl,
                                  label: _t('Address', 'پتہ', 'Pata'),
                                  icon: Icons.location_on_rounded,
                                  isDark: isDark,
                                  textInputAction: TextInputAction.done,
                                  onSubmitted: () =>
                                      FocusScope.of(context).unfocus(),
                                ),
                                const SizedBox(height: 18),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: _savePersonalInfo,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFFE87722),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: _isSaving
                                        ? const SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : Text(
                                            _t(
                                              'Save Information',
                                              'معلومات محفوظ کریں',
                                              'Info Save',
                                            ),
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Crop Details Header
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE87722).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.grass_rounded,
                            color: const Color(0xFFE87722),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          _t(
                            'Crop Details',
                            'فصل کی تفصیلات',
                            'Fasal Ki Tafseelat',
                          ),
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Crop Photos
                    Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _t(
                              'Crop Photos',
                              'فصل کی تصاویر',
                              'Fasal Ki Tasaveer',
                            ),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white70 : Colors.grey[700],
                            ),
                          ),
                          const SizedBox(height: 10),
                          GestureDetector(
                            onTap: _pickMultipleImages,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 20),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF2A2A2A)
                                    : const Color(0xFFF5F5F5),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(
                                    0xFFE87722,
                                  ).withOpacity(0.3),
                                  width: 1.5,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.add_photo_alternate_rounded,
                                    size: 42,
                                    color: const Color(
                                      0xFFE87722,
                                    ).withOpacity(0.6),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _t(
                                      'Tap to add photos (Max 5)',
                                      'تصاویر شامل کریں (زیادہ سے زیادہ 5)',
                                      'Tasaveer shamil karein (Max 5)',
                                    ),
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey[500],
                                    ),
                                  ),
                                  if (_cropImages.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Text(
                                        '${_cropImages.length}/5 ${_t('selected', 'منتخب', 'selected')}',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: const Color(0xFFE87722),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          if (_cropImages.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 80,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: _cropImages.length,
                                itemBuilder: (context, index) => Stack(
                                  children: [
                                    Container(
                                      margin: const EdgeInsets.only(right: 10),
                                      width: 80,
                                      height: 80,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(10),
                                        image: DecorationImage(
                                          image: FileImage(_cropImages[index]),
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: 2,
                                      right: 2,
                                      child: GestureDetector(
                                        onTap: () => setState(
                                          () => _cropImages.removeAt(index),
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.all(2),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withOpacity(
                                              0.6,
                                            ),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.close_rounded,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Crop Type Dropdown
                    // Crop Type Dropdown
                    Container(
                      margin: const EdgeInsets.only(bottom: 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                _t('Crop Type', 'فصل کی قسم', 'Fasal Ki Qisam'),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? Colors.white70
                                      : Colors.grey[700],
                                ),
                              ),
                              const Text(
                                ' *',
                                style: TextStyle(
                                  color: Color(0xFFCB3333),
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Container(
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF2A2A2A)
                                  : const Color(0xFFF5F5F5),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: !_isCustom
                                ? DropdownButtonFormField<String>(
                                    value: validCropType,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      border: InputBorder.none,
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 12,
                                      ),
                                    ),
                                    dropdownColor: isDark
                                        ? const Color(0xFF2A2A2A)
                                        : Colors.white,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      color: Colors.black,
                                    ),
                                    // <-- YAHAN CHANGE (color: Colors.black fixed)
                                    iconEnabledColor: const Color(0xFFE87722),
                                    // <-- Dropdown icon color orange
                                    items: cropsList
                                        .map(
                                          (c) => DropdownMenuItem(
                                            value: c,
                                            child: Text(c),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (v) => setState(() {
                                      _cropType = v!;
                                      if (v == cropsList.last) _isCustom = true;
                                    }),
                                  )
                                : TextField(
                                    controller: _customCtrl,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      color: Colors.black,
                                    ),
                                    // <-- YAHAN CHANGE (color: Colors.black fixed)
                                    textAlign: widget.isUrdu
                                        ? TextAlign.right
                                        : TextAlign.left,
                                    decoration: InputDecoration(
                                      hintText: _t(
                                        'Enter crop name',
                                        'فصل کا نام',
                                        'Fasal ka naam',
                                      ),
                                      hintStyle: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 12,
                                          ),
                                    ),
                                  ),
                          ),
                          if (_isCustom)
                            TextButton(
                              onPressed: () => setState(() {
                                _isCustom = false;
                                _cropType = cropsList[0];
                                _customCtrl.clear();
                              }),
                              child: Text(
                                _t(
                                  'Select from list',
                                  'فہرست سے انتخاب کریں',
                                  'List se intekhab karein',
                                ),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: const Color(0xFFE87722),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    _buildTextField(
                      controller: _acresCtrl,
                      label: _t('Acres', 'ایکڑ', 'Acre'),
                      icon: Icons.crop_square_rounded,
                      isDark: isDark,
                      isRequired: true,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      focusNode: _acresFocus,
                      onSubmitted: () =>
                          FocusScope.of(context).requestFocus(_locationFocus),
                    ),
                    const SizedBox(height: 16),

                    _buildTextField(
                      controller: _locationCtrl,
                      label: _t('Location', 'مقام', 'Muqam'),
                      icon: Icons.location_on_rounded,
                      isDark: isDark,
                      isRequired: true,
                      textInputAction: TextInputAction.next,
                      focusNode: _locationFocus,
                      onSubmitted: () =>
                          FocusScope.of(context).requestFocus(_notesFocus),
                    ),
                    const SizedBox(height: 16),

                    // Notes field
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _t(
                            'Notes (Optional)',
                            'نوٹس (اختیاری)',
                            'Notes (Optional)',
                          ),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white70 : Colors.grey[700],
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _notesCtrl,
                          focusNode: _notesFocus,
                          maxLines: 2,
                          style: TextStyle(
                            fontSize: 15,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                          textAlign: widget.isUrdu
                              ? TextAlign.right
                              : TextAlign.left,
                          decoration: InputDecoration(
                            hintText: _t(
                              'Add notes about your crop...',
                              'اپنی فصل کے بارے میں نوٹس شامل کریں...',
                              'Apni fasal ke bare mein notes shamil karein...',
                            ),
                            hintStyle: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[500],
                            ),
                            filled: true,
                            fillColor: isDark
                                ? const Color(0xFF2A2A2A)
                                : const Color(0xFFF5F5F5),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFE87722).withOpacity(0.2),
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _t(
                                  'Crop Ready %',
                                  'فصل تیاری %',
                                  'Fasal Tayyari %',
                                ),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _getReadyColor(
                                    _readyPercent,
                                  ).withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${_readyPercent.toInt()}%',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: _getReadyColor(_readyPercent),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Slider(
                            value: _readyPercent,
                            min: 0,
                            max: 100,
                            divisions: 10,
                            activeColor: _getReadyColor(_readyPercent),
                            inactiveColor: _getReadyColor(
                              _readyPercent,
                            ).withOpacity(0.2),
                            onChanged: (v) => setState(() => _readyPercent = v),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _t('Just Planted', 'ابھی لگائی', 'Abhi Lagai'),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[500],
                                ),
                              ),
                              Text(
                                _t(
                                  'Ready to Harvest',
                                  'کٹائی کے لیے تیار',
                                  'Katai Kay Liye Tayar',
                                ),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _save,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                _editingFasal != null
                                    ? Icons.update_rounded
                                    : Icons.save_rounded,
                                size: 20,
                              ),
                        label: Text(
                          _editingFasal != null
                              ? _t(
                                  'Update Crop',
                                  'فصل اپ ڈیٹ کریں',
                                  'Fasal Update Karein',
                                )
                              : _t(
                                  'Save Crop',
                                  'فصل محفوظ کریں',
                                  'Fasal Save Karein',
                                ),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _editingFasal != null
                              ? const Color(0xFF1976D2)
                              : const Color(0xFFE87722),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),

            // Tab 2: My Crops List
            RefreshIndicator(
              onRefresh: _onRefresh,
              color: const Color(0xFFE87722),
              child: _isLoading && _myFasals.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : _myFasals.isEmpty
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE87722).withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.grass_rounded,
                        size: 60,
                        color: const Color(0xFFE87722).withOpacity(0.6),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _t(
                        'No crops yet',
                        'ابھی کوئی فصل نہیں',
                        'Abhi koi fasal nahi',
                      ),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[600],
                        fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _t(
                        'Tap + to add your first crop',
                        '+ پر ٹیپ کریں اپنی پہلی فصل شامل کرنے کے لیے',
                        '+ par tap karein apni pehli fasal shamil karne ke liye',
                      ),
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[500],
                        fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                      ),
                    ),
                    const SizedBox(height: 25),
                    ElevatedButton.icon(
                      onPressed: () => _tabController.animateTo(0),
                      icon: const Icon(Icons.add_rounded, size: 22),
                      label: Text(
                        _t(
                          'Add Crop',
                          'فصل شامل کریں',
                          'Fasal Shamil Karein',
                        ),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      iconAlignment: widget.isUrdu ? IconAlignment.end : IconAlignment.start,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE87722),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 14,
                        ),
                        elevation: 2,
                      ),
                    ),
                  ],
                ),
              )
                  : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _myFasals.length,
                itemBuilder: (context, index) {
                  final crop = _myFasals[index];
                  final displayCrop = _getDisplayCrop(crop.cropType);
                  final readyColor = _getReadyColor(crop.readyPercent);
                  final farmerProfilePic = _cropFarmerProfilePics[crop.id];

                  return Dismissible(
                    key: Key(crop.id.toString()),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFCB3333),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.delete_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _t('Delete', 'حذف', 'Delete'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    confirmDismiss: (_) async {
                      _deleteFasalWithUndo(crop);
                      return false;
                    },
                    child: GestureDetector(
                      onTap: () => _showCropDetails(crop),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 6,
                            ),
                          ],
                          border: Border.all(
                            color: readyColor.withOpacity(0.2),
                            width: 1,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              // Crop Image / Thumbnail
                              Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE87722).withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: farmerProfilePic != null
                                      ? Image.file(
                                    farmerProfilePic,
                                    fit: BoxFit.cover,
                                    width: 60,
                                    height: 60,
                                  )
                                      : _getCropThumbnail(crop),
                                ),
                              ),
                              const SizedBox(width: 14),

                              // Crop Details
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      displayCrop,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: isDark ? Colors.white : Colors.black,
                                        fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    // Acres
                                    Text(
                                      '${crop.acres.toStringAsFixed(1)} ${_t('Acres', 'ایکڑ', 'Acres')}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: const Color(0xFFE87722),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    // Location
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.location_on_rounded,
                                          size: 12,
                                          color: Colors.grey[500],
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            crop.location,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey[500],
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                    // Time
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.access_time_rounded,
                                          size: 10,
                                          color: Colors.grey[500],
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          _formatDateTime(crop.updatedAt),
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: Colors.grey[500],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),

                              // Ready Percentage (percentage percentage upar se hata diya, sirf percentage number)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: readyColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${crop.readyPercent.toInt()}%',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: readyColor,
                                  ),
                                ),
                              ),

                              const SizedBox(width: 8),

                              // Edit Button
                              Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1976D2).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.edit_rounded,
                                    color: Color(0xFF1976D2),
                                    size: 20,
                                  ),
                                  onPressed: () => _startEdit(crop),
                                  padding: const EdgeInsets.all(8),
                                  constraints: const BoxConstraints(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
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

class OperatorsScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final bool isRoman;
  final String farmerPhone;
  final File? profilePic;

  const OperatorsScreen({
    super.key,
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.isRoman,
    required this.farmerPhone,
    this.profilePic,
  });

  @override
  State<OperatorsScreen> createState() => _OperatorsScreenState();
}

class _OperatorsScreenState extends State<OperatorsScreen> {
  List<Map<String, dynamic>> _operators        = [];
  List<Map<String, dynamic>> _filteredOperators = [];
  List<FasalInfoData> _allFasals               = [];
  List<Deal> _allDeals                         = [];
  List<Review> _allReviews                     = [];
  bool _isLoading                              = true;
  Map<String, String>      _farmerNames        = {};
  Map<String, FasalInfoData> _farmerCrops      = {};
  Map<String, File?> _farmerProfilePics        = {};
  Map<String, File?> _operatorProfilePics      = {};
  Map<String, String> _operatorNames           = {};

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // ── Colour palette (matches previous screens) ─────────────
  static const Color _orange = Color(0xFFE87722);
  static const Color _green  = Color(0xFF2D7A45);
  static const Color _red    = Color(0xFFCB3333);
  static const Color _amber  = Color(0xFFD4870F);
  static const Color _blue   = Color(0xFF1976D2);

  // ── Language helpers ───────────────────────────────────────
  bool get _isUrdu  => widget.isUrdu;
  bool get _isRoman => widget.isRoman;

  String _t(String en, String ur, String roman) {
    if (_isUrdu) return ur;
    if (_isRoman) return roman;
    return en;
  }

  String? get _ff   => _isUrdu ? 'NotoNastaliqUrdu' : null;
  TextAlign get _ta => _isUrdu ? TextAlign.right : TextAlign.left;
  CrossAxisAlignment get _ca =>
      _isUrdu ? CrossAxisAlignment.end : CrossAxisAlignment.start;
  MainAxisAlignment get _ma =>
      _isUrdu ? MainAxisAlignment.end : MainAxisAlignment.start;
  WrapAlignment get _wa =>
      _isUrdu ? WrapAlignment.end : WrapAlignment.start;
  TextDirection get _dir =>
      _isUrdu ? TextDirection.rtl : TextDirection.ltr;

  @override
  void initState() {
    super.initState();
    _load();
    dataSyncNotifier.addListener(_onDataSync);
  }

  void _onDataSync() { if (mounted) _load(); }

  @override
  void dispose() {
    dataSyncNotifier.removeListener(_onDataSync);
    _searchController.dispose();
    super.dispose();
  }

  void _filterOperators() {
    if (_searchQuery.isEmpty) {
      setState(() => _filteredOperators = List.from(_operators));
    } else {
      setState(() {
        _filteredOperators = _operators.where((op) {
          final name  = (op['name'] as String).toLowerCase();
          final phone = (op['phone'] as String).toLowerCase();
          final q     = _searchQuery.toLowerCase();
          return name.contains(q) || phone.contains(q);
        }).toList();
      });
    }
  }

  Future<File?> _getOperatorProfilePic(String phone) async {
    final prefs   = await SharedPreferences.getInstance();
    final picPath = prefs.getString('operator_profile_pic_$phone');
    if (picPath != null && File(picPath).existsSync()) return File(picPath);
    return null;
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      _allDeals   = await database.getAllDeals();
      _allFasals  = await database.getAllFasalInfo();
      _allReviews = await database.getAllReviews();

      for (final fasal in _allFasals) {
        if (fasal.farmerPhone.isNotEmpty) {
          if (fasal.farmerName.isNotEmpty)
            _farmerNames[fasal.farmerPhone] = fasal.farmerName;
          if (!_farmerCrops.containsKey(fasal.farmerPhone))
            _farmerCrops[fasal.farmerPhone] = fasal;
        }
      }

      await _loadFarmerProfilePics();

      for (final deal in _allDeals) {
        if (deal.farmerPhone.isNotEmpty &&
            !_farmerNames.containsKey(deal.farmerPhone)) {
          _farmerNames[deal.farmerPhone] = _t('Farmer', 'کسان', 'Kisan');
        }
      }

      final allOpPhones = _allReviews
          .where((r) => r.fromRole == 'farmer')
          .map((r) => r.toPhone)
          .toSet();

      for (final phone in allOpPhones) {
        _operatorNames[phone] = _getOperatorNameFromDeals(phone);
        final pic = await _getOperatorProfilePic(phone);
        if (pic != null) _operatorProfilePics[phone] = pic;
      }

      final List<Map<String, dynamic>> ops = [];
      for (final phone in allOpPhones) {
        final reviews = _allReviews
            .where((r) => r.toPhone == phone && r.fromRole == 'farmer')
            .toList();
        if (reviews.isEmpty) continue;

        final avg         = reviews.fold(0.0, (s, r) => s + r.rating) / reviews.length;
        final opName      = _operatorNames[phone] ?? _getOperatorNameFromDeals(phone);
        final enriched    = await _enrichReviewsWithInfo(reviews);

        ops.add({
          'phone':       phone,
          'name':        opName,
          'rating':      avg,
          'reviewCount': reviews.length,
          'allReviews':  enriched,
          'profilePic':  _operatorProfilePics[phone],
        });
      }

      ops.sort((a, b) =>
          (b['rating'] as double).compareTo(a['rating'] as double));

      if (mounted) {
        setState(() {
          _operators         = ops;
          _filteredOperators = List.from(ops);
          _isLoading         = false;
        });
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Error: $e', _red);
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadFarmerProfilePics() async {
    final phones = _allFasals.map((f) => f.farmerPhone).toSet();
    for (final phone in phones) {
      final pic = await ProfilePicManager.getProfilePic(phone);
      if (pic != null) _farmerProfilePics[phone] = pic;
    }
  }

  String _getOperatorNameFromDeals(String operatorPhone) {
    final deal = _allDeals.firstWhere(
          (d) => d.operatorPhone == operatorPhone,
      orElse: () => Deal(id: 0, operatorPhone: '', farmerPhone: '',
          fasalInfoId: 0, status: '', notes: '', createdAt: DateTime.now()),
    );
    if (deal.notes.isNotEmpty) {
      final match = RegExp(r'Operator: (.+)').firstMatch(deal.notes);
      if (match != null) return match.group(1)!;
    }
    return _t('Operator', 'آپریٹر', 'Operator');
  }

  String _getFarmerNameByPhone(String phone) {
    if (_farmerNames.containsKey(phone) && _farmerNames[phone]!.isNotEmpty)
      return _farmerNames[phone]!;
    return _t('Farmer', 'کسان', 'Kisan');
  }

  File?         _getFarmerProfilePic(String phone) => _farmerProfilePics[phone];
  FasalInfoData? _getFarmerCrop(String phone)       => _farmerCrops[phone];

  String _getCropNameForDeal(String farmerPhone, String operatorPhone) {
    final deal = _allDeals.firstWhere(
          (d) => d.farmerPhone == farmerPhone && d.operatorPhone == operatorPhone,
      orElse: () => Deal(id: 0, operatorPhone: '', farmerPhone: '',
          fasalInfoId: 0, status: '', notes: '', createdAt: DateTime.now()),
    );
    if (deal.id != 0) {
      try {
        final fasal = _allFasals.firstWhere((f) => f.id == deal.fasalInfoId);
        return _getDisplayCrop(fasal.cropType);
      } catch (_) {}
    }
    return _t('General', 'عام', 'General');
  }

  Future<List<Map<String, dynamic>>> _enrichReviewsWithInfo(
      List<Review> reviews) async {
    final List<Map<String, dynamic>> enriched = [];
    for (final rev in reviews) {
      final deal = _allDeals.firstWhere(
            (d) => d.farmerPhone == rev.fromPhone && d.operatorPhone == rev.toPhone,
        orElse: () => Deal(id: 0, operatorPhone: '', farmerPhone: '',
            fasalInfoId: 0, status: '', notes: '', createdAt: DateTime.now()),
      );
      bool isCropDeleted = false;
      if (deal.id != 0) {
        try {
          final fasal = _allFasals.firstWhere((f) => f.id == deal.fasalInfoId);
          isCropDeleted = fasal.isDeleted;
        } catch (_) {}
      }
      enriched.add({
        'review':          rev,
        'farmerName':      _getFarmerNameByPhone(rev.fromPhone),
        'farmerPhone':     rev.fromPhone,
        'farmerProfilePic':_getFarmerProfilePic(rev.fromPhone),
        'cropName':        _getCropNameForDeal(rev.fromPhone, rev.toPhone),
        'isCropDeleted':   isCropDeleted,
        'date':            rev.createdAt,
        'farmerCrop':      _getFarmerCrop(rev.fromPhone),
      });
    }
    enriched.sort((a, b) =>
        (b['date'] as DateTime).compareTo(a['date'] as DateTime));
    return enriched;
  }

  String _getDisplayCrop(String c) {
    if (_isUrdu) {
      switch (c) {
        case 'Wheat':    return 'گندم';
        case 'Rice':     return 'چاول';
        case 'Cotton':   return 'کپاس';
        case 'Sugarcane':return 'گنا';
        case 'Corn':     return 'مکئی';
        case 'Sunflower':return 'سورج مکھی';
        default: return c;
      }
    } else if (_isRoman) {
      switch (c) {
        case 'Wheat':    return 'Gandum';
        case 'Rice':     return 'Chawal';
        case 'Cotton':   return 'Kapas';
        case 'Sugarcane':return 'Ganna';
        case 'Corn':     return 'Makai';
        case 'Sunflower':return 'Suraj Mukhi';
        default: return c;
      }
    }
    return c;
  }

  String _getRelativeTime(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (_isUrdu) {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} سال پہلے';
      if (diff.inDays > 30)  return '${(diff.inDays / 30).floor()} مہینے پہلے';
      if (diff.inDays > 0)   return '${diff.inDays} دن پہلے';
      if (diff.inHours > 0)  return '${diff.inHours} گھنٹے پہلے';
      if (diff.inMinutes > 0) return '${diff.inMinutes} منٹ پہلے';
      return 'ابھی ابھی';
    } else if (_isRoman) {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} saal pehle';
      if (diff.inDays > 30)  return '${(diff.inDays / 30).floor()} mahine pehle';
      if (diff.inDays > 0)   return '${diff.inDays} din pehle';
      if (diff.inHours > 0)  return '${diff.inHours} ghante pehle';
      if (diff.inMinutes > 0) return '${diff.inMinutes} minute pehle';
      return 'abhi abhi';
    } else {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()}y ago';
      if (diff.inDays > 30)  return '${(diff.inDays / 30).floor()}mo ago';
      if (diff.inDays > 0)   return '${diff.inDays}d ago';
      if (diff.inHours > 0)  return '${diff.inHours}h ago';
      if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
      return 'Just now';
    }
  }

  String _getFullDateTime(DateTime d) =>
      '${d.day.toString().padLeft(2,'0')}/${d.month.toString().padLeft(2,'0')}/${d.year} '
          '${d.hour.toString().padLeft(2,'0')}:${d.minute.toString().padLeft(2,'0')}';

  String _getRatingText(double rating) {
    if (_isUrdu) {
      if (rating <= 1.5) return 'بری';
      if (rating <= 2.5) return 'ٹھیک';
      if (rating <= 3.5) return 'اچھا';
      if (rating <= 4.5) return 'بہت اچھا';
      return 'شاندار';
    } else if (_isRoman) {
      if (rating <= 1.5) return 'Buri';
      if (rating <= 2.5) return 'Theek';
      if (rating <= 3.5) return 'Acha';
      if (rating <= 4.5) return 'Bohat Acha';
      return 'Shandar';
    } else {
      if (rating <= 1.5) return 'Bad';
      if (rating <= 2.5) return 'Fair';
      if (rating <= 3.5) return 'Good';
      if (rating <= 4.5) return 'Very Good';
      return 'Excellent';
    }
  }

  void _showSnackBar(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: TextStyle(fontSize: 13, fontFamily: _ff)),
      backgroundColor: color,
      duration: const Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  // ══════════════════════════════════════════════════════════
  // SHARED SMALL WIDGETS
  // ══════════════════════════════════════════════════════════

  Widget _avatar(File? pic, double size, Color accent) => Container(
    width: size, height: size,
    decoration: BoxDecoration(
      color: accent.withOpacity(0.1), shape: BoxShape.circle,
      border: Border.all(color: accent.withOpacity(0.25), width: 1.4),
    ),
    child: ClipOval(
      child: pic != null
          ? Image.file(pic, fit: BoxFit.cover, width: size, height: size)
          : Icon(Icons.person_rounded, size: size * 0.54, color: accent),
    ),
  );

  Widget _stars(double rating, {double size = 14}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: List.generate(5, (i) {
      if (i < rating.floor())
        return Icon(Icons.star_rounded, size: size, color: _amber);
      if (i < rating && rating % 1 > 0)
        return Icon(Icons.star_half_rounded, size: size, color: _amber);
      return Icon(Icons.star_outline_rounded, size: size,
          color: _amber.withOpacity(0.35));
    }),
  );

  Widget _ratingPill(double rating) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: _amber.withOpacity(0.12),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(_getRatingText(rating),
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600,
            color: _amber, fontFamily: _ff)),
  );

  Widget _cropPill(String cropName, bool isDeleted) {
    final color = isDeleted ? _red : _orange;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: _isUrdu
            ? [Text(cropName, style: TextStyle(fontSize: 12,
            fontWeight: FontWeight.w500, color: color, fontFamily: _ff)),
          const SizedBox(width: 5),
          Icon(Icons.grass_rounded, size: 13, color: color)]
            : [Icon(Icons.grass_rounded, size: 13, color: color),
          const SizedBox(width: 5),
          Text(cropName, style: TextStyle(fontSize: 12,
              fontWeight: FontWeight.w500, color: color))],
      ),
    );
  }

  Widget _commentBubble(String comment, bool isDark) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: isDark ? const Color(0xFF2E2E2E) : const Color(0xFFF5F5F5),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: _isUrdu
          ? [Expanded(child: Text(comment,
          style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic,
              color: isDark ? Colors.grey[300] : Colors.grey[700],
              fontFamily: _ff),
          textAlign: TextAlign.right)),
        const SizedBox(width: 8),
        Icon(Icons.format_quote_rounded, size: 14, color: Colors.grey[400])]
          : [Icon(Icons.format_quote_rounded, size: 14, color: Colors.grey[400]),
        const SizedBox(width: 8),
        Expanded(child: Text(comment,
            style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic,
                color: isDark ? Colors.grey[300] : Colors.grey[700])))],
    ),
  );

  /// Info row used in farmer detail sheet
  Widget _infoRow(IconData icon, String label, String value, bool isDark,
      {bool forceLtr = false}) {
    final iconBox = Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
          color: _orange.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10)),
      child: Icon(icon, size: 18, color: _orange),
    );
    final labelW = Text(label,
        style: TextStyle(fontSize: 11, color: Colors.grey[500],
            fontWeight: FontWeight.w500, fontFamily: _ff));
    final valueW = Text(value,
        textDirection: forceLtr ? TextDirection.ltr : null,
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500,
            color: isDark ? Colors.white : Colors.black, fontFamily: _ff),
        textAlign: _ta);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: _isUrdu
            ? [Expanded(child: valueW), const SizedBox(width: 10), labelW,
          const SizedBox(width: 10), iconBox]
            : [iconBox, const SizedBox(width: 10),
          SizedBox(width: 72, child: labelW),
          const SizedBox(width: 10), Expanded(child: valueW)],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // FARMER INFO BOTTOM SHEET
  // ══════════════════════════════════════════════════════════

  void _showFarmerInfo(String farmerName, String farmerPhone,
      FasalInfoData? crop, File? pic) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Directionality(
        textDirection: _dir,
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 30),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(child: Container(width: 44, height: 4,
                  decoration: BoxDecoration(color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 20),

              // Header badge
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: _orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _orange.withOpacity(0.2)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: _isUrdu
                        ? [Text(_t('Farmer Information', 'کسان کی معلومات',
                        'Kisan Ki Maloomat'),
                        style: TextStyle(fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _orange, fontFamily: _ff)),
                      const SizedBox(width: 8),
                      const Icon(Icons.person_rounded, color: _orange, size: 20)]
                        : [const Icon(Icons.person_rounded, color: _orange, size: 20),
                      const SizedBox(width: 8),
                      Text(_t('Farmer Information', 'کسان کی معلومات',
                          'Kisan Ki Maloomat'),
                          style: const TextStyle(fontSize: 14,
                              fontWeight: FontWeight.w700, color: _orange))],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Person row
              Row(
                children: _isUrdu
                    ? [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(farmerName, style: TextStyle(fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black,
                          fontFamily: _ff)),
                      const SizedBox(height: 4),
                      Directionality(textDirection: TextDirection.ltr,
                          child: Text(farmerPhone.getDisplayPhone(),
                              style: TextStyle(fontSize: 13,
                                  color: Colors.grey[500]))),
                    ])),
                  const SizedBox(width: 14),
                  _avatar(pic, 58, _orange)]
                    : [_avatar(pic, 58, _orange),
                  const SizedBox(width: 14),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(farmerName, style: TextStyle(fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black,
                            fontFamily: _ff)),
                        const SizedBox(height: 4),
                        Directionality(textDirection: TextDirection.ltr,
                            child: Text(farmerPhone.getDisplayPhone(),
                                style: TextStyle(fontSize: 13,
                                    color: Colors.grey[500]))),
                      ]))],
              ),

              if (crop != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _orange.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _orange.withOpacity(0.14)),
                  ),
                  child: Column(
                    crossAxisAlignment: _ca,
                    children: [
                      Row(children: _isUrdu
                          ? [Text(_t('Crop Details', 'فصل کی تفصیلات',
                          'Fasal Ki Tafseelat'),
                          style: TextStyle(fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _orange, fontFamily: _ff)),
                        const SizedBox(width: 8),
                        const Icon(Icons.agriculture_rounded,
                            color: _orange, size: 18)]
                          : [const Icon(Icons.agriculture_rounded,
                          color: _orange, size: 18),
                        const SizedBox(width: 8),
                        Text(_t('Crop Details', 'فصل کی تفصیلات',
                            'Fasal Ki Tafseelat'),
                            style: const TextStyle(fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _orange))]),
                      const SizedBox(height: 10),
                      _infoRow(Icons.grass_rounded,
                          _t('Crop', 'فصل', 'Fasal'),
                          _getDisplayCrop(crop.cropType), isDark),
                      _infoRow(Icons.crop_square_rounded,
                          _t('Acres', 'ایکڑ', 'Acre'),
                          crop.acres.toStringAsFixed(1), isDark),
                      _infoRow(Icons.location_on_rounded,
                          _t('Location', 'مقام', 'Muqam'),
                          crop.location, isDark),
                      _infoRow(Icons.percent_rounded,
                          _t('Ready', 'تیاری', 'Tayari'),
                          '${crop.readyPercent.toInt()}%', isDark),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _orange, foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: Text(_t('Close', 'بند کریں', 'Band Karein'),
                      style: TextStyle(fontSize: 15, fontFamily: _ff)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // ALL REVIEWS BOTTOM SHEET
  // ══════════════════════════════════════════════════════════

  void _showAllReviews(String operatorPhone,
      List<Map<String, dynamic>> enrichedReviews,
      String operatorName, File? operatorPic) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final double avg = enrichedReviews.isEmpty ? 0
        : enrichedReviews.fold(0.0, (s, r) =>
    s + (r['review'] as Review).rating) /
        enrichedReviews.length;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.9, minChildSize: 0.5, maxChildSize: 0.95,
        builder: (_, sc) => Directionality(
          textDirection: _dir,
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                Center(child: Container(
                    margin: const EdgeInsets.only(top: 12),
                    width: 44, height: 4,
                    decoration: BoxDecoration(color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 16),

                // Operator gradient card
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                          colors: [_orange, _orange.withOpacity(0.8)],
                          begin: Alignment.topLeft, end: Alignment.bottomRight),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: _orange.withOpacity(0.3),
                          blurRadius: 10, offset: const Offset(0, 4))],
                    ),
                    child: Row(
                      children: _isUrdu
                          ? [
                        Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(operatorName, style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.bold,
                                color: Colors.white)),
                            const SizedBox(height: 4),
                            Directionality(textDirection: TextDirection.ltr,
                                child: Text(operatorPhone.getDisplayPhone(),
                                    style: const TextStyle(fontSize: 13,
                                        color: Colors.white70))),
                          ],
                        )),
                        const SizedBox(width: 14),
                        Container(width: 54, height: 54,
                            decoration: BoxDecoration(color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 8)]),
                            child: ClipOval(child: operatorPic != null
                                ? Image.file(operatorPic, fit: BoxFit.cover)
                                : const Icon(Icons.person_rounded,
                                size: 30, color: _orange))),
                      ]
                          : [
                        Container(width: 54, height: 54,
                            decoration: BoxDecoration(color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 8)]),
                            child: ClipOval(child: operatorPic != null
                                ? Image.file(operatorPic, fit: BoxFit.cover)
                                : const Icon(Icons.person_rounded,
                                size: 30, color: _orange))),
                        const SizedBox(width: 14),
                        Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(operatorName, style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.bold,
                                color: Colors.white)),
                            const SizedBox(height: 4),
                            Directionality(textDirection: TextDirection.ltr,
                                child: Text(operatorPhone.getDisplayPhone(),
                                    style: const TextStyle(fontSize: 13,
                                        color: Colors.white70))),
                          ],
                        )),
                      ],
                    ),
                  ),
                ),

                // Avg rating bar
                if (avg > 0) ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: _amber.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _amber.withOpacity(0.2)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.star_rounded, color: _amber, size: 22),
                          const SizedBox(width: 6),
                          Text(avg.toStringAsFixed(1),
                              style: const TextStyle(fontSize: 20,
                                  fontWeight: FontWeight.bold, color: _amber)),
                          Text('/5', style: TextStyle(fontSize: 13,
                              color: Colors.grey[500])),
                          const SizedBox(width: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _amber.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${enrichedReviews.length} ${_t('Reviews', 'جائزے', 'Reviews')}',
                              style: TextStyle(fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _amber, fontFamily: _ff),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 12),
                Divider(height: 1, color: Colors.grey.withOpacity(0.12)),

                // Section label
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  child: Row(
                    children: _isUrdu
                        ? [Text(_t('All Reviews', 'تمام جائزے', 'Tamam Reviews'),
                        style: TextStyle(fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black,
                            fontFamily: _ff)),
                      const SizedBox(width: 8),
                      const Icon(Icons.comment_rounded, size: 18, color: _orange)]
                        : [const Icon(Icons.comment_rounded, size: 18, color: _orange),
                      const SizedBox(width: 8),
                      Text(_t('All Reviews', 'تمام جائزے', 'Tamam Reviews'),
                          style: TextStyle(fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : Colors.black))],
                  ),
                ),

                Expanded(
                  child: enrichedReviews.isEmpty
                      ? _buildEmptyReviews()
                      : ListView.builder(
                      controller: sc,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: enrichedReviews.length,
                      itemBuilder: (context, i) {
                        final item           = enrichedReviews[i];
                        final rev            = item['review'] as Review;
                        final farmerName     = item['farmerName'] as String;
                        final farmerPhone    = item['farmerPhone'] as String;
                        final farmerPic      = item['farmerProfilePic'] as File?;
                        final cropName       = item['cropName'] as String;
                        final isCropDeleted  = item['isCropDeleted'] as bool;
                        final reviewDate     = item['date'] as DateTime;
                        final farmerCrop     = item['farmerCrop'] as FasalInfoData?;

                        return GestureDetector(
                          onTap: () => _showFarmerInfo(
                              farmerName, farmerPhone, farmerCrop, farmerPic),
                          child: _buildReviewCard(
                            rev: rev, name: farmerName, pic: farmerPic,
                            cropName: cropName,
                            isCropDeleted: isCropDeleted,
                            reviewDate: reviewDate,
                            isDark: isDark,
                          ),
                        );
                      }),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Empty state ──────────────────────────────────────────
  Widget _buildEmptyReviews() => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.star_outline_rounded, size: 56, color: Colors.grey[300]),
      const SizedBox(height: 14),
      Text(_t('No reviews yet', 'ابھی کوئی جائزہ نہیں', 'Abhi koi review nahi'),
          style: TextStyle(fontSize: 15, color: Colors.grey[400], fontFamily: _ff)),
    ]),
  );

  // ─── Full review card (bottom sheet list) ─────────────────
  Widget _buildReviewCard({
    required Review rev,
    required String name,
    required File? pic,
    required String cropName,
    required bool isCropDeleted,
    required DateTime reviewDate,
    required bool isDark,
  }) {
    final dateBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: Colors.grey.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10)),
      child: Text(_getRelativeTime(reviewDate),
          style: TextStyle(fontSize: 10, color: Colors.grey[500],
              fontWeight: FontWeight.w500)),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04),
            blurRadius: 8, offset: const Offset(0, 2))],
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: _ca,
          children: [
            // Top: avatar · name · date
            Row(
              children: _isUrdu
                  ? [dateBadge, const SizedBox(width: 8),
                Expanded(child: Text(name,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black,
                        fontFamily: _ff),
                    textAlign: TextAlign.right)),
                const SizedBox(width: 10),
                _avatar(pic, 44, _orange)]
                  : [_avatar(pic, 44, _orange),
                const SizedBox(width: 10),
                Expanded(child: Text(name,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black))),
                const SizedBox(width: 8), dateBadge],
            ),
            const SizedBox(height: 8),

            // Phone — always LTR
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(mainAxisAlignment: _ma, children: [
                Icon(Icons.phone_rounded, size: 12, color: Colors.grey[500]),
                const SizedBox(width: 4),
                Text(rev.fromPhone.getDisplayPhone(),
                    style: TextStyle(fontSize: 12, color: Colors.grey[500])),
              ]),
            ),
            const SizedBox(height: 10),

            // Crop + stars
            Wrap(spacing: 8, runSpacing: 6, alignment: _wa, children: [
              _cropPill(cropName, isCropDeleted),
              Row(mainAxisSize: MainAxisSize.min, children: [
                _stars(rev.rating),
                const SizedBox(width: 6),
                _ratingPill(rev.rating),
              ]),
            ]),

            if (rev.comment.isNotEmpty) ...[
              const SizedBox(height: 10),
              _commentBubble(rev.comment, isDark),
            ],

            const SizedBox(height: 6),
            Align(
              alignment: _isUrdu ? Alignment.centerLeft : Alignment.centerRight,
              child: Text(_getFullDateTime(reviewDate),
                  style: TextStyle(fontSize: 10, color: Colors.grey[400])),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg     = isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF6F3EE);

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: bg,
        body: Directionality(
          textDirection: _dir,
          child: Column(
            children: [
              // ── Search bar ─────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF2A2A2D) : Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
                        blurRadius: 8, offset: const Offset(0, 2))],
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (v) { _searchQuery = v; _filterOperators(); },
                    textAlign: _isUrdu ? TextAlign.right : TextAlign.left,
                    style: TextStyle(fontSize: 14,
                        color: isDark ? Colors.white : Colors.black87),
                    decoration: InputDecoration(
                      hintText: _t(
                          'Search by name or phone...',
                          'نام یا فون نمبر سے تلاش کریں...',
                          'Naam ya phone number se talash karein...'),
                      hintStyle: TextStyle(fontSize: 13, color: Colors.grey[400],
                          fontFamily: _ff),
                      prefixIcon: const Icon(Icons.search_rounded,
                          color: _orange, size: 22),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                          icon: Icon(Icons.clear_rounded,
                              color: Colors.grey[400], size: 20),
                          onPressed: () {
                            _searchController.clear();
                            _searchQuery = '';
                            _filterOperators();
                          })
                          : null,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 14),
                    ),
                  ),
                ),
              ),

              // ── List ────────────────────────────────────
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _load,
                  color: _orange,
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _filteredOperators.isEmpty
                      ? _buildEmptyList()
                      : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: _filteredOperators.length,
                    itemBuilder: (_, i) =>
                        _buildOperatorCard(_filteredOperators[i], isDark),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyList() => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
            color: _orange.withOpacity(0.06), shape: BoxShape.circle),
        child: Icon(Icons.people_outline_rounded, size: 52,
            color: _orange.withOpacity(0.35)),
      ),
      const SizedBox(height: 16),
      Text(_t('No operators found', 'کوئی آپریٹر نہیں ملا', 'Koi operator nahi mila'),
          style: TextStyle(fontSize: 15, color: Colors.grey[500], fontFamily: _ff)),
      if (_searchQuery.isNotEmpty) ...[
        const SizedBox(height: 6),
        Text(_t('Try different search', 'مختلف تلاش کریں', 'Mukhtalif talash karein'),
            style: TextStyle(fontSize: 13, color: Colors.grey[400], fontFamily: _ff)),
      ],
    ]),
  );

  // ─── Operator card ────────────────────────────────────────
  Widget _buildOperatorCard(Map<String, dynamic> op, bool isDark) {
    final phone       = op['phone'] as String;
    final name        = op['name'] as String;
    final rating      = op['rating'] as double;
    final reviewCount = op['reviewCount'] as int;
    final allReviews  = op['allReviews'] as List<Map<String, dynamic>>;
    final opPic       = op['profilePic'] as File?;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06),
            blurRadius: 12, offset: const Offset(0, 4))],
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          // ── Coloured top strip ────────────────────────
          Container(height: 4, decoration: BoxDecoration(
              color: _orange,
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20)))),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Operator header row ───────────────────
                Row(
                  children: [
                    _avatar(opPic, 62, _orange),
                    const SizedBox(width: 14),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: _ca,
                        children: [
                          Text(name, style: TextStyle(fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : Colors.black,
                              fontFamily: _ff)),
                          const SizedBox(height: 3),
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Row(mainAxisAlignment: _ma, children: [
                              Icon(Icons.phone_rounded, size: 12,
                                  color: Colors.grey[400]),
                              const SizedBox(width: 4),
                              Text(phone.getDisplayPhone(),
                                  style: TextStyle(fontSize: 13,
                                      color: Colors.grey[500])),
                            ]),
                          ),
                          const SizedBox(height: 6),

                          // Stars + count tappable
                          GestureDetector(
                            onTap: () => _showAllReviews(
                                phone, allReviews, name, opPic),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: _amber.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: _amber.withOpacity(0.25)),
                              ),
                              child: Row(mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _stars(rating, size: 14),
                                    const SizedBox(width: 6),
                                    Text(
                                        '${rating.toStringAsFixed(1)} ($reviewCount)',
                                        style: TextStyle(fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: _amber)),
                                    const SizedBox(width: 4),
                                    Icon(Icons.chevron_right_rounded,
                                        size: 14, color: _amber),
                                  ]),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),
                Divider(height: 1, color: Colors.grey.withOpacity(0.1)),
                const SizedBox(height: 12),

                // ── Recent reviews preview ────────────────
                if (allReviews.isNotEmpty) ...[
                  Row(children: _isUrdu
                      ? [Text(_t('Recent Reviews', 'حالیہ جائزے', 'Haliya Reviews'),
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white70 : Colors.grey[700],
                          fontFamily: _ff)),
                    const SizedBox(width: 8),
                    Icon(Icons.history_rounded, size: 15,
                        color: isDark ? Colors.white54 : Colors.grey[500])]
                      : [Icon(Icons.history_rounded, size: 15,
                      color: isDark ? Colors.white54 : Colors.grey[500]),
                    const SizedBox(width: 8),
                    Text(_t('Recent Reviews', 'حالیہ جائزے', 'Haliya Reviews'),
                        style: TextStyle(fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white70 : Colors.grey[700],
                            fontFamily: _ff))]),
                  const SizedBox(height: 10),

                  ...allReviews.take(2).map((item) {
                    final rev           = item['review'] as Review;
                    final farmerName    = item['farmerName'] as String;
                    final farmerPic     = item['farmerProfilePic'] as File?;
                    final cropName      = item['cropName'] as String;
                    final isCropDeleted = item['isCropDeleted'] as bool;
                    final reviewDate    = item['date'] as DateTime;
                    final farmerPhone   = item['farmerPhone'] as String;
                    final farmerCrop    = item['farmerCrop'] as FasalInfoData?;

                    return GestureDetector(
                      onTap: () => _showFarmerInfo(
                          farmerName, farmerPhone, farmerCrop, farmerPic),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF2A2A2A)
                              : const Color(0xFFF8F9FA),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: Colors.grey.withOpacity(0.08)),
                        ),
                        child: Column(
                          crossAxisAlignment: _ca,
                          children: [
                            // Farmer row
                            Row(
                              children: _isUrdu
                                  ? [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                      color: Colors.grey.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8)),
                                  child: Text(_getRelativeTime(reviewDate),
                                      style: TextStyle(fontSize: 10,
                                          color: Colors.grey[500])),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(farmerName,
                                      style: TextStyle(fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: isDark
                                              ? Colors.white70
                                              : Colors.grey[700],
                                          fontFamily: _ff),
                                      textAlign: TextAlign.right),
                                ),
                                const SizedBox(width: 8),
                                _avatar(farmerPic, 34, _orange),
                              ]
                                  : [
                                _avatar(farmerPic, 34, _orange),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(farmerName,
                                      style: TextStyle(fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: isDark
                                              ? Colors.white70
                                              : Colors.grey[700],
                                          fontFamily: _ff)),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                      color: Colors.grey.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8)),
                                  child: Text(_getRelativeTime(reviewDate),
                                      style: TextStyle(fontSize: 10,
                                          color: Colors.grey[500])),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),

                            // Stars + crop
                            Wrap(spacing: 8, runSpacing: 4, alignment: _wa,
                                children: [
                                  _stars(rev.rating, size: 12),
                                  _cropPill(cropName, isCropDeleted),
                                ]),

                            if (rev.comment.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(rev.comment,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: _ta,
                                  style: TextStyle(fontSize: 12,
                                      color: Colors.grey[500], fontFamily: _ff)),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),
                ],

                const SizedBox(height: 12),

                // ── View all button ───────────────────────
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        _showAllReviews(phone, allReviews, name, opPic),
                    icon: Icon(Icons.list_alt_rounded, size: 18, color: _blue),
                    label: Text(
                      '${_t('View All Reviews', 'تمام جائزے دیکھیں', 'Tamam Reviews Dekhein')} ($reviewCount)',
                      style: TextStyle(fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _blue, fontFamily: _ff),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: _blue),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),

                // ── Hint text ─────────────────────────────
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    children: _isUrdu
                        ? [
                      Expanded(
                        child: Text(
                          _t('Tap on any review to see farmer details',
                              'کسی بھی جائزے پر ٹیپ کریں کسان کی تفصیلات دیکھنے کے لیے',
                              'Kisi bhi review par tap karein kisan ki tafseelat dekhne ke liye'),
                          style: TextStyle(fontSize: 11,
                              color: Colors.grey[500], fontFamily: _ff),
                          textAlign: TextAlign.right,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(Icons.info_outline_rounded,
                          size: 13, color: Colors.grey[400]),
                    ]
                        : [
                      Icon(Icons.info_outline_rounded,
                          size: 13, color: Colors.grey[400]),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _t('Tap on any review to see farmer details',
                              'کسی بھی جائزے پر ٹیپ کریں کسان کی تفصیلات دیکھنے کے لیے',
                              'Kisi bhi review par tap karein kisan ki tafseelat dekhne ke liye'),
                          style: TextStyle(fontSize: 11,
                              color: Colors.grey[500], fontFamily: _ff),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// MY DEALS SCREEN (Farmer Side) - WITH OPERATOR PICTURE & NAME
// ============================================================
// ============================================================
// MY DEALS SCREEN (Farmer Side) - IMPROVED UI + ALIGNMENT
// ============================================================

class MyDealsScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final bool isRoman;
  final String farmerPhone;
  final File? profilePic;

  const MyDealsScreen({
    super.key,
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.isRoman,
    required this.farmerPhone,
    this.profilePic,
  });

  @override
  State<MyDealsScreen> createState() => _MyDealsScreenState();
}

class _MyDealsScreenState extends State<MyDealsScreen>
    with SingleTickerProviderStateMixin {
  List<Deal> _deals = [];
  List<Deal> _filteredDeals = [];
  List<Review> _allReviews = [];
  List<FasalInfoData> _allFasals = [];
  Map<String, String> _farmerNames = {};
  Map<String, File?> _farmerProfilePics = {};
  Map<String, File?> _operatorProfilePics = {};
  Map<String, String> _operatorNames = {};
  bool _isLoading = true;
  String _tab = 'pending';
  Deal? _lastDeletedDeal;
  List<Review>? _lastDeletedReviews;
  Timer? _undoTimer;

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  late TabController _tabController;

  // ── Color palette ─────────────────────────────────────────
  static const Color _orange = Color(0xFFE87722);
  static const Color _green = Color(0xFF2D7A45);
  static const Color _red = Color(0xFFCB3333);
  static const Color _amber = Color(0xFFD4870F);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        setState(() {
          if (_tabController.index == 0) _tab = 'pending';
          else if (_tabController.index == 1) _tab = 'accepted';
          else _tab = 'rejected';
        });
      }
    });
    _load();
    dataSyncNotifier.addListener(_onDataSync);
  }

  void _onDataSync() {
    if (mounted && dataSyncNotifier.lastUpdatedScreen != 'MyDealsScreen') {
      _load();
    }
  }

  @override
  void dispose() {
    dataSyncNotifier.removeListener(_onDataSync);
    _undoTimer?.cancel();
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _filterDeals() {
    if (_searchQuery.isEmpty) {
      setState(() => _filteredDeals = List.from(_deals));
    } else {
      setState(() {
        _filteredDeals = _deals.where((deal) {
          final operatorName = _operatorNames[deal.operatorPhone] ??
              _t('Operator', 'آپریٹر', 'Operator');
          final phone = deal.operatorPhone.toLowerCase();
          final query = _searchQuery.toLowerCase();
          return operatorName.toLowerCase().contains(query) ||
              phone.contains(query);
        }).toList();
      });
    }
  }

  Future<File?> _getOperatorProfilePic(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    final picKey = 'operator_profile_pic_$phone';
    final picPath = prefs.getString(picKey);
    if (picPath != null && File(picPath).existsSync()) return File(picPath);
    return null;
  }

  Future<String> _getOperatorNameFromDeal(String operatorPhone) async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString('name_operator_$operatorPhone');
    if (name != null && name.isNotEmpty) return name;
    return _t('Operator', 'آپریٹر', 'Operator');
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final data = await database.getDealsByFarmer(widget.farmerPhone);
      final reviews = await database.getAllReviews();
      final fasals = await database.getAllFasalInfo();

      for (final fasal in fasals) {
        if (fasal.farmerPhone.isNotEmpty && fasal.farmerName.isNotEmpty) {
          _farmerNames[fasal.farmerPhone] = fasal.farmerName;
        }
      }

      await _loadFarmerProfilePics();

      for (final deal in data) {
        final operatorPhone = deal.operatorPhone;
        if (!_operatorProfilePics.containsKey(operatorPhone)) {
          final pic = await _getOperatorProfilePic(operatorPhone);
          if (pic != null) _operatorProfilePics[operatorPhone] = pic;
        }
        if (!_operatorNames.containsKey(operatorPhone)) {
          String operatorName = '';
          final regex = RegExp(r'Operator: (.+?)(?:\n|$)');
          final match = regex.firstMatch(deal.notes);
          if (match != null) operatorName = match.group(1)!;
          if (operatorName.isEmpty)
            operatorName = _t('Operator', 'آپریٹر', 'Operator');
          _operatorNames[operatorPhone] = operatorName;
        }
      }

      if (mounted) {
        setState(() {
          _deals = data;
          _filteredDeals = List.from(data);
          _allReviews = reviews;
          _allFasals = fasals;
          _isLoading = false;
        });
        _filterDeals();
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Error: ${e.toString()}', _red);
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadFarmerProfilePics() async {
    final farmerPhones = _allFasals.map((f) => f.farmerPhone).toSet();
    for (final phone in farmerPhones) {
      final prefs = await SharedPreferences.getInstance();
      final picPath = prefs.getString('profile_pic_$phone');
      if (picPath != null && File(picPath).existsSync()) {
        _farmerProfilePics[phone] = File(picPath);
      }
    }
  }

  String _t(String en, String ur, String roman) {
    if (widget.isUrdu) return ur;
    if (widget.isRoman) return roman;
    return en;
  }

  bool get _isUrdu => widget.isUrdu;

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (widget.isUrdu) {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} سال پہلے';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} مہینے پہلے';
      if (diff.inDays > 0) return '${diff.inDays} دن پہلے';
      if (diff.inHours > 0) return '${diff.inHours} گھنٹے پہلے';
      if (diff.inMinutes > 0) return '${diff.inMinutes} منٹ پہلے';
      return 'ابھی ابھی';
    } else if (widget.isRoman) {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} saal pehle';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} mahine pehle';
      if (diff.inDays > 0) return '${diff.inDays} din pehle';
      if (diff.inHours > 0) return '${diff.inHours} ghante pehle';
      if (diff.inMinutes > 0) return '${diff.inMinutes} minute pehle';
      return 'abhi abhi';
    } else {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()}y ago';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()}mo ago';
      if (diff.inDays > 0) return '${diff.inDays}d ago';
      if (diff.inHours > 0) return '${diff.inHours}h ago';
      if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
      return 'Just now';
    }
  }

  String _getFullDateTime(DateTime date) =>
      '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

  String _getRatingText(double rating) {
    if (widget.isUrdu) {
      if (rating <= 1.5) return 'بری';
      if (rating <= 2.5) return 'ٹھیک';
      if (rating <= 3.5) return 'اچھا';
      if (rating <= 4.5) return 'بہت اچھا';
      return 'شاندار';
    } else if (widget.isRoman) {
      if (rating <= 1.5) return 'Buri';
      if (rating <= 2.5) return 'Theek';
      if (rating <= 3.5) return 'Acha';
      if (rating <= 4.5) return 'Bohat Acha';
      return 'Shandar';
    } else {
      if (rating <= 1.5) return 'Bad';
      if (rating <= 2.5) return 'Fair';
      if (rating <= 3.5) return 'Good';
      if (rating <= 4.5) return 'Very Good';
      return 'Excellent';
    }
  }

  String _getFarmerNameByPhone(String phone) {
    if (_farmerNames.containsKey(phone) && _farmerNames[phone]!.isNotEmpty)
      return _farmerNames[phone]!;
    return _t('Farmer', 'کسان', 'Kisan');
  }

  File? _getFarmerProfilePic(String phone) => _farmerProfilePics[phone];

  String _getDisplayCrop(String englishCrop) {
    if (widget.isUrdu) {
      switch (englishCrop) {
        case 'Wheat': return 'گندم';
        case 'Rice': return 'چاول';
        case 'Cotton': return 'کپاس';
        case 'Sugarcane': return 'گنا';
        case 'Corn': return 'مکئی';
        case 'Sunflower': return 'سورج مکھی';
        default: return englishCrop;
      }
    } else if (widget.isRoman) {
      switch (englishCrop) {
        case 'Wheat': return 'Gandum';
        case 'Rice': return 'Chawal';
        case 'Cotton': return 'Kapas';
        case 'Sugarcane': return 'Ganna';
        case 'Corn': return 'Makai';
        case 'Sunflower': return 'Suraj Mukhi';
        default: return englishCrop;
      }
    }
    return englishCrop;
  }

  String _getCropNameForDeal(int fasalInfoId) {
    final fasal = _allFasals.firstWhere(
          (f) => f.id == fasalInfoId,
      orElse: () => FasalInfoData(
        id: 0,
        farmerPhone: '',
        farmerName: '',
        cropType: _t('Deleted Crop', 'حذف شدہ فصل', 'Deleted Fasal'),
        acres: 0,
        readyPercent: 0,
        location: '',
        photoPath: null,
        notes: '',
        isAvailable: false,
        isDeleted: true,
        deletedAt: null,
        updatedAt: DateTime.now(),
      ),
    );
    return _getDisplayCrop(fasal.cropType);
  }

  FasalInfoData? _getCropDetails(int fasalInfoId) {
    try {
      return _allFasals.firstWhere((f) => f.id == fasalInfoId);
    } catch (e) {
      return null;
    }
  }

  bool _hasFarmerReviewedOperator(String operatorPhone) =>
      _allReviews.any(
              (r) => r.fromPhone == widget.farmerPhone && r.toPhone == operatorPhone);

  Review? _getFarmerReviewForOperator(String operatorPhone) {
    try {
      return _allReviews.firstWhere(
              (r) => r.fromPhone == widget.farmerPhone && r.toPhone == operatorPhone);
    } catch (e) {
      return null;
    }
  }

  List<Review> _getAllReviewsAboutOperator(String operatorPhone) =>
      _allReviews.where((r) => r.toPhone == operatorPhone).toList();

  List<Review> _getReviewsFromOperatorsToFarmer() => _allReviews
      .where((r) =>
  r.toPhone == widget.farmerPhone && r.fromRole == 'operator')
      .toList();

  void _showSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            fontSize: 13,
            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
          ),
        ),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ─── Info row used inside bottom sheets ───────────────────
  Widget _infoRow(
      IconData icon, String label, String value, bool isDark, bool isUrdu) {
    final iconBox = Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: _orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 18, color: _orange),
    );

    final labelText = Text(
      label,
      style: TextStyle(
        fontSize: 11,
        color: Colors.grey[500],
        fontWeight: FontWeight.w500,
        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
      ),
    );

    // Phone numbers always LTR
    final isPhoneValue =
        icon == Icons.phone_rounded || value.contains('+');

    final valueText = Text(
      value,
      textDirection: isPhoneValue ? TextDirection.ltr : null,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: isDark ? Colors.white : Colors.black,
        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
      ),
      textAlign: isUrdu ? TextAlign.right : TextAlign.left,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: isUrdu
            ? [
          Expanded(child: valueText),
          const SizedBox(width: 10),
          labelText,
          const SizedBox(width: 10),
          iconBox,
        ]
            : [
          iconBox,
          const SizedBox(width: 10),
          SizedBox(width: 70, child: labelText),
          const SizedBox(width: 10),
          Expanded(child: valueText),
        ],
      ),
    );
  }

  // ─── Review stars widget ───────────────────────────────────
  Widget _buildStars(double rating, {double size = 14}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        if (i < rating.floor()) {
          return Icon(Icons.star_rounded, size: size, color: _amber);
        } else if (i < rating && rating % 1 > 0) {
          return Icon(Icons.star_half_rounded, size: size, color: _amber);
        }
        return Icon(Icons.star_outline_rounded, size: size, color: _amber.withOpacity(0.4));
      }),
    );
  }

  // ─── Rating badge ──────────────────────────────────────────
  Widget _ratingBadge(double rating) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: _amber.withOpacity(0.12),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(
      _getRatingText(rating),
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w600,
        color: _amber,
        fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
      ),
    ),
  );

  // ─── Crop tag ──────────────────────────────────────────────
  Widget _cropTag(String cropName, bool isCropDeleted) {
    final color = isCropDeleted ? _red : _green;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: _isUrdu
            ? [
          Text(cropName,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: color,
                  fontFamily: 'NotoNastaliqUrdu')),
          const SizedBox(width: 5),
          Icon(Icons.grass_rounded, size: 13, color: color),
        ]
            : [
          Icon(Icons.grass_rounded, size: 13, color: color),
          const SizedBox(width: 5),
          Text(cropName,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: color,
                  fontFamily: widget.isRoman ? null : null)),
        ],
      ),
    );
  }

  // ─── Comment bubble ────────────────────────────────────────
  Widget _commentBubble(String comment, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[850] : const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: _isUrdu
            ? [
          Expanded(
            child: Text(comment,
                style: TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: isDark ? Colors.grey[300] : Colors.grey[700],
                    fontFamily: 'NotoNastaliqUrdu'),
                textAlign: TextAlign.right),
          ),
          const SizedBox(width: 8),
          Icon(Icons.format_quote_rounded, size: 14, color: Colors.grey[400]),
        ]
            : [
          Icon(Icons.format_quote_rounded, size: 14, color: Colors.grey[400]),
          const SizedBox(width: 8),
          Expanded(
            child: Text(comment,
                style: TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: isDark ? Colors.grey[300] : Colors.grey[700])),
          ),
        ],
      ),
    );
  }

  // ─── Person row (avatar + name + phone) ───────────────────
  Widget _personRow({
    required File? pic,
    required String name,
    required String phone,
    required bool isDark,
    double avatarSize = 50,
  }) {
    final avatar = Container(
      width: avatarSize,
      height: avatarSize,
      decoration: BoxDecoration(
        color: _orange.withOpacity(0.1),
        shape: BoxShape.circle,
        border: Border.all(color: _orange.withOpacity(0.25), width: 1.5),
      ),
      child: ClipOval(
        child: pic != null
            ? Image.file(pic, fit: BoxFit.cover)
            : Icon(Icons.person_rounded,
            size: avatarSize * 0.55, color: _orange),
      ),
    );

    final nameCol = Expanded(
      child: Column(
        crossAxisAlignment:
        _isUrdu ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Text(name,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
                fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
              )),
          const SizedBox(height: 3),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(phone.getDisplayPhone(),
                style: TextStyle(fontSize: 13, color: Colors.grey[500])),
          ),
        ],
      ),
    );

    return Row(
      children: _isUrdu
          ? [nameCol, const SizedBox(width: 14), avatar]
          : [avatar, const SizedBox(width: 14), nameCol],
    );
  }

  // ════════════════════════════════════════════════════════════
  // FARMER INFO BOTTOM SHEET
  // ════════════════════════════════════════════════════════════

  void _showFarmerInfo(
      String farmerPhone, String farmerName, FasalInfoData? crop, File? pic) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Directionality(
        textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 30),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius:
            const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),

              // Header badge
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: _orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _orange.withOpacity(0.2)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: _isUrdu
                      ? [
                    Text(
                        _t('Farmer Information', 'کسان کی معلومات',
                            'Kisan Ki Maloomat'),
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: _orange,
                            fontFamily: 'NotoNastaliqUrdu')),
                    const SizedBox(width: 10),
                    Icon(Icons.person_rounded, color: _orange, size: 20),
                  ]
                      : [
                    Icon(Icons.person_rounded, color: _orange, size: 20),
                    const SizedBox(width: 10),
                    Text(
                        _t('Farmer Information', 'کسان کی معلومات',
                            'Kisan Ki Maloomat'),
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: _orange)),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              _personRow(
                  pic: pic,
                  name: farmerName,
                  phone: farmerPhone,
                  isDark: isDark),

              if (crop != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _orange.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _orange.withOpacity(0.15)),
                  ),
                  child: Column(
                    crossAxisAlignment: _isUrdu
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: _isUrdu
                            ? [
                          Text(
                              _t('Crop Details', 'فصل کی تفصیلات',
                                  'Fasal Ki Tafseelat'),
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _orange,
                                  fontFamily: 'NotoNastaliqUrdu')),
                          const SizedBox(width: 8),
                          Icon(Icons.agriculture_rounded,
                              color: _orange, size: 18),
                        ]
                            : [
                          Icon(Icons.agriculture_rounded,
                              color: _orange, size: 18),
                          const SizedBox(width: 8),
                          Text(
                              _t('Crop Details', 'فصل کی تفصیلات',
                                  'Fasal Ki Tafseelat'),
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _orange)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _infoRow(Icons.grass_rounded,
                          _t('Crop', 'فصل', 'Fasal'),
                          _getDisplayCrop(crop.cropType), isDark, _isUrdu),
                      _infoRow(Icons.crop_square_rounded,
                          _t('Acres', 'ایکڑ', 'Acre'),
                          crop.acres.toStringAsFixed(1), isDark, _isUrdu),
                      _infoRow(Icons.percent_rounded,
                          _t('Ready %', 'تیاری %', 'Tayari %'),
                          '${crop.readyPercent.toInt()}%', isDark, _isUrdu),
                      _infoRow(Icons.location_on_rounded,
                          _t('Location', 'مقام', 'Muqam'),
                          crop.location, isDark, _isUrdu),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _orange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: Text(
                    _t('Close', 'بند کریں', 'Band Karein'),
                    style: TextStyle(
                        fontSize: 15,
                        fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // OPERATOR REVIEWS BOTTOM SHEET
  // ════════════════════════════════════════════════════════════

  void _showOperatorReviews(String operatorPhone) {
    final allReviews = _getAllReviewsAboutOperator(operatorPhone);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final double avgRating = allReviews.isEmpty
        ? 0
        : allReviews.fold(0.0, (s, r) => s + r.rating) / allReviews.length;
    final operatorPic = _operatorProfilePics[operatorPhone];
    final operatorName =
        _operatorNames[operatorPhone] ?? _t('Operator', 'آپریٹر', 'Operator');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, sc) => Directionality(
          textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                // Handle
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2)),
                ),
                const SizedBox(height: 16),

                // Operator header card
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [_orange, _orange.withOpacity(0.8)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                            color: _orange.withOpacity(0.3),
                            blurRadius: 10,
                            offset: const Offset(0, 4)),
                      ],
                    ),
                    child: Row(
                      children: _isUrdu
                          ? [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(operatorName,
                                  style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white)),
                              const SizedBox(height: 4),
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                    operatorPhone.getDisplayPhone(),
                                    style: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.white70)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 8)
                              ]),
                          child: ClipOval(
                            child: operatorPic != null
                                ? Image.file(operatorPic,
                                fit: BoxFit.cover)
                                : const Icon(Icons.person_rounded,
                                size: 30, color: _orange),
                          ),
                        ),
                      ]
                          : [
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 8)
                              ]),
                          child: ClipOval(
                            child: operatorPic != null
                                ? Image.file(operatorPic,
                                fit: BoxFit.cover)
                                : const Icon(Icons.person_rounded,
                                size: 30, color: _orange),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(operatorName,
                                  style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white)),
                              const SizedBox(height: 4),
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                    operatorPhone.getDisplayPhone(),
                                    style: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.white70)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Avg rating bar
                if (avgRating > 0) ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: _amber.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _amber.withOpacity(0.2)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.star_rounded, color: _amber, size: 22),
                          const SizedBox(width: 6),
                          Text(avgRating.toStringAsFixed(1),
                              style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: _amber)),
                          Text('/5',
                              style: TextStyle(
                                  fontSize: 13, color: Colors.grey[500])),
                          const SizedBox(width: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _amber.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${allReviews.length} ${_t('Reviews', 'جائزے', 'Reviews')}',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _amber,
                                  fontFamily:
                                  _isUrdu ? 'NotoNastaliqUrdu' : null),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 12),
                Divider(height: 1, color: Colors.grey.withOpacity(0.12)),
                const SizedBox(height: 4),

                // Section label
                Padding(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: _isUrdu
                        ? [
                      Text(
                          _t('All Reviews', 'تمام جائزے', 'Tamam Reviews'),
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : Colors.black,
                              fontFamily: 'NotoNastaliqUrdu')),
                      const SizedBox(width: 8),
                      Icon(Icons.comment_rounded,
                          size: 18, color: _orange),
                    ]
                        : [
                      Icon(Icons.comment_rounded,
                          size: 18, color: _orange),
                      const SizedBox(width: 8),
                      Text(
                          _t('All Reviews', 'تمام جائزے', 'Tamam Reviews'),
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color:
                              isDark ? Colors.white : Colors.black)),
                    ],
                  ),
                ),

                Expanded(
                  child: allReviews.isEmpty
                      ? _buildEmptyReviews()
                      : ListView.builder(
                    controller: sc,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: allReviews.length,
                    itemBuilder: (context, index) {
                      final rev = allReviews[index];
                      final farmerName =
                      _getFarmerNameByPhone(rev.fromPhone);
                      final farmerProfilePic =
                      _getFarmerProfilePic(rev.fromPhone);
                      final cropName = _getCropNameForDeal(
                        _deals
                            .firstWhere(
                              (d) =>
                          d.operatorPhone == operatorPhone &&
                              d.farmerPhone == rev.fromPhone,
                          orElse: () => _deals.first,
                        )
                            .fasalInfoId,
                      );
                      final isCropDeleted = cropName.contains('Deleted');
                      final cropDetails = _getCropDetails(
                        _deals
                            .firstWhere(
                              (d) =>
                          d.operatorPhone == operatorPhone &&
                              d.farmerPhone == rev.fromPhone,
                          orElse: () => _deals.first,
                        )
                            .fasalInfoId,
                      );

                      return GestureDetector(
                        onTap: () => _showFarmerInfo(rev.fromPhone,
                            farmerName, cropDetails, farmerProfilePic),
                        child: _buildReviewCard(
                          rev: rev,
                          name: farmerName,
                          pic: farmerProfilePic,
                          cropName: cropName,
                          isCropDeleted: isCropDeleted,
                          accentColor: _orange,
                          isDark: isDark,
                        ),
                      );
                    },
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

  // ════════════════════════════════════════════════════════════
  // OPERATOR REVIEWS FOR FARMER BOTTOM SHEET
  // ════════════════════════════════════════════════════════════

  void _showOperatorReviewsForFarmer() {
    final myReviews = _getReviewsFromOperatorsToFarmer();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, sc) => Directionality(
          textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2)),
                ),
                const SizedBox(height: 16),

                // Header card — green
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [_green, _green.withOpacity(0.8)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                            color: _green.withOpacity(0.25),
                            blurRadius: 10,
                            offset: const Offset(0, 4)),
                      ],
                    ),
                    child: Row(
                      children: _isUrdu
                          ? [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                  _t('Reviews from Operators',
                                      'آپریٹرز کے جائزے',
                                      'Operators Ke Reviews'),
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white)),
                              const SizedBox(height: 4),
                              Text(
                                  '${myReviews.length} ${_t('Reviews', 'جائزے', 'Reviews')}',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      color: Colors.white70)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Container(
                          width: 50,
                          height: 50,
                          decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle),
                          child: ClipOval(
                            child: widget.profilePic != null
                                ? Image.file(widget.profilePic!,
                                fit: BoxFit.cover)
                                : const Icon(Icons.person_rounded,
                                size: 28, color: _green),
                          ),
                        ),
                      ]
                          : [
                        Container(
                          width: 50,
                          height: 50,
                          decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle),
                          child: ClipOval(
                            child: widget.profilePic != null
                                ? Image.file(widget.profilePic!,
                                fit: BoxFit.cover)
                                : const Icon(Icons.person_rounded,
                                size: 28, color: _green),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  _t('Reviews from Operators',
                                      'آپریٹرز کے جائزے',
                                      'Operators Ke Reviews'),
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white)),
                              const SizedBox(height: 4),
                              Text(
                                  '${myReviews.length} ${_t('Reviews', 'جائزے', 'Reviews')}',
                                  style: const TextStyle(
                                      fontSize: 13,
                                      color: Colors.white70)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),
                Divider(height: 1, color: Colors.grey.withOpacity(0.12)),

                Expanded(
                  child: myReviews.isEmpty
                      ? _buildEmptyReviews()
                      : ListView.builder(
                    controller: sc,
                    padding: const EdgeInsets.all(16),
                    itemCount: myReviews.length,
                    itemBuilder: (context, index) {
                      final rev = myReviews[index];
                      final operatorName = _operatorNames[rev.fromPhone] ??
                          _t('Operator', 'آپریٹر', 'Operator');
                      final operatorPic =
                      _operatorProfilePics[rev.fromPhone];
                      final cropName = _getCropNameForDeal(
                        _deals
                            .firstWhere(
                              (d) => d.operatorPhone == rev.fromPhone,
                          orElse: () => _deals.first,
                        )
                            .fasalInfoId,
                      );
                      final isCropDeleted = cropName.contains('Deleted');

                      return _buildReviewCard(
                        rev: rev,
                        name: operatorName,
                        pic: operatorPic,
                        cropName: cropName,
                        isCropDeleted: isCropDeleted,
                        accentColor: _green,
                        isDark: isDark,
                      );
                    },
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

  // ─── Shared review card ────────────────────────────────────
  Widget _buildReviewCard({
    required Review rev,
    required String name,
    required File? pic,
    required String cropName,
    required bool isCropDeleted,
    required Color accentColor,
    required bool isDark,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment:
          _isUrdu ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            // Person row + date
            Row(
              children: _isUrdu
                  ? [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10)),
                  child: Text(_formatDate(rev.createdAt),
                      style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey[500],
                          fontWeight: FontWeight.w500)),
                ),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(name,
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black,
                            fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null),
                        textAlign: TextAlign.right)),
                const SizedBox(width: 10),
                _avatar(pic, 44, accentColor),
              ]
                  : [
                _avatar(pic, 44, accentColor),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(name,
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black))),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10)),
                  child: Text(_formatDate(rev.createdAt),
                      style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey[500],
                          fontWeight: FontWeight.w500)),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Phone
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                mainAxisAlignment:
                _isUrdu ? MainAxisAlignment.end : MainAxisAlignment.start,
                children: [
                  Icon(Icons.phone_rounded, size: 12, color: Colors.grey[500]),
                  const SizedBox(width: 4),
                  Text(rev.fromPhone.getDisplayPhone(),
                      style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Crop tag + stars row
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment:
              _isUrdu ? WrapAlignment.end : WrapAlignment.start,
              children: [
                _cropTag(cropName, isCropDeleted),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildStars(rev.rating),
                    const SizedBox(width: 6),
                    _ratingBadge(rev.rating),
                  ],
                ),
              ],
            ),

            if (rev.comment.isNotEmpty) ...[
              const SizedBox(height: 10),
              _commentBubble(rev.comment, isDark),
            ],

            const SizedBox(height: 6),
            Align(
              alignment:
              _isUrdu ? Alignment.centerLeft : Alignment.centerRight,
              child: Text(_getFullDateTime(rev.createdAt),
                  style:
                  TextStyle(fontSize: 10, color: Colors.grey[400])),
            ),
          ],
        ),
      ),
    );
  }

  Widget _avatar(File? pic, double size, Color accent) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: accent.withOpacity(0.1),
        shape: BoxShape.circle,
        border: Border.all(color: accent.withOpacity(0.2), width: 1.2),
      ),
      child: ClipOval(
        child: pic != null
            ? Image.file(pic, fit: BoxFit.cover, width: size, height: size)
            : Icon(Icons.person_rounded, size: size * 0.55, color: accent),
      ),
    );
  }

  Widget _buildEmptyReviews() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.star_outline_rounded, size: 56, color: Colors.grey[300]),
          const SizedBox(height: 14),
          Text(
            _t('No reviews yet', 'ابھی کوئی جائزہ نہیں', 'Abhi koi review nahi'),
            style: TextStyle(
                fontSize: 15,
                color: Colors.grey[400],
                fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // DELETE DEAL
  // ════════════════════════════════════════════════════════════

  Future<void> _deleteDeal(Deal deal) async {
    final relatedReviews = _allReviews
        .where((r) =>
    r.fromPhone == deal.farmerPhone &&
        r.toPhone == deal.operatorPhone ||
        r.fromPhone == deal.operatorPhone && r.toPhone == deal.farmerPhone)
        .toList();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(_t('Delete Deal', 'سودا حذف کریں', 'Deal Hatao'),
            style: TextStyle(
                fontSize: 16,
                fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                _t('Are you sure?', 'کیا آپ یقین رکھتے ہیں؟',
                    'Kya aap sure hain?'),
                style: TextStyle(
                    fontSize: 14,
                    fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
            if (relatedReviews.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: _red.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10)),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, size: 16, color: _red),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                          _t(
                              '⚠️ This will also delete ${relatedReviews.length} review(s)!',
                              '⚠️ اس سے ${relatedReviews.length} جائزے بھی حذف ہو جائیں گے!',
                              '⚠️ Is se ${relatedReviews.length} reviews bhi delete ho jayenge!'),
                          style: TextStyle(fontSize: 12, color: _red)),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_t('Cancel', 'منسوخ', 'Cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: _red, foregroundColor: Colors.white),
            child: Text(_t('Delete', 'حذف', 'Delete')),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        _lastDeletedDeal = deal;
        _lastDeletedReviews = relatedReviews;

        for (final review in relatedReviews) {
          await database.deleteReview(review.id);
        }
        await database.deleteDeal(deal.id);
        await _load();
        dataSyncNotifier.notifyDataChanged(screenName: 'MyDealsScreen');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  _t('Deal deleted', 'سودا حذف ہو گیا', 'Deal delete ho gaya'),
                  style: TextStyle(
                      fontSize: 13,
                      fontFamily:
                      widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
              action: SnackBarAction(
                  label: _t('UNDO', 'واپس', 'UNDO'),
                  onPressed: _undoDelete,
                  textColor: _orange),
              duration: const Duration(seconds: 5),
              behavior: SnackBarBehavior.floating,
            ),
          );
          _undoTimer?.cancel();
          _undoTimer = Timer(const Duration(seconds: 5), () {
            if (mounted) {
              _lastDeletedDeal = null;
              _lastDeletedReviews = null;
            }
          });
        }
      } catch (e) {
        _showSnackBar(_t('Error deleting deal', 'خرابی', 'Error'), _red);
      }
    }
  }

  Future<void> _undoDelete() async {
    if (_lastDeletedDeal == null) return;
    try {
      await database.insertDeal(
        DealsCompanion(
          operatorPhone: Value(_lastDeletedDeal!.operatorPhone),
          farmerPhone: Value(_lastDeletedDeal!.farmerPhone),
          fasalInfoId: Value(_lastDeletedDeal!.fasalInfoId),
          status: Value(_lastDeletedDeal!.status),
          notes: Value(_lastDeletedDeal!.notes),
        ),
      );
      if (_lastDeletedReviews != null) {
        for (final review in _lastDeletedReviews!) {
          await database.insertReview(
            ReviewsCompanion(
              fromPhone: Value(review.fromPhone),
              toPhone: Value(review.toPhone),
              fromRole: Value(review.fromRole),
              rating: Value(review.rating),
              comment: Value(review.comment),
              createdAt: Value(review.createdAt),
            ),
          );
        }
      }
      await _load();
      dataSyncNotifier.notifyDataChanged(screenName: 'MyDealsScreen');
      _showSnackBar(
          _t('Deal restored!', 'سودا واپس آ گیا!', 'Deal wapas aa gaya!'),
          _green);
    } catch (e) {
      _showSnackBar(_t('Error restoring deal', 'خرابی', 'Error'), _red);
    } finally {
      _lastDeletedDeal = null;
      _lastDeletedReviews = null;
      _undoTimer?.cancel();
    }
  }

  // ════════════════════════════════════════════════════════════
  // GIVE / EDIT REVIEW DIALOG
  // ════════════════════════════════════════════════════════════

  void _showGiveReviewDialog(Deal deal) async {
    String comment = '';
    double rating = 5.0;
    bool isEditing = false;
    int? existingReviewId;

    final existingReview = _getFarmerReviewForOperator(deal.operatorPhone);
    if (existingReview != null) {
      isEditing = true;
      existingReviewId = existingReview.id;
      rating = existingReview.rating;
      comment = existingReview.comment;
    }

    final cropName = _getCropNameForDeal(deal.fasalInfoId);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final operatorName =
        _operatorNames[deal.operatorPhone] ?? _t('Operator', 'آپریٹر', 'Operator');
    final operatorPic = _operatorProfilePics[deal.operatorPhone];

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setS) => Directionality(
          textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: AlertDialog(
            backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                _avatar(operatorPic, 44, _green),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: _isUrdu
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEditing
                            ? _t('Edit Review', 'جائزہ ترمیم کریں',
                            'Review Tarmeem Karein')
                            : _t('Give Review', 'جائزہ دیں', 'Review Dein'),
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black,
                            fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null),
                      ),
                      Text(operatorName,
                          style: TextStyle(
                              fontSize: 13, color: Colors.grey[500])),
                    ],
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _cropTag(cropName, false),
                const SizedBox(height: 10),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(deal.operatorPhone.getDisplayPhone(),
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w500)),
                ),
                const SizedBox(height: 16),
                Text(_t('Rating', 'ریٹنگ', 'Rating'),
                    style: TextStyle(
                        fontSize: 14,
                        fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null)),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    5,
                        (i) => GestureDetector(
                      onTap: () => setS(() => rating = i + 1.0),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Icon(
                          i < rating
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: _amber,
                          size: 34,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  onChanged: (v) => comment = v,
                  maxLines: 3,
                  textAlign: _isUrdu ? TextAlign.right : TextAlign.left,
                  controller: TextEditingController(text: comment),
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: _t('Write your review...', 'اپنا جائزہ لکھیں...',
                        'Apna review likhein...'),
                    hintStyle:
                    TextStyle(fontSize: 12, color: Colors.grey[400]),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.withOpacity(0.3))),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(_t('Cancel', 'منسوخ', 'Cancel')),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context);
                  if (isEditing && existingReviewId != null) {
                    await database.updateReview(ReviewsCompanion(
                      id: Value(existingReviewId),
                      fromPhone: Value(widget.farmerPhone),
                      toPhone: Value(deal.operatorPhone),
                      fromRole: const Value('farmer'),
                      rating: Value(rating),
                      comment: Value(comment),
                      createdAt: Value(DateTime.now()),
                    ));
                  } else {
                    await database.insertReview(ReviewsCompanion(
                      fromPhone: Value(widget.farmerPhone),
                      toPhone: Value(deal.operatorPhone),
                      fromRole: const Value('farmer'),
                      rating: Value(rating),
                      comment: Value(comment),
                      createdAt: Value(DateTime.now()),
                    ));
                  }
                  await _load();
                  dataSyncNotifier.notifyDataChanged(screenName: 'MyDealsScreen');
                  _showSnackBar(
                    isEditing
                        ? _t('Review updated!', 'جائزہ اپ ڈیٹ!', 'Review updated!')
                        : _t('Review submitted!', 'جائزہ جمع!', 'Review submitted!'),
                    _green,
                  );
                },
                style: ElevatedButton.styleFrom(
                    backgroundColor: _green, foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                child: Text(_t('Submit', 'جمع', 'Submit')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // UPDATE DEAL STATUS
  // ════════════════════════════════════════════════════════════

  Future<void> _update(int id, String status) async {
    final deal = _deals.firstWhere((d) => d.id == id);
    await database.updateDeal(DealsCompanion(
      id: Value(deal.id),
      operatorPhone: Value(deal.operatorPhone),
      farmerPhone: Value(deal.farmerPhone),
      fasalInfoId: Value(deal.fasalInfoId),
      status: Value(status),
      notes: Value(deal.notes),
    ));
    await _load();
    dataSyncNotifier.notifyDataChanged(screenName: 'MyDealsScreen');
    _showSnackBar(
      status == 'accepted'
          ? _t('Deal accepted!', 'سودا قبول!', 'Deal qabool!')
          : _t('Deal rejected', 'سودا مسترد', 'Deal reject'),
      status == 'accepted' ? _green : _red,
    );
  }

  List<Deal> get _filteredByStatus =>
      _deals.where((d) => d.status == _tab).toList();

  String _parsePriceFromNotes(String notes) {
    final regex = RegExp(r'Price: Rs (\d+)');
    final match = regex.firstMatch(notes);
    if (match != null) return match.group(1)!;
    return '0';
  }

  // ════════════════════════════════════════════════════════════
  // BUILD
  // ════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filteredByStatus = _filteredByStatus;
    final dealsToShow = _searchQuery.isEmpty
        ? filteredByStatus
        : _filteredDeals.where((d) => d.status == _tab).toList();
    final operatorReviewsCount = _getReviewsFromOperatorsToFarmer().length;

    final bg = isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF6F3EE);

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: bg,
        body: Directionality(
          textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: Column(
            children: [
              // ── Search bar ───────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF2A2A2D) : Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2)),
                    ],
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      _searchQuery = value;
                      _filterDeals();
                    },
                    textAlign: _isUrdu ? TextAlign.right : TextAlign.left,
                    style: TextStyle(
                        fontSize: 14,
                        color: isDark ? Colors.white : Colors.black87),
                    decoration: InputDecoration(
                      hintText: _t(
                          'Search by operator name or phone...',
                          'آپریٹر کے نام یا فون سے تلاش کریں...',
                          'Operator ke naam ya phone se talash karein...'),
                      hintStyle:
                      TextStyle(fontSize: 13, color: Colors.grey[400],
                          fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null),
                      prefixIcon: Icon(Icons.search_rounded,
                          color: _orange, size: 22),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                        icon: Icon(Icons.clear_rounded,
                            color: Colors.grey[400], size: 20),
                        onPressed: () {
                          _searchController.clear();
                          _searchQuery = '';
                          _filterDeals();
                        },
                      )
                          : null,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 14),
                    ),
                  ),
                ),
              ),

              // ── Tab bar + reviews button ─────────────────
              Padding(
                padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: [
                    _buildTab(
                        'pending',
                        _t('Pending', 'زیر التواء', 'Pending'),
                        _deals.where((d) => d.status == 'pending').length,
                        isDark),
                    const SizedBox(width: 6),
                    _buildTab(
                        'accepted',
                        _t('Accepted', 'منظور', 'Accepted'),
                        _deals.where((d) => d.status == 'accepted').length,
                        isDark),
                    const SizedBox(width: 6),
                    _buildTab(
                        'rejected',
                        _t('Rejected', 'مسترد', 'Rejected'),
                        _deals.where((d) => d.status == 'rejected').length,
                        isDark),
                    const SizedBox(width: 6),
                    // Reviews button
                    GestureDetector(
                      onTap: _showOperatorReviewsForFarmer,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                              colors: [_green, _green.withOpacity(0.8)]),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                                color: _green.withOpacity(0.2),
                                blurRadius: 6,
                                offset: const Offset(0, 2)),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.star_rate_rounded,
                                size: 18, color: Colors.white),
                            if (operatorReviewsCount > 0) ...[
                              const SizedBox(height: 2),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 5, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.3),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text('$operatorReviewsCount',
                                    style: const TextStyle(
                                        fontSize: 9,
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Deal list ────────────────────────────────
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _load,
                  color: _orange,
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : dealsToShow.isEmpty
                      ? _buildEmptyState()
                      : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: dealsToShow.length,
                    itemBuilder: (context, index) =>
                        _buildDealCard(dealsToShow[index], isDark),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Empty state ───────────────────────────────────────────
  Widget _buildEmptyState() {
    final icon = _tab == 'pending'
        ? Icons.hourglass_empty_rounded
        : _tab == 'accepted'
        ? Icons.check_circle_outline_rounded
        : Icons.cancel_outlined;
    final label = _tab == 'pending'
        ? _t('No pending deals', 'کوئی زیر التواء سودا نہیں',
        'Koi pending deal nahi')
        : _tab == 'accepted'
        ? _t('No accepted deals', 'کوئی منظور شدہ سودا نہیں',
        'Koi accepted deal nahi')
        : _t('No rejected deals', 'کوئی مسترد شدہ سودا نہیں',
        'Koi rejected deal nahi');

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _orange.withOpacity(0.06),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 52, color: _orange.withOpacity(0.35)),
          ),
          const SizedBox(height: 16),
          Text(label,
              style: TextStyle(
                  fontSize: 15,
                  color: Colors.grey[500],
                  fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null)),
        ],
      ),
    );
  }

  // ─── Deal card ─────────────────────────────────────────────
  Widget _buildDealCard(Deal deal, bool isDark) {
    final statusColor = deal.status == 'accepted'
        ? _green
        : deal.status == 'rejected'
        ? _red
        : _orange;
    final allReviews = _getAllReviewsAboutOperator(deal.operatorPhone);
    final hasReviewed = _hasFarmerReviewedOperator(deal.operatorPhone);
    final farmerReview = _getFarmerReviewForOperator(deal.operatorPhone);
    final cropName = _getCropNameForDeal(deal.fasalInfoId);
    final isCropDeleted = cropName.contains('Deleted');
    final operatorName =
        _operatorNames[deal.operatorPhone] ?? _t('Operator', 'آپریٹر', 'Operator');
    final operatorPic = _operatorProfilePics[deal.operatorPhone];
    final price = _parsePriceFromNotes(deal.notes);

    return Dismissible(
      key: Key(deal.id.toString()),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: _red,
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.delete_rounded, color: Colors.white, size: 26),
            const SizedBox(height: 4),
            Text(_t('Delete', 'حذف', 'Delete'),
                style: const TextStyle(color: Colors.white, fontSize: 12)),
          ],
        ),
      ),
      confirmDismiss: (_) async {
        _deleteDeal(deal);
        return false;
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
                color: statusColor.withOpacity(0.08),
                blurRadius: 12,
                offset: const Offset(0, 3)),
          ],
          border: Border.all(color: statusColor.withOpacity(0.2), width: 1.2),
        ),
        child: Column(
          children: [
            // ── Colored top strip ────────────────────────
            Container(
              height: 4,
              decoration: BoxDecoration(
                color: statusColor,
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(20)),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Operator row ─────────────────────────
                  Row(
                    children: [
                      // Avatar
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: statusColor.withOpacity(0.25), width: 1.5),
                        ),
                        child: ClipOval(
                          child: operatorPic != null
                              ? Image.file(operatorPic,
                              fit: BoxFit.cover, width: 52, height: 52)
                              : Icon(Icons.person_rounded,
                              size: 28, color: statusColor),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Name + phone + time
                      Expanded(
                        child: Column(
                          crossAxisAlignment: _isUrdu
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          children: [
                            Text(operatorName,
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: isDark ? Colors.white : Colors.black,
                                    fontFamily:
                                    _isUrdu ? 'NotoNastaliqUrdu' : null)),
                            const SizedBox(height: 2),
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Row(
                                mainAxisAlignment: _isUrdu
                                    ? MainAxisAlignment.end
                                    : MainAxisAlignment.start,
                                children: [
                                  Icon(Icons.phone_rounded,
                                      size: 11, color: Colors.grey[400]),
                                  const SizedBox(width: 3),
                                  Text(deal.operatorPhone.getDisplayPhone(),
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[500])),
                                ],
                              ),
                            ),
                            Row(
                              mainAxisAlignment: _isUrdu
                                  ? MainAxisAlignment.end
                                  : MainAxisAlignment.start,
                              children: [
                                Icon(Icons.access_time_rounded,
                                    size: 11, color: Colors.grey[400]),
                                const SizedBox(width: 3),
                                Text(_formatDate(deal.createdAt),
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey[400])),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Status badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: statusColor.withOpacity(0.3), width: 1),
                        ),
                        child: Text(
                          deal.status == 'accepted'
                              ? _t('Accepted', 'منظور', 'Accepted')
                              : deal.status == 'rejected'
                              ? _t('Rejected', 'مسترد', 'Rejected')
                              : _t('Pending', 'زیر التواء', 'Pending'),
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: statusColor,
                              fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),
                  Divider(
                      height: 1, color: Colors.grey.withOpacity(0.1)),
                  const SizedBox(height: 10),

                  // ── Crop + Price tags ────────────────────
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment:
                    _isUrdu ? WrapAlignment.end : WrapAlignment.start,
                    children: [
                      _cropTag(cropName, isCropDeleted),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: _green.withOpacity(0.25), width: 1),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Rs ',
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: _green)),
                            Text(price,
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: _green)),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // Stars preview for accepted
                  if (deal.status == 'accepted' && allReviews.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: _isUrdu
                          ? MainAxisAlignment.end
                          : MainAxisAlignment.start,
                      children: [
                        _buildStars(
                            allReviews.fold(0.0, (s, r) => s + r.rating) /
                                allReviews.length,
                            size: 13),
                        const SizedBox(width: 6),
                        Text('(${allReviews.length})',
                            style: TextStyle(
                                fontSize: 11, color: Colors.grey[500])),
                      ],
                    ),
                  ],

                  // ── Action buttons ───────────────────────
                  if (deal.status == 'pending') ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _update(deal.id, 'rejected'),
                            icon: Icon(Icons.close_rounded,
                                size: 16, color: _red),
                            label: Text(
                                _t('Reject', 'مسترد', 'Reject'),
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: _red,
                                    fontFamily:
                                    _isUrdu ? 'NotoNastaliqUrdu' : null)),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: _red, width: 1.2),
                              padding:
                              const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _update(deal.id, 'accepted'),
                            icon: const Icon(Icons.check_rounded, size: 16),
                            label: Text(
                                _t('Accept', 'قبول', 'Accept'),
                                style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    fontFamily:
                                    _isUrdu ? 'NotoNastaliqUrdu' : null)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _green,
                              foregroundColor: Colors.white,
                              padding:
                              const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              elevation: 0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],

                  if (deal.status == 'accepted') ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                _showOperatorReviews(deal.operatorPhone),
                            icon: Icon(Icons.list_alt_rounded,
                                size: 15, color: const Color(0xFF1976D2)),
                            label: Text(
                                '${_t('Reviews', 'جائزے', 'Reviews')} (${allReviews.length})',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF1976D2),
                                    fontFamily:
                                    _isUrdu ? 'NotoNastaliqUrdu' : null)),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(
                                  color: Color(0xFF1976D2)),
                              padding:
                              const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: hasReviewed
                              ? OutlinedButton.icon(
                            onPressed: () =>
                                _showGiveReviewDialog(deal),
                            icon: Icon(Icons.edit_rounded,
                                size: 15, color: _amber),
                            label: Text(
                                _t('Edit', 'ترمیم', 'Edit'),
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: _amber,
                                    fontFamily: _isUrdu
                                        ? 'NotoNastaliqUrdu'
                                        : null)),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: _amber),
                              padding: const EdgeInsets.symmetric(
                                  vertical: 10),
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(12)),
                            ),
                          )
                              : ElevatedButton.icon(
                            onPressed: () =>
                                _showGiveReviewDialog(deal),
                            icon: const Icon(
                                Icons.star_rate_rounded,
                                size: 15),
                            label: Text(
                                _t('Give Review', 'جائزہ دیں',
                                    'Review Dein'),
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    fontFamily: _isUrdu
                                        ? 'NotoNastaliqUrdu'
                                        : null)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _amber,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  vertical: 10),
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(12)),
                              elevation: 0,
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Farmer's own review preview
                    if (hasReviewed &&
                        farmerReview != null &&
                        farmerReview.comment.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () => _showFarmerInfo(
                            widget.farmerPhone,
                            _getFarmerNameByPhone(widget.farmerPhone),
                            _getCropDetails(deal.fasalInfoId),
                            widget.profilePic),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: _amber.withOpacity(0.07),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: _amber.withOpacity(0.2), width: 1),
                          ),
                          child: Column(
                            crossAxisAlignment: _isUrdu
                                ? CrossAxisAlignment.end
                                : CrossAxisAlignment.start,
                            children: [
                              Text(farmerReview.comment,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: isDark
                                          ? Colors.white
                                          : Colors.black87,
                                      fontFamily: _isUrdu
                                          ? 'NotoNastaliqUrdu'
                                          : null)),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment: _isUrdu
                                    ? MainAxisAlignment.start
                                    : MainAxisAlignment.end,
                                children: [
                                  Icon(Icons.access_time_rounded,
                                      size: 10, color: Colors.grey[400]),
                                  const SizedBox(width: 3),
                                  Text(_formatDate(farmerReview.createdAt),
                                      style: TextStyle(
                                          fontSize: 10,
                                          color: Colors.grey[400])),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],

                  if (deal.status == 'rejected') ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: _red.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: _red.withOpacity(0.15), width: 1),
                      ),
                      child: Row(
                        children: _isUrdu
                            ? [
                          Expanded(
                            child: Text(
                                _t('This deal was rejected',
                                    'یہ سودا مسترد کر دیا گیا تھا',
                                    'Yeh deal reject kar di gayi thi'),
                                style: TextStyle(
                                    fontSize: 12,
                                    color: _red,
                                    fontFamily: 'NotoNastaliqUrdu'),
                                textAlign: TextAlign.right),
                          ),
                          const SizedBox(width: 8),
                          Icon(Icons.info_outline_rounded,
                              size: 14, color: _red),
                        ]
                            : [
                          Icon(Icons.info_outline_rounded,
                              size: 14, color: _red),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                                _t('This deal was rejected',
                                    'یہ سودا مسترد کر دیا گیا تھا',
                                    'Yeh deal reject kar di gayi thi'),
                                style: TextStyle(
                                    fontSize: 12, color: _red)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Tab button ────────────────────────────────────────────
  Widget _buildTab(
      String tabValue, String label, int count, bool isDark) {
    final isSelected = _tab == tabValue;
    final color = tabValue == 'accepted'
        ? _green
        : tabValue == 'rejected'
        ? _red
        : _orange;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = tabValue),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? color.withOpacity(0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? color : Colors.grey.withOpacity(0.25),
              width: 1.2,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isSelected ? color : Colors.grey[500],
                  fontWeight:
                  isSelected ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 12,
                  fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
                ),
              ),
              if (count > 0) ...[
                const SizedBox(height: 3),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: isSelected ? color : Colors.grey[400],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('$count',
                      style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}


// ============================================================
// DEAL DETAIL SCREEN
// ============================================================

class DealDetailScreen extends StatelessWidget {
  final dynamic deal;
  final bool isUrdu;
  final bool isRoman;

  const DealDetailScreen({
    super.key,
    required this.deal,
    required this.isUrdu,
    required this.isRoman,
  });

  String _t(String en, String ur, String roman) {
    if (isUrdu) return ur;
    if (isRoman) return roman;
    return en;
  }

  TextStyle _ts({
    double size = 14,
    FontWeight weight = FontWeight.normal,
    Color? color,
  }) =>
      TextStyle(
        fontSize: size,
        fontWeight: weight,
        color: color,
        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
        height: isUrdu ? 1.8 : 1.4,
      );

  Color get _statusColor {
    final s = (deal.status as String?) ?? '';
    if (s == 'accepted') return const Color(0xFF2D7A45);
    if (s == 'rejected') return const Color(0xFFCB3333);
    return const Color(0xFFD4870F);
  }

  String _statusText() {
    final s = (deal.status as String?) ?? '';
    if (s == 'accepted') return _t('Accepted', 'منظور', 'Manzoor');
    if (s == 'rejected') return _t('Rejected', 'مسترد', 'Mustard');
    return _t('Pending', 'زیر التواء', 'Zaer Iltawa');
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF2A2A2D) : Colors.white;
    const orange = Color(0xFFE87722);

    return Directionality(
      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor:
        isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF6F3EE),
        appBar: AppBar(
          backgroundColor: orange,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Text(
            _t('Deal Details', 'سودے کی تفصیل', 'Saude ki Tafseel'),
            style: _ts(size: 17, weight: FontWeight.w700, color: Colors.white),
          ),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                decoration: BoxDecoration(
                  color: _statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _statusColor.withOpacity(0.3)),
                ),
                child: Column(
                  children: [
                    Icon(
                      deal.status == 'accepted'
                          ? Icons.check_circle_rounded
                          : deal.status == 'rejected'
                          ? Icons.cancel_rounded
                          : Icons.hourglass_top_rounded,
                      color: _statusColor,
                      size: 36,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _statusText(),
                      style: _ts(size: 18, weight: FontWeight.w700, color: _statusColor),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _infoRow(
                      Icons.phone_rounded,
                      _t('Operator', 'آپریٹر', 'Operator'),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          (deal.operatorPhone as String).getDisplayPhone(),
                          textDirection: TextDirection.ltr,
                          style: _ts(
                            size: 14,
                            weight: FontWeight.w600,
                            color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                          ),
                        ),
                      ),
                      isDark,
                    ),
                    _divider(isDark),
                    _infoRow(
                      Icons.calendar_today_rounded,
                      _t('Date', 'تاریخ', 'Tarikh'),
                      Text(
                        _formatDateTime(deal.createdAt as DateTime),
                        style: _ts(
                          size: 14,
                          weight: FontWeight.w500,
                          color: isDark ? Colors.white70 : Colors.grey[700]!,
                        ),
                      ),
                      isDark,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, Widget valueWidget, bool isDark) {
    const orange = Color(0xFFE87722);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: orange),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment:
              isUrdu ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[500],
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                ),
                const SizedBox(height: 2),
                valueWidget,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider(bool isDark) => Divider(
    height: 1,
    thickness: 0.5,
    color: (isDark ? Colors.white : Colors.black).withOpacity(0.07),
  );
}

// ============================================================
// CROP DETAIL SCREEN
// ============================================================

class CropDetailScreen extends StatelessWidget {
  final dynamic crop;
  final bool isUrdu;
  final bool isRoman;

  const CropDetailScreen({
    super.key,
    required this.crop,
    required this.isUrdu,
    required this.isRoman,
  });

  String _t(String en, String ur, String roman) {
    if (isUrdu) return ur;
    if (isRoman) return roman;
    return en;
  }

  TextStyle _ts({
    double size = 14,
    FontWeight weight = FontWeight.normal,
    Color? color,
  }) =>
      TextStyle(
        fontSize: size,
        fontWeight: weight,
        color: color,
        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
        height: isUrdu ? 1.8 : 1.4,
      );

  String _getDisplayCrop(String englishCrop) {
    if (isUrdu) {
      switch (englishCrop) {
        case 'Wheat': return 'گندم';
        case 'Rice': return 'چاول';
        case 'Cotton': return 'کپاس';
        case 'Sugarcane': return 'گنا';
        case 'Corn': return 'مکئی';
        case 'Sunflower': return 'سورج مکھی';
        default: return englishCrop;
      }
    } else if (isRoman) {
      switch (englishCrop) {
        case 'Wheat': return 'Gandum';
        case 'Rice': return 'Chawal';
        case 'Cotton': return 'Kapas';
        case 'Sugarcane': return 'Ganna';
        case 'Corn': return 'Makai';
        case 'Sunflower': return 'Suraj Mukhi';
        default: return englishCrop;
      }
    }
    return englishCrop;
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF2A2A2D) : Colors.white;
    const green = Color(0xFF2D7A45);
    const orange = Color(0xFFE87722);

    return Directionality(
      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor:
        isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF6F3EE),
        appBar: AppBar(
          backgroundColor: green,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Text(
            _getDisplayCrop(crop.cropType as String),
            style: _ts(size: 17, weight: FontWeight.w700, color: Colors.white),
          ),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
                decoration: BoxDecoration(
                  color: green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: green.withOpacity(0.25)),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: green.withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.grass_rounded, color: green, size: 40),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _getDisplayCrop(crop.cropType as String),
                      style: _ts(size: 22, weight: FontWeight.w800, color: green),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _infoRow(
                      Icons.square_foot_rounded,
                      _t('Area', 'رقبہ', 'Raqba'),
                      Text(
                        '${(crop.acres as double).toStringAsFixed(1)} ${_t('acres', 'ایکڑ', 'acres')}',
                        style: _ts(
                          size: 14,
                          weight: FontWeight.w600,
                          color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                        ),
                      ),
                      isDark,
                      orange,
                    ),
                    _divider(isDark),
                    _infoRow(
                      Icons.location_on_rounded,
                      _t('Location', 'مقام', 'Maqam'),
                      Text(
                        crop.location as String,
                        style: _ts(
                          size: 14,
                          weight: FontWeight.w500,
                          color: isDark ? Colors.white70 : Colors.grey[700]!,
                        ),
                      ),
                      isDark,
                      orange,
                    ),
                    _divider(isDark),
                    _infoRow(
                      Icons.update_rounded,
                      _t('Last Updated', 'آخری اپ ڈیٹ', 'Aakhri Update'),
                      Text(
                        _formatDateTime(crop.updatedAt as DateTime),
                        style: _ts(
                          size: 14,
                          weight: FontWeight.w500,
                          color: isDark ? Colors.white70 : Colors.grey[700]!,
                        ),
                      ),
                      isDark,
                      orange,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(
      IconData icon, String label, Widget valueWidget, bool isDark, Color accent) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: accent.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: accent),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment:
              isUrdu ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[500],
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                ),
                const SizedBox(height: 2),
                valueWidget,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider(bool isDark) => Divider(
    height: 1,
    thickness: 0.5,
    color: (isDark ? Colors.white : Colors.black).withOpacity(0.07),
  );
}

// ============================================================
// FARMER PROFILE SCREEN
// ============================================================

class FarmerProfileScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final bool isRoman;
  final String farmerPhone;
  final String farmerName;
  final File? profilePic;
  final VoidCallback onLogout;
  final Function(String) onNameUpdated;
  final Function(File?) onProfilePicUpdated;

  const FarmerProfileScreen({
    super.key,
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.isRoman,
    required this.farmerPhone,
    required this.farmerName,
    this.profilePic,
    required this.onLogout,
    required this.onNameUpdated,
    required this.onProfilePicUpdated,
  });

  @override
  State<FarmerProfileScreen> createState() => _FarmerProfileScreenState();
}

class _FarmerProfileScreenState extends State<FarmerProfileScreen>
    with SingleTickerProviderStateMixin {
  String _selectedLang = 'en';
  String _name = '';
  String _address = '';
  File? _profilePic;
  bool _isUpdatingName = false;
  bool _isUpdatingAddress = false;

  int _totalCrops = 0;
  int _activeDeals = 0;
  int _totalReviews = 0;
  bool _isLoadingStats = true;

  // Chart data — built from real DB
  int _dealsAccepted = 0;
  int _dealsPending = 0;
  int _dealsRejected = 0;
  // Last 7 days activity counts (index 0 = 6 days ago, index 6 = today)
  List<int> _weekActivity = List.filled(7, 0);
  bool _isLoadingCharts = true;

  int? _touchedDonutIndex;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  static const Color _orange = Color(0xFFE87722);
  static const Color _green = Color(0xFF2D7A45);
  static const Color _red = Color(0xFFCB3333);
  static const Color _amber = Color(0xFFD4870F);
  static const Color _cardDark = Color(0xFF1C1C1E);
  static const Color _surfaceDark = Color(0xFF2A2A2D);

  @override
  void initState() {
    super.initState();
    _selectedLang = widget.selectedLang;
    _name = widget.farmerName;
    _profilePic = widget.profilePic;

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);

    languageNotifier.addListener(_onLangChange);
    dataSyncNotifier.addListener(_onDataSync);
    _loadData();
    _loadStats();
    _loadChartData();
    _animController.forward();
  }

  void _onLangChange() {
    if (mounted) setState(() => _selectedLang = languageNotifier.value);
  }

  void _onDataSync() {
    if (mounted) {
      _loadStats();
      _loadChartData();
      _loadProfilePic();
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    languageNotifier.removeListener(_onLangChange);
    dataSyncNotifier.removeListener(_onDataSync);
    super.dispose();
  }

  Future<void> _loadProfilePic() async {
    final pic = await ProfilePicManager.getProfilePic(widget.farmerPhone);
    if (mounted && pic != null) {
      setState(() => _profilePic = pic);
      widget.onProfilePicUpdated(pic);
    }
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _name = prefs.getString('name') ?? widget.farmerName;
        _address = prefs.getString('address') ?? '';
      });
    }
  }

  Future<void> _loadStats() async {
    if (!mounted) return;
    setState(() => _isLoadingStats = true);
    try {
      final crops = await database.getFasalInfoByFarmer(widget.farmerPhone);
      final deals = await database.getDealsByFarmer(widget.farmerPhone);
      final acceptedDeals = deals.where((d) => d.status == 'accepted').length;
      final reviews = await database.getReviewsByFarmer(widget.farmerPhone);
      if (mounted) {
        setState(() {
          _totalCrops = crops.length;
          _activeDeals = acceptedDeals;
          _totalReviews = reviews.length;
          _isLoadingStats = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingStats = false);
    }
  }

  Future<void> _loadChartData() async {
    if (!mounted) return;
    setState(() => _isLoadingCharts = true);
    try {
      final deals = await database.getDealsByFarmer(widget.farmerPhone);
      final crops = await database.getFasalInfoByFarmer(widget.farmerPhone);

      int accepted = 0, pending = 0, rejected = 0;
      for (final d in deals) {
        if (d.status == 'accepted') accepted++;
        else if (d.status == 'rejected') rejected++;
        else pending++;
      }

      // Build last-7-days activity from real deal + crop dates
      final List<int> week = List.filled(7, 0);
      final now = DateTime.now();

      for (final d in deals) {
        final diff = now.difference(d.createdAt).inDays;
        if (diff >= 0 && diff < 7) week[6 - diff]++;
      }
      for (final c in crops) {
        final diff = now.difference(c.updatedAt).inDays;
        if (diff >= 0 && diff < 7) week[6 - diff]++;
      }

      if (mounted) {
        setState(() {
          _dealsAccepted = accepted;
          _dealsPending = pending;
          _dealsRejected = rejected;
          _weekActivity = week;
          _isLoadingCharts = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingCharts = false);
    }
  }

  // ── Language helpers — original logic preserved ───────────
  String _t(String en, String ur, String roman) {
    if (widget.isUrdu) return ur;
    if (widget.isRoman) return roman;
    return en;
  }

  bool get isUrdu => widget.isUrdu;
  bool get isRoman => widget.isRoman;

  TextStyle _ts({
    double size = 14,
    FontWeight weight = FontWeight.normal,
    Color? color,
  }) =>
      TextStyle(
        fontSize: size,
        fontWeight: weight,
        color: color,
        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
        height: isUrdu ? 1.8 : 1.4,
      );

  String _getStatusText(String status) {
    if (status == 'accepted') return _t('Accepted', 'منظور', 'Manzoor');
    if (status == 'rejected') return _t('Rejected', 'مسترد', 'Mustard');
    return _t('Pending', 'زیر التواء', 'Zaer Iltawa');
  }

  String _getDisplayCrop(String englishCrop) {
    if (widget.isUrdu) {
      switch (englishCrop) {
        case 'Wheat': return 'گندم';
        case 'Rice': return 'چاول';
        case 'Cotton': return 'کپاس';
        case 'Sugarcane': return 'گنا';
        case 'Corn': return 'مکئی';
        case 'Sunflower': return 'سورج مکھی';
        default: return englishCrop;
      }
    } else if (widget.isRoman) {
      switch (englishCrop) {
        case 'Wheat': return 'Gandum';
        case 'Rice': return 'Chawal';
        case 'Cotton': return 'Kapas';
        case 'Sugarcane': return 'Ganna';
        case 'Corn': return 'Makai';
        case 'Sunflower': return 'Suraj Mukhi';
        default: return englishCrop;
      }
    }
    return englishCrop;
  }

  Future<void> _changeLang(String lang) async {
    await LanguageManager.changeLanguage(lang);
    setState(() => _selectedLang = lang);
  }

  Future<void> _pickProfilePic() async {
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          _t('Select Source', 'ماخذ منتخب کریں', 'Source Choose Karein'),
          style: _ts(size: 16, weight: FontWeight.w600),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(ctx, ImageSource.gallery),
            icon: const Icon(Icons.photo_library_rounded),
            label: Text(_t('Gallery', 'گیلری', 'Gallery'), style: _ts()),
          ),
          TextButton.icon(
            onPressed: () => Navigator.pop(ctx, ImageSource.camera),
            icon: const Icon(Icons.camera_alt_rounded),
            label: Text(_t('Camera', 'کیمرہ', 'Camera'), style: _ts()),
          ),
        ],
      ),
    );
    if (source != null) {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 70,
      );
      if (picked != null) {
        await ProfilePicManager.saveProfilePic(widget.farmerPhone, picked.path);
        if (mounted) {
          setState(() => _profilePic = File(picked.path));
          widget.onProfilePicUpdated(_profilePic);
        }
        _showSnackBar(
          _t('Profile photo updated!', 'تصویر اپ ڈیٹ ہو گئی!', 'Photo update ho gaya!'),
          _green,
        );
        dataSyncNotifier.notifyDataChanged(screenName: 'FarmerProfileScreen');
      }
    }
  }

  Future<void> _deleteProfilePic() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          _t('Remove Photo', 'تصویر ہٹائیں', 'Photo Hataein'),
          style: _ts(size: 16, weight: FontWeight.w600),
        ),
        content: Text(
          _t('Remove profile picture?', 'پروفائل تصویر ہٹائیں؟', 'Profile photo hataein?'),
          style: _ts(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(_t('No', 'نہیں', 'Nahi'), style: _ts()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(_t('Yes', 'ہاں', 'Haan'), style: _ts(color: _red)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ProfilePicManager.deleteProfilePic(widget.farmerPhone);
      if (mounted) {
        setState(() => _profilePic = null);
        widget.onProfilePicUpdated(null);
      }
      _showSnackBar(
        _t('Photo removed', 'تصویر ہٹا دی گئی', 'Photo hata di gai'),
        Colors.orange,
      );
      dataSyncNotifier.notifyDataChanged(screenName: 'FarmerProfileScreen');
    }
  }

  void _showSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: _ts(size: 13, color: Colors.white)),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _updateName() async {
    if (_name.trim().isEmpty) {
      _showSnackBar(
        _t('Name cannot be empty', 'نام خالی نہیں ہو سکتا', 'Naam khali nahi ho sakta'),
        _red,
      );
      return;
    }
    setState(() => _isUpdatingName = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('name', _name.trim());
      widget.onNameUpdated(_name.trim());
      dataSyncNotifier.notifyDataChanged(screenName: 'FarmerProfileScreen');
      _showSnackBar(
        _t('Name updated!', 'نام اپ ڈیٹ!', 'Naam update ho gaya!'),
        _green,
      );
    } finally {
      if (mounted) setState(() => _isUpdatingName = false);
    }
  }

  Future<void> _updateAddress() async {
    setState(() => _isUpdatingAddress = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('address', _address.trim());
      dataSyncNotifier.notifyDataChanged(screenName: 'FarmerProfileScreen');
      _showSnackBar(
        _t('Address updated!', 'پتہ اپ ڈیٹ!', 'Address update ho gaya!'),
        _green,
      );
    } finally {
      if (mounted) setState(() => _isUpdatingAddress = false);
    }
  }

  Future<void> _logoutWithConfirmation() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          _t('Logout', 'لاگ آؤٹ', 'Logout'),
          style: _ts(size: 16, weight: FontWeight.w600),
        ),
        content: Text(
          _t('Are you sure you want to logout?', 'کیا آپ لاگ آؤٹ کرنا چاہتے ہیں؟',
              'Kya aap logout karna chahte hain?'),
          style: _ts(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(_t('Cancel', 'منسوخ', 'Cancel'), style: _ts()),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(_t('Logout', 'لاگ آؤٹ', 'Logout'), style: _ts()),
          ),
        ],
      ),
    );
    if (confirm == true) widget.onLogout();
  }

  // ═══════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? _cardDark : const Color(0xFFF6F3EE);
    final cardBg = isDark ? _surfaceDark : Colors.white;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Directionality(
        textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: bg,
          body: FadeTransition(
            opacity: _fadeAnim,
            child: RefreshIndicator(
              onRefresh: () async {
                await _loadData();
                await _loadStats();
                await _loadChartData();
              },
              color: _orange,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // Profile Header
                  SliverToBoxAdapter(child: _buildProfileHeader(isDark)),

                  // Statistics
                  SliverToBoxAdapter(
                    child: _buildSection(
                      icon: Icons.bar_chart_rounded,
                      title: _t('Statistics', 'اعداد و شمار', 'Statistics'),
                      isDark: isDark,
                      cardBg: cardBg,
                      child: _isLoadingStats
                          ? _buildShimmerRow(3, 110)
                          : _buildStatsRow(isDark),
                    ),
                  ),

                  // Activity Charts (replaces Recent Activity)
                  SliverToBoxAdapter(
                    child: _buildSection(
                      icon: Icons.insights_rounded,
                      title: _t('Activity Overview', 'سرگرمیوں کا جائزہ', 'Sargarmiyon ka Jaiza'),
                      isDark: isDark,
                      cardBg: cardBg,
                      child: _isLoadingCharts
                          ? _buildShimmerBlock(280)
                          : _buildActivityCharts(isDark),
                    ),
                  ),

                  // Settings
                  SliverToBoxAdapter(
                    child: _buildSection(
                      icon: Icons.settings_rounded,
                      title: _t('Settings', 'ترتیبات', 'Settings'),
                      isDark: isDark,
                      cardBg: cardBg,
                      child: Column(
                        children: [
                          _buildSettingTile(
                            icon: Icons.language_rounded,
                            title: _t('Language', 'زبان', 'Zaban'),
                            isDark: isDark,
                            trailing: _buildLangDropdown(isDark),
                          ),
                          _buildDivider(isDark),
                          _buildSettingTile(
                            icon: isDark
                                ? Icons.wb_sunny_rounded
                                : Icons.nightlight_rounded,
                            title: isDark
                                ? _t('Light Mode', 'روشن موڈ', 'Light Mode')
                                : _t('Dark Mode', 'تاریک موڈ', 'Dark Mode'),
                            isDark: isDark,
                            trailing: Switch(
                              value: isDark,
                              onChanged: (_) => toggleTheme(),
                              activeColor: _orange,
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // About
                  SliverToBoxAdapter(
                    child: _buildSection(
                      icon: Icons.info_outline_rounded,
                      title: _t('About', 'معلومات', 'About'),
                      isDark: isDark,
                      cardBg: cardBg,
                      child: Column(
                        children: [
                          _buildAboutTile(Icons.agriculture_rounded, 'HarvestMate v1.0.0', isDark),
                          const SizedBox(height: 12),
                          _buildAboutTile(
                            Icons.school_rounded,
                            _t('Riphah International University Sahiwal',
                                'رفاہ انٹرنیشنل یونیورسٹی ساہیوال',
                                'Riphah International University Sahiwal'),
                            isDark,
                          ),
                          const SizedBox(height: 12),
                          _buildAboutTile(
                            Icons.people_rounded,
                            _t('Fatima Saleem & Maham Arshad', 'فاطمہ سلیم اور ماہم ارشد',
                                'Fatima Saleem & Maham Arshad'),
                            isDark,
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Logout
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                      child: _buildLogoutButton(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // PROFILE HEADER
  // ═══════════════════════════════════════════════════════════

  Widget _buildProfileHeader(bool isDark) {
    final nameCtrl = TextEditingController(text: _name);
    final addrCtrl = TextEditingController(text: _address);
    final textColor = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final hintColor = isDark ? Colors.grey[400] : Colors.grey[600];

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 52, 16, 0),
      decoration: BoxDecoration(
        color: _orange.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _orange.withOpacity(0.2), width: 0.5),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          children: [
            // Avatar + name row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar
                GestureDetector(
                  onTap: _pickProfilePic,
                  onLongPress: _profilePic != null ? _deleteProfilePic : null,
                  child: Stack(
                    children: [
                      Container(
                        width: 82,
                        height: 82,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: _orange, width: 2.5),
                          color: Colors.white.withOpacity(0.9),
                        ),
                        child: ClipOval(
                          child: _profilePic != null
                              ? Image.file(_profilePic!, fit: BoxFit.cover)
                              : Icon(Icons.person_rounded, size: 46, color: _orange),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: _orange, width: 1.5),
                          ),
                          child: Icon(Icons.camera_alt_rounded, size: 14, color: _orange),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),

                // Name + badge
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    isUrdu ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: _orange.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _orange.withOpacity(0.3), width: 0.8),
                        ),
                        child: Text(
                          _t('🌾 Farmer', '🌾 کسان', '🌾 Kisan'),
                          style: TextStyle(
                              fontSize: 11, color: _orange, fontWeight: FontWeight.w500),
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Name editable field
                      Row(
                        textDirection: TextDirection.ltr,
                        children: [
                          Expanded(
                            child: Theme(
                              data: Theme.of(context).copyWith(
                                splashColor: Colors.transparent,
                                highlightColor: Colors.transparent,
                                focusColor: Colors.transparent,
                                hoverColor: Colors.transparent,
                              ),
                              child: TextField(
                                controller: nameCtrl,
                                onChanged: (v) => _name = v,
                                textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: textColor,
                                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                  height: isUrdu ? 1.8 : 1.3,
                                ),
                                decoration: InputDecoration(
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                  hintText: _t('Your Name', 'آپ کا نام', 'Apka Naam'),
                                  hintStyle: TextStyle(
                                    fontSize: 14,
                                    color: hintColor,
                                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          _isUpdatingName
                              ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: _orange),
                          )
                              : GestureDetector(
                            onTap: _updateName,
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: _orange.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(Icons.check_rounded, size: 16, color: _orange),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),
            Divider(color: _orange.withOpacity(0.2), height: 1, thickness: 0.5),
            const SizedBox(height: 14),

            // Phone — always LTR, always shows +92
            Row(
              textDirection: TextDirection.ltr,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: _orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.phone_rounded, size: 14, color: _orange),
                ),
                const SizedBox(width: 10),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    widget.farmerPhone.getDisplayPhone(),
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontSize: 14,
                      color: textColor,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Address editable
            Row(
              textDirection: TextDirection.ltr,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: _orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.location_on_rounded, size: 14, color: _orange),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Theme(
                    data: Theme.of(context).copyWith(
                      splashColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      focusColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                    ),
                    child: TextField(
                      controller: addrCtrl,
                      onChanged: (v) => _address = v,
                      textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                      style: TextStyle(
                        fontSize: 13,
                        color: textColor,
                        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                        height: isUrdu ? 1.8 : 1.3,
                      ),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        hintText: _t('Your address', 'آپ کا پتہ', 'Apka pata'),
                        hintStyle: TextStyle(
                          fontSize: 12,
                          color: hintColor,
                          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                _isUpdatingAddress
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: _orange),
                )
                    : GestureDetector(
                  onTap: _updateAddress,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: _orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.save_rounded, size: 15, color: _orange),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // ACTIVITY CHARTS — real data, no dummy values
  // ═══════════════════════════════════════════════════════════

  Widget _buildActivityCharts(bool isDark) {
    final totalDeals = _dealsAccepted + _dealsPending + _dealsRejected;
    final axisColor = isDark ? Colors.white54 : Colors.grey[500]!;

    // Day labels based on language
    List<String> dayLabels;
    if (isUrdu) {
      dayLabels = ['پیر', 'منگل', 'بدھ', 'جمعرات', 'جمعہ', 'ہفتہ', 'اتوار'];
    } else if (isRoman) {
      dayLabels = ['Pir', 'Mangal', 'Budh', 'Jumerat', 'Juma', 'Hafta', 'Itwar'];
    } else {
      dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    }

    final maxY = (_weekActivity.isEmpty
        ? 1
        : _weekActivity.reduce((a, b) => a > b ? a : b) + 1)
        .toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Donut + Legend ─────────────────────────────────
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Donut chart
            SizedBox(
              width: 130,
              height: 130,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      pieTouchData: PieTouchData(
                        touchCallback: (event, response) {
                          setState(() {
                            _touchedDonutIndex =
                                response?.touchedSection?.touchedSectionIndex;
                          });
                        },
                      ),
                      sectionsSpace: 2,
                      centerSpaceRadius: 38,
                      sections: [
                        _donutSlice(_dealsAccepted.toDouble(), _green, 0, _touchedDonutIndex),
                        _donutSlice(_dealsPending.toDouble(), _amber, 1, _touchedDonutIndex),
                        _donutSlice(_dealsRejected.toDouble(), _red, 2, _touchedDonutIndex),
                      ],
                    ),
                  ),
                  // Center text
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$totalDeals',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                          height: 1.1,
                        ),
                      ),
                      Text(
                        _t('deals', 'سودے', 'saude'),
                        style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),

            // Legend
            Expanded(
              child: Column(
                crossAxisAlignment: isUrdu
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  _legendRow(
                      _green, _t('Accepted', 'منظور', 'Manzoor'), _dealsAccepted, isDark),
                  const SizedBox(height: 10),
                  _legendRow(
                      _amber, _t('Pending', 'زیر التواء', 'Zaer Iltawa'), _dealsPending, isDark),
                  const SizedBox(height: 10),
                  _legendRow(
                      _red, _t('Rejected', 'مسترد', 'Mustard'), _dealsRejected, isDark),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 22),

        // ── Section label ──────────────────────────────────
        Row(
          children: [
            Container(
              width: 3,
              height: 16,
              decoration: BoxDecoration(
                color: _orange,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _t('Last 7 Days Activity', 'گزشتہ 7 دن کی سرگرمی', 'Guzishta 7 Din ki Sargarmi'),
              style: _ts(
                size: 13,
                weight: FontWeight.w600,
                color: isDark ? Colors.white : const Color(0xFF1A1A1A),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // ── 7-day Bar Chart ────────────────────────────────
        SizedBox(
          height: 130,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: maxY,
              barTouchData: BarTouchData(
                enabled: true,
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, gi, rod, ri) => BarTooltipItem(
                    rod.toY.toInt().toString(),
                    const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ),
              titlesData: FlTitlesData(
                show: true,
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    getTitlesWidget: (value, _) {
                      final i = value.toInt();
                      if (i < 0 || i >= 7) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          dayLabels[i],
                          style: TextStyle(
                            fontSize: isUrdu ? 10 : 10,
                            color: axisColor,
                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 24,
                    interval: 1,
                    getTitlesWidget: (v, _) => Text(
                      v.toInt().toString(),
                      style: TextStyle(fontSize: 9, color: axisColor),
                    ),
                  ),
                ),
                topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) =>
                    FlLine(color: Colors.grey.withOpacity(0.1), strokeWidth: 1),
              ),
              borderData: FlBorderData(show: false),
              barGroups: List.generate(7, (i) {
                final count = _weekActivity[i].toDouble();
                return BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: count,
                      color: count > 0 ? _orange : Colors.grey.withOpacity(0.18),
                      width: 20,
                      borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(6)),
                      backDrawRodData: BackgroundBarChartRodData(
                        show: true,
                        toY: maxY,
                        color: Colors.grey.withOpacity(0.05),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ],
    );
  }

  PieChartSectionData _donutSlice(
      double value, Color color, int index, int? touched) {
    final isTouched = index == touched;
    return PieChartSectionData(
      value: value <= 0 ? 0.001 : value,
      color: value <= 0 ? color.withOpacity(0.15) : color,
      radius: isTouched ? 36 : 28,
      showTitle: false,
    );
  }

  Widget _legendRow(Color color, String label, int count, bool isDark) {
    return Row(
      mainAxisAlignment: isUrdu ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: [
        if (!isUrdu) ...[
          Container(
            width: 10,
            height: 10,
            decoration:
            BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
          ),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            style: _ts(size: 12, color: isDark ? Colors.white70 : Colors.grey[700]!),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '$count',
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700, color: color),
          ),
        ),
        if (isUrdu) ...[
          const SizedBox(width: 8),
          Container(
            width: 10,
            height: 10,
            decoration:
            BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
          ),
        ],
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════
  // STATS
  // ═══════════════════════════════════════════════════════════

  Widget _buildStatsRow(bool isDark) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            Icons.grass_rounded,
            _totalCrops.toString(),
            _t('Crops', 'فصلیں', 'Fasalein'),
            _green,
            isDark,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildStatCard(
            Icons.handshake_rounded,
            _activeDeals.toString(),
            _t('Deals', 'سودے', 'Saude'),
            _orange,
            isDark,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildStatCard(
            Icons.star_rounded,
            _totalReviews.toString(),
            _t('Reviews', 'جائزے', 'Reviews'),
            _amber,
            isDark,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
      IconData icon, String value, String label, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: isDark ? color.withOpacity(0.12) : color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2), width: 1),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(isDark ? 0.25 : 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : const Color(0xFF1A1A1A),
              height: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: _ts(size: 11, color: Colors.grey[500]!),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // SECTION WRAPPER
  // ═══════════════════════════════════════════════════════════

  Widget _buildSection({
    required IconData icon,
    required String title,
    required Widget child,
    required bool isDark,
    required Color cardBg,
  }) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _orange.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: _orange, size: 20),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: _ts(
                    size: 16,
                    weight: FontWeight.w700,
                    color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Divider(
              height: 1,
              thickness: 0.5,
              color: (isDark ? Colors.white : Colors.black).withOpacity(0.08),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: child,
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // SHIMMER PLACEHOLDERS
  // ═══════════════════════════════════════════════════════════

  Widget _buildShimmerRow(int count, double height) {
    return Row(
      children: List.generate(count, (i) => Expanded(
        child: Container(
          margin: EdgeInsets.only(right: i < count - 1 ? 10 : 0),
          height: height,
          decoration: BoxDecoration(
            color: Colors.grey.withOpacity(0.12),
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      )),
    );
  }

  Widget _buildShimmerBlock(double height) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // SETTINGS WIDGETS
  // ═══════════════════════════════════════════════════════════

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    required Widget trailing,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: _orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: _orange),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: _ts(
                size: 14,
                weight: FontWeight.w500,
                color: isDark ? Colors.white : const Color(0xFF1A1A1A),
              ),
            ),
          ),
          trailing,
        ],
      ),
    );
  }

  Widget _buildLangDropdown(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _orange.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _orange.withOpacity(0.25)),
      ),
      child: DropdownButton<String>(
        value: _selectedLang,
        underline: const SizedBox(),
        icon: const Icon(Icons.expand_more_rounded, color: _orange, size: 18),
        dropdownColor: isDark ? _surfaceDark : Colors.white,
        isDense: true,
        style: TextStyle(
          fontSize: 13,
          color: isDark ? Colors.white : const Color(0xFF1A1A1A),
        ),
        items: const [
          DropdownMenuItem(value: 'en', child: Text('English 🇬🇧')),
          DropdownMenuItem(value: 'ur', child: Text('اردو 🇵🇰')),
          DropdownMenuItem(value: 'roman', child: Text('Roman Urdu')),
        ],
        onChanged: (v) {
          if (v != null) _changeLang(v);
        },
      ),
    );
  }

  Widget _buildDivider(bool isDark) => Divider(
    height: 1,
    thickness: 0.5,
    color: (isDark ? Colors.white : Colors.black).withOpacity(0.07),
  );

  Widget _buildAboutTile(IconData icon, String text, bool isDark) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: _orange.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: _orange),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            text,
            style: _ts(size: 13, color: isDark ? Colors.white70 : Colors.grey[700]!),
          ),
        ),
      ],
    );
  }

  Widget _buildLogoutButton() {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: _logoutWithConfirmation,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 54,
          decoration: BoxDecoration(
            color: _red,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: _red.withOpacity(0.35),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.logout_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Text(
                _t('Logout', 'لاگ آؤٹ', 'Logout'),
                style: _ts(size: 15, weight: FontWeight.w700, color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}