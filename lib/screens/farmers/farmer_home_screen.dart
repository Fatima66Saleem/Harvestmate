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
// FARMER HOME SCREEN (FIXED - NO OVERFLOW, SCREEN NAMES IN APPBAR)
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

  @override
  void initState() {
    super.initState();
    _loadData();
    _loadProfilePic();
    languageNotifier.addListener(_onLangChange);
    dataSyncNotifier.addListener(_onDataSync);
    _fadeController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _fadeController, curve: Curves.easeIn));
    _fadeController.forward();
  }

  void _onLangChange() {
    if (mounted) setState(() => _selectedLang = languageNotifier.value);
  }

  void _onDataSync() {
    if (mounted) setState(() {});
  }

  Future<void> _loadProfilePic() async {
    final prefs = await SharedPreferences.getInstance();
    final picPath = prefs.getString('profile_pic');
    if (picPath != null && File(picPath).existsSync()) {
      if (mounted) setState(() => _profilePic = File(picPath));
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
    setState(() { _isLoading = true; _error = null; });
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
      if (mounted) setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  String _t(String en, String ur, String roman) {
    if (_selectedLang == 'ur') return ur;
    if (_selectedLang == 'roman') return roman;
    return en;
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
        title: Text(_t('Exit App', 'ایپ بند کریں', 'App band karein')),
        content: Text(_t('Are you sure?', 'کیا آپ یقین رکھتے ہیں؟', 'Kya aap sure hain?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_t('Cancel', 'منسوخ', 'Cancel'))),
          ElevatedButton(onPressed: () => SystemNavigator.pop(), style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white), child: Text(_t('Exit', 'بند کریں', 'Band Karein'))),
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
        content: Text(_t('Are you sure?', 'کیا آپ یقین رکھتے ہیں؟', 'Sure hain?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_t('Cancel', 'منسوخ', 'Cancel'))),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white), child: Text(_t('Logout', 'لاگ آؤٹ', 'Logout'))),
        ],
      ),
    );
    if (confirm == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('phone');
      await prefs.remove('role');
      await prefs.remove('name');
      if (mounted) {
        Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const RoleSelectionScreen()), (route) => false);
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
    ),
    OperatorsScreen(
      selectedLang: _selectedLang,
      t: _t,
      isUrdu: isUrdu,
      isRoman: isRoman,
      farmerPhone: _farmerPhone,
    ),
    MyDealsScreen(
      selectedLang: _selectedLang,
      t: _t,
      isUrdu: isUrdu,
      isRoman: isRoman,
      farmerPhone: _farmerPhone,
    ),
    FarmerProfileScreen(
      selectedLang: _selectedLang,
      t: _t,
      isUrdu: isUrdu,
      isRoman: isRoman,
      farmerPhone: _farmerPhone,
      farmerName: _farmerName,
      onLogout: _logout,
      onNameUpdated: (name) => setState(() => _farmerName = name),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);
    final navTitles = _getNavTitles();

    if (_isLoading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(_t('Loading...', 'لوڈ ہو رہا ہے...', 'Loading...')),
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
              Text(_t('Error loading data', 'ڈیٹا لوڈ کرنے میں خرابی', 'Error loading data')),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: _loadData, child: Text(_t('Retry', 'دوبارہ کوشش کریں', 'Retry'))),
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
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
              ),
            ),
            centerTitle: true,
            elevation: 0,
            backgroundColor: orange,
            foregroundColor: Colors.white,
            // Language Dropdown in AppBar - Right Side
            actions: [
              Container(
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: DropdownButton<String>(
                  value: _selectedLang,
                  underline: const SizedBox(),
                  icon: Icon(Icons.language, color: Colors.white, size: 20),
                  dropdownColor: isDark ? const Color(0xFF2A2A2A) : Colors.white,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.white,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'en', child: Text('EN 🇬🇧')),
                    DropdownMenuItem(value: 'ur', child: Text('اردو 🇵🇰')),
                    DropdownMenuItem(value: 'roman', child: Text('Roman 🇵🇰')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      languageNotifier.value = value;
                      setState(() => _selectedLang = value);
                    }
                  },
                ),
              ),
            ],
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
                    gradient: LinearGradient(colors: [orange, orange.withValues(alpha: 0.8)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                        backgroundImage: _profilePic != null ? FileImage(_profilePic!) : null,
                        child: _profilePic == null ? const Icon(Icons.person_rounded, size: 38, color: Colors.white) : null,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _farmerName,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '+92 $_farmerPhone',
                        style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.8)),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20)),
                        child: Text(
                          _t('Farmer', 'کسان', 'Kisan'),
                          style: const TextStyle(fontSize: 12, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: List.generate(5, (i) {
                      final icons = [Icons.home_outlined, Icons.grass_outlined, Icons.people_outline, Icons.handshake_outlined, Icons.person_outline];
                      final selIcons = [Icons.home_rounded, Icons.grass_rounded, Icons.people_rounded, Icons.handshake_rounded, Icons.person_rounded];
                      final isSelected = _currentIndex == i;
                      return ListTile(
                        leading: Icon(isSelected ? selIcons[i] : icons[i], color: isSelected ? orange : (isDark ? Colors.grey[400] : Colors.grey[600]), size: 24),
                        title: Text(
                          navTitles[i],
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                            color: isSelected ? orange : (isDark ? Colors.white : Colors.black),
                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                          ),
                        ),
                        selected: isSelected,
                        selectedTileColor: orange.withValues(alpha: 0.1),
                        onTap: () { _navigate(i); Navigator.pop(context); },
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      );
                    }),
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.agriculture_rounded, size: 14, color: Color(0xFFF57C00)),
                          const SizedBox(width: 6),
                          Text(
                            'HarvestMate 🌾',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: orange,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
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
              transitionBuilder: (child, animation) => FadeTransition(opacity: animation, child: child),
              child: KeyedSubtree(key: ValueKey(_currentIndex), child: _screens[_currentIndex]),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// FARMER DASHBOARD (SAME AS BEFORE - NO CHANGES NEEDED)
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

class _FarmerDashboardState extends State<FarmerDashboard> {
  int _activeCrops = 0;
  int _activeDeals = 0;
  int _totalReviews = 0;
  bool _isLoadingStats = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
    dataSyncNotifier.addListener(_onDataSync);
  }

  void _onDataSync() {
    if (mounted) _loadStats();
  }

  @override
  void dispose() {
    dataSyncNotifier.removeListener(_onDataSync);
    super.dispose();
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
          _activeCrops = crops.length;
          _activeDeals = acceptedDeals;
          _totalReviews = reviews.length;
          _isLoadingStats = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingStats = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: RefreshIndicator(
        onRefresh: _loadStats,
        color: orange,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _buildProfileCard(isDark, orange),
              const SizedBox(height: 20),
              _buildStatsSection(isDark, orange),
              const SizedBox(height: 20),
              _buildQuickActions(isDark, orange),
              const SizedBox(height: 20),
              _buildTipsSection(isDark),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileCard(bool isDark, Color orange) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [orange, orange.withValues(alpha: 0.85)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: orange.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
            ),
            child: ClipOval(
              child: widget.profilePic != null
                  ? Image.file(widget.profilePic!, fit: BoxFit.cover)
                  : Icon(Icons.person_rounded, size: 48, color: Colors.white),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.t('Welcome back!', 'خوش آمدید!', 'Khush Amdeed!'),
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.85),
                    fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.farmerName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.phone_rounded, size: 14, color: Colors.white.withValues(alpha: 0.85)),
                    const SizedBox(width: 6),
                    Text(
                      '+92 ${widget.farmerPhone}',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              widget.t('Farmer', 'کسان', 'Kisan'),
              style: const TextStyle(fontSize: 12, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsSection(bool isDark, Color orange) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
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
              Icon(Icons.analytics_rounded, color: orange, size: 22),
              const SizedBox(width: 10),
              Text(
                widget.t('Statistics', 'اعدادوشمار', 'Statistics'),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                  fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (_isLoadingStats)
            const Center(child: CircularProgressIndicator())
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatCard(
                  icon: Icons.grass_rounded,
                  value: _activeCrops.toString(),
                  label: widget.t('Crops', 'فصلیں', 'Fasalein'),
                  color: const Color(0xFF2E7D32),
                  isDark: isDark,
                  onTap: () => widget.onNavigate(1),
                ),
                _buildStatCard(
                  icon: Icons.handshake_rounded,
                  value: _activeDeals.toString(),
                  label: widget.t('Active Deals', 'فعال سودے', 'Active Saude'),
                  color: orange,
                  isDark: isDark,
                  onTap: () => widget.onNavigate(3),
                ),
                _buildStatCard(
                  icon: Icons.star_rounded,
                  value: _totalReviews.toString(),
                  label: widget.t('Reviews', 'جائزے', 'Reviews'),
                  color: const Color(0xFFF9A825),
                  isDark: isDark,
                  onTap: () => widget.onNavigate(2),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF8F9FA),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 10),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(fontSize: 11, color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(bool isDark, Color orange) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.t('Quick Actions', 'فوری اقدامات', 'Quick Actions'),
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF1A1A1A),
            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 14,
          children: [
            _buildActionCard(
              icon: Icons.grass_rounded,
              color: const Color(0xFF2E7D32),
              title: widget.t('My Crop', 'میری فصل', 'Meri Fasal'),
              subtitle: widget.t('Upload & edit', 'اپلوڈ اور ترمیم', 'Upload & edit'),
              isDark: isDark,
              onTap: () => widget.onNavigate(1),
            ),
            _buildActionCard(
              icon: Icons.people_rounded,
              color: const Color(0xFF1976D2),
              title: widget.t('Operators', 'آپریٹرز', 'Operators'),
              subtitle: widget.t('Find operators', 'آپریٹرز ڈھونڈیں', 'Operators dhundein'),
              isDark: isDark,
              onTap: () => widget.onNavigate(2),
            ),
            _buildActionCard(
              icon: Icons.handshake_rounded,
              color: const Color(0xFFF57C00),
              title: widget.t('My Deals', 'میرے سودے', 'Mere Saude'),
              subtitle: widget.t('View deals', 'سودے دیکھیں', 'Saude dekhein'),
              isDark: isDark,
              onTap: () => widget.onNavigate(3),
            ),
            _buildActionCard(
              icon: Icons.person_rounded,
              color: const Color(0xFF7B1FA2),
              title: widget.t('Profile', 'پروفائل', 'Profile'),
              subtitle: widget.t('My account', 'میرا اکاؤنٹ', 'Mera account'),
              isDark: isDark,
              onTap: () => widget.onNavigate(4),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: (MediaQuery.of(context).size.width - 60) / 2,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: color, size: 30),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                  fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[500],
                  fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTipsSection(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.t('Tips & Insights', 'نکات اور بصیرت', 'Tips aur Baseerat'),
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF1A1A1A),
            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
          ),
        ),
        const SizedBox(height: 14),
        _buildTipCard(
          icon: Icons.photo_camera,
          title: widget.t('Clear Photos', 'واضح تصاویر', 'Wazeh Tasaveer'),
          description: widget.t(
            'Upload clear crop photos for better matching',
            'بہتر میچنگ کے لیے واضح تصاویر اپلوڈ کریں',
            'Behtar matching ke liye wazeh photos upload karein',
          ),
          isDark: isDark,
        ),
        const SizedBox(height: 12),
        _buildTipCard(
          icon: Icons.star_rate,
          title: widget.t('Rate Operators', 'آپریٹرز کو ریٹ کریں', 'Operators Ko Rate Karein'),
          description: widget.t(
            'Rate operators after harvest for better service',
            'کٹائی کے بعد آپریٹر کو ریٹ کریں',
            'Katai ke baad operator ko rate karein',
          ),
          isDark: isDark,
        ),
        const SizedBox(height: 12),
        _buildTipCard(
          icon: Icons.notifications_active,
          title: widget.t('Stay Updated', 'اپ ڈیٹ رہیں', 'Update Rahein'),
          description: widget.t(
            'Enable notifications for new deals',
            'نئے سودوں کے لیے اطلاعات کو فعال کریں',
            'Naye saudon ke liye ittilaat ko faaal karein',
          ),
          isDark: isDark,
        ),
      ],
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
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2E7D32).withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF2E7D32).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: const Color(0xFF2E7D32), size: 24),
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
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                    fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[500],
                    height: 1.4,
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
}
// ============================================================
// FASAL STATUS SCREEN (COMPLETE - NO TITLE, TABS AT TOP)
// ============================================================
// ============================================================
// FASAL STATUS SCREEN (FIXED - No Overflow, No Orange Background)
// ============================================================

class FasalStatusScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final bool isRoman;
  final String farmerPhone;
  final String farmerName;

  const FasalStatusScreen({
    super.key,
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.isRoman,
    required this.farmerPhone,
    required this.farmerName,
  });

  @override
  State<FasalStatusScreen> createState() => _FasalStatusScreenState();
}

class _FasalStatusScreenState extends State<FasalStatusScreen>
    with TickerProviderStateMixin {
  // Data Variables
  List<File> _cropImages = [];
  double _readyPercent = 50;
  String _cropType = '';
  bool _isCustom = false;
  late TabController _tabController;

  // Controllers
  final _customCtrl = TextEditingController();
  final _acresCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  // State Variables
  bool _isSaving = false;
  bool _isLoading = false;
  List<FasalInfoData> _myFasals = [];
  FasalInfoData? _editingFasal;
  FasalInfoData? _lastDeletedCrop;
  Timer? _undoTimer;
  File? _profilePic;

  // Focus Nodes
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _acresFocus = FocusNode();
  final FocusNode _locationFocus = FocusNode();
  final FocusNode _notesFocus = FocusNode();

  // Animation
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  List<String> _getCropsList() {
    if (widget.isUrdu) {
      return ['گندم', 'چاول', 'کپاس', 'گنا', 'مکئی', 'سورج مکھی', 'دیگر'];
    } else if (widget.isRoman) {
      return ['Gandum', 'Chawal', 'Kapas', 'Ganna', 'Makai', 'Suraj Mukhi', 'Other'];
    }
    return ['Wheat', 'Rice', 'Cotton', 'Sugarcane', 'Corn', 'Sunflower', 'Other'];
  }

  String _getValidCropType() {
    final cropsList = _getCropsList();
    if (cropsList.contains(_cropType)) {
      return _cropType;
    }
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
      'گندم': 'Wheat', 'چاول': 'Rice', 'کپاس': 'Cotton', 'گنا': 'Sugarcane',
      'مکئی': 'Corn', 'سورج مکھی': 'Sunflower', 'دیگر': 'Other',
      'Gandum': 'Wheat', 'Chawal': 'Rice', 'Kapas': 'Cotton', 'Ganna': 'Sugarcane',
      'Makai': 'Corn', 'Suraj Mukhi': 'Sunflower', 'Other': 'Other',
    };
    return cropMap[displayCrop] ?? displayCrop;
  }

  String _getDisplayCrop(String englishCrop) {
    if (widget.isUrdu) {
      switch(englishCrop) {
        case 'Wheat': return 'گندم';
        case 'Rice': return 'چاول';
        case 'Cotton': return 'کپاس';
        case 'Sugarcane': return 'گنا';
        case 'Corn': return 'مکئی';
        case 'Sunflower': return 'سورج مکھی';
        default: return englishCrop;
      }
    } else if (widget.isRoman) {
      switch(englishCrop) {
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

  String _t(String en, String ur, String roman) {
    if (widget.isUrdu) return ur;
    if (widget.isRoman) return roman;
    return en;
  }

  Color _getReadyColor(double percent) {
    if (percent < 40) return Colors.red;
    if (percent < 70) return Colors.orange;
    return Colors.green;
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (widget.isUrdu) {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} سال پہلے';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} مہینے پہلے';
      if (diff.inDays > 0) return '$diff دن پہلے';
      if (diff.inHours > 0) return '${diff.inHours} گھنٹے پہلے';
      if (diff.inMinutes > 0) return '${diff.inMinutes} منٹ پہلے';
      return 'ابھی ابھی';
    } else if (widget.isRoman) {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} saal pehle';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} mahine pehle';
      if (diff.inDays > 0) return '$diff din pehle';
      if (diff.inHours > 0) return '${diff.inHours} ghante pehle';
      if (diff.inMinutes > 0) return '${diff.inMinutes} minute pehle';
      return 'abhi abhi';
    } else {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} years ago';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} months ago';
      if (diff.inDays > 0) return '$diff days ago';
      if (diff.inHours > 0) return '${diff.inHours} hours ago';
      if (diff.inMinutes > 0) return '${diff.inMinutes} minutes ago';
      return 'Just now';
    }
  }

  void _showSnackBar(String message, Color color, {int duration = 2}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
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
    final prefs = await SharedPreferences.getInstance();
    final picPath = prefs.getString('profile_pic');
    if (picPath != null && File(picPath).existsSync()) {
      if (mounted) setState(() => _profilePic = File(picPath));
    }
  }

  Future<void> _savePersonalInfo() async {
    if (_nameCtrl.text.trim().isEmpty) {
      _showSnackBar(_t('Name is required', 'نام ضروری ہے', 'Naam zaroori hai'), Colors.red);
      return;
    }
    setState(() => _isSaving = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('name', _nameCtrl.text.trim());
      await prefs.setString('address', _addressCtrl.text.trim());
      _showSnackBar(_t('Info saved!', 'معلومات محفوظ!', 'Info save!'), Colors.green);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickProfilePic() async {
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_t('Select Source', 'ماخذ منتخب کریں', 'Source Choose Karein'), style: TextStyle(fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
        actions: [
          TextButton.icon(onPressed: () => Navigator.pop(context, ImageSource.gallery), icon: const Icon(Icons.photo_library), label: Text(_t('Gallery', 'گیلری', 'Gallery'))),
          TextButton.icon(onPressed: () => Navigator.pop(context, ImageSource.camera), icon: const Icon(Icons.camera_alt), label: Text(_t('Camera', 'کیمرہ', 'Camera'))),
        ],
      ),
    );
    if (source != null) {
      final picked = await ImagePicker().pickImage(source: source, imageQuality: 70);
      if (picked != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('profile_pic', picked.path);
        if (mounted) setState(() => _profilePic = File(picked.path));
        _showSnackBar(_t('Profile updated!', 'تصویر اپ ڈیٹ!', 'Photo updated!'), Colors.green);
      }
    }
  }

  Future<void> _deleteProfilePic() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_t('Remove Photo', 'تصویر ہٹائیں', 'Photo Hataein'), style: TextStyle(fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
        content: Text(_t('Remove profile picture?', 'پروفائل تصویر ہٹائیں؟', 'Profile photo hataein?'), style: TextStyle(fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_t('No', 'نہیں', 'No'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(_t('Yes', 'ہاں', 'Yes'), style: const TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('profile_pic');
      if (mounted) setState(() => _profilePic = null);
      _showSnackBar(_t('Photo removed', 'تصویر ہٹا دی', 'Photo hata di'), Colors.orange);
    }
  }

  Future<void> _loadFasals() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final data = await database.getFasalInfoByFarmer(widget.farmerPhone);
      if (mounted) setState(() => _myFasals = data);
    } catch (e) {
      if (mounted) _showSnackBar('Error: $e', Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _onRefresh() async => _loadFasals();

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
          _cropImages = paths.map((p) => File(p.toString())).where((f) => f.existsSync()).toList();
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
      setState(() => _cropImages.addAll(pickedImages.map((img) => File(img.path))));
      _showSnackBar('${_cropImages.length}/5 ${_t('photos selected', 'تصاویر منتخب', 'photos selected')}', Colors.green, duration: 1);
    }
  }

  Future<void> _deleteFasalWithUndo(FasalInfoData fasal) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_t('Delete Crop', 'فصل حذف کریں', 'Fasal Hatao'), style: TextStyle(fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
        content: Text(_t('Are you sure?', 'کیا آپ یقین رکھتے ہیں؟', 'Kya aap sure hain?'), style: TextStyle(fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_t('Cancel', 'منسوخ', 'Cancel'))),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white), child: Text(_t('Delete', 'حذف', 'Delete'))),
        ],
      ),
    );

    if (confirm == true) {
      try {
        _lastDeletedCrop = fasal;
        await database.deleteFasalInfo(fasal.id);
        await _loadFasals();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_t('Crop deleted', 'فصل حذف ہو گئی', 'Fasal delete ho gayi'), style: TextStyle(fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
              action: SnackBarAction(label: _t('UNDO', 'واپس', 'UNDO'), onPressed: () => _undoDeleteCrop(), textColor: Colors.orange),
              duration: const Duration(seconds: 5),
              behavior: SnackBarBehavior.floating,
            ),
          );
          _undoTimer?.cancel();
          _undoTimer = Timer(const Duration(seconds: 5), () { if (mounted) _lastDeletedCrop = null; });
        }
      } catch (e) {
        if (mounted) _showSnackBar(_t('Error', 'خرابی', 'Error'), Colors.red);
      }
    }
  }

  Future<void> _undoDeleteCrop() async {
    if (_lastDeletedCrop == null) return;
    try {
      await database.insertFasalInfo(FasalInfoCompanion(
        farmerPhone: Value(_lastDeletedCrop!.farmerPhone),
        farmerName: Value(_lastDeletedCrop!.farmerName),
        cropType: Value(_lastDeletedCrop!.cropType),
        acres: Value(_lastDeletedCrop!.acres),
        readyPercent: Value(_lastDeletedCrop!.readyPercent),
        location: Value(_lastDeletedCrop!.location),
        photoPath: Value(_lastDeletedCrop!.photoPath),
        notes: Value(_lastDeletedCrop!.notes),
        isAvailable: const Value(true),
      ));
      await _loadFasals();
      if (mounted) _showSnackBar(_t('Crop restored!', 'فصل واپس آ گئی!', 'Fasal wapas aa gayi!'), Colors.green);
    } catch (e) {
      if (mounted) _showSnackBar(_t('Error', 'خرابی', 'Error'), Colors.red);
    } finally {
      _lastDeletedCrop = null;
      _undoTimer?.cancel();
    }
  }

  void _showCropDetails(FasalInfoData fasal) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final displayCrop = _getDisplayCrop(fasal.cropType);
    final readyColor = _getReadyColor(fasal.readyPercent);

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
      builder: (context) => Directionality(
        textDirection: widget.isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 50, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(3))),
              const SizedBox(height: 20),
              Text(displayCrop, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black, fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
              const SizedBox(height: 8),
              Text(_t('Crop Details', 'فصل کی تفصیلات', 'Fasal Ki Tafseelat'),
                  style: TextStyle(fontSize: 14, color: Colors.grey[500])),
              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF8F9FA),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF57C00).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.person_rounded, size: 18, color: Color(0xFFF57C00)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _t('Farmer Information', 'کسان کی معلومات', 'Kisan Ki Maloomat'),
                                style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                fasal.farmerName,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : Colors.black,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.phone_rounded, size: 16, color: Colors.grey),
                        const SizedBox(width: 8),
                        Text(
                          '+92 ${widget.farmerPhone}',
                          style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                    if (_addressCtrl.text.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(
                          children: [
                            const Icon(Icons.location_on_rounded, size: 16, color: Colors.grey),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _addressCtrl.text,
                                style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (photoPaths.isNotEmpty)
                SizedBox(
                  height: 150,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: photoPaths.length,
                    itemBuilder: (context, index) => Container(
                      margin: const EdgeInsets.only(right: 12),
                      width: 150,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 8)],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.file(File(photoPaths[index]), fit: BoxFit.cover),
                      ),
                    ),
                  ),
                ),

              _buildDetailCard(
                icon: Icons.crop_square_rounded,
                label: _t('Acres', 'ایکڑ', 'Acre'),
                value: fasal.acres.toStringAsFixed(1),
                isDark: isDark,
              ),
              _buildDetailCard(
                icon: Icons.location_on_rounded,
                label: _t('Location', 'مقام', 'Muqam'),
                value: fasal.location,
                isDark: isDark,
              ),
              _buildDetailCard(
                icon: Icons.percent_rounded,
                label: _t('Ready %', 'تیاری %', 'Tayari %'),
                value: '${fasal.readyPercent.toInt()}%',
                isDark: isDark,
                valueColor: readyColor,
              ),
              _buildDetailCard(
                icon: Icons.access_time_rounded,
                label: _t('Added', 'شامل', 'Shamil'),
                value: _formatDateTime(fasal.updatedAt),
                isDark: isDark,
              ),
              if (fasal.notes.isNotEmpty)
                _buildDetailCard(
                  icon: Icons.note_rounded,
                  label: _t('Notes', 'نوٹس', 'Notes'),
                  value: fasal.notes,
                  isDark: isDark,
                ),
              const SizedBox(height: 20),
              Container(
                height: 8,
                decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(4)),
                child: FractionallySizedBox(
                  widthFactor: fasal.readyPercent / 100,
                  child: Container(decoration: BoxDecoration(color: readyColor, borderRadius: BorderRadius.circular(4))),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: Text(_t('Close', 'بند کریں', 'Band Karein')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _startEdit(fasal);
                      },
                      icon: const Icon(Icons.edit_rounded, size: 18),
                      label: Text(_t('Edit', 'ترمیم', 'Edit')),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailCard({required IconData icon, required String label, required String value, required bool isDark, Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFF57C00).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: const Color(0xFFF57C00)),
          ),
          const SizedBox(width: 12),
          SizedBox(width: 80, child: Text(label, style: TextStyle(fontSize: 13, color: Colors.grey[500]))),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: valueColor ?? (isDark ? Colors.white : Colors.black),
                fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      _showSnackBar(_t('Save your name first', 'پہلے نام محفوظ کریں', 'Pehle naam save karein'), Colors.red);
      return;
    }
    if (_acresCtrl.text.trim().isEmpty) {
      _showSnackBar(_t('Acres required', 'ایکڑ ضروری ہے', 'Acre zaroori hai'), Colors.red);
      return;
    }
    if (_locationCtrl.text.trim().isEmpty) {
      _showSnackBar(_t('Location required', 'مقام ضروری ہے', 'Muqam zaroori hai'), Colors.red);
      return;
    }

    setState(() => _isSaving = true);
    try {
      String cropVal = _isCustom ? _customCtrl.text.trim() : _getEnglishCrop(_cropType);
      String? photoPathsJson = _cropImages.isNotEmpty ? jsonEncode(_cropImages.map((f) => f.path).toList()) : (_editingFasal?.photoPath ?? null);
      final now = DateTime.now();

      if (_editingFasal != null) {
        await database.updateFasalInfo(FasalInfoCompanion(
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
        ));
        setState(() => _editingFasal = null);
        _showSnackBar(_t('Crop updated!', 'فصل اپ ڈیٹ!', 'Fasal update!'), Colors.green);
      } else {
        await database.insertFasalInfo(FasalInfoCompanion(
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
        ));
        _showSnackBar(_t('Crop saved!', 'فصل محفوظ!', 'Fasal save!'), Colors.green);
      }
      await _loadFasals();
      _cancelEdit();
      _tabController.animateTo(1);
    } catch (e) {
      _showSnackBar('Error: $e', Colors.red);
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Widget _getCropThumbnail(FasalInfoData fasal) {
    if (fasal.photoPath != null && fasal.photoPath!.isNotEmpty) {
      try {
        final List<String> paths = List<String>.from(jsonDecode(fasal.photoPath!));
        if (paths.isNotEmpty && File(paths.first).existsSync()) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(File(paths.first), fit: BoxFit.cover, width: 55, height: 55),
          );
        }
      } catch (e) {
        if (File(fasal.photoPath!).existsSync()) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(File(fasal.photoPath!), fit: BoxFit.cover, width: 55, height: 55),
          );
        }
      }
    }
    return Icon(Icons.grass_rounded, color: const Color(0xFFF57C00), size: 28);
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
            Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: isDark ? Colors.white70 : Colors.grey[700], fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
            if (isRequired) const Text(' *', style: TextStyle(color: Colors.red)),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          focusNode: focusNode,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          onEditingComplete: onSubmitted,
          maxLines: maxLines,
          style: TextStyle(fontSize: 14, color: isDark ? Colors.white : Colors.black),
          textAlign: widget.isUrdu ? TextAlign.right : TextAlign.left,
          decoration: InputDecoration(
            hintText: label,
            hintStyle: TextStyle(fontSize: 13, color: Colors.grey[500]),
            prefixIcon: widget.isUrdu ? null : Icon(icon, size: 18, color: const Color(0xFFF57C00)),
            suffixIcon: widget.isUrdu ? Icon(icon, size: 18, color: const Color(0xFFF57C00)) : null,
            filled: true,
            fillColor: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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

    _animationController = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnimation = CurvedAnimation(parent: _animationController, curve: Curves.easeInOut);
    _animationController.forward();
  }

  @override
  void didUpdateWidget(covariant FasalStatusScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedLang != widget.selectedLang) {
      _updateCropTypeForLanguage();
      _loadFasals();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _animationController.dispose();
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
    final orange = const Color(0xFFF57C00);
    final cropsList = _getCropsList();
    final validCropType = _getValidCropType();

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _t('My Crop', 'میری فصل', 'Meri Fasal'),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
            ),
          ),
          centerTitle: true,
          elevation: 0,
          backgroundColor: Colors.transparent,
          foregroundColor: orange,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: TabBar(
              controller: _tabController,
              indicatorColor: orange,
              labelColor: orange,
              unselectedLabelColor: Colors.grey,
              labelStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 14,
              ),
              tabs: [
                Tab(text: _t('Add Crop', 'فصل شامل کریں', 'Fasal Shamil Karein')),
                Tab(text: _t('My Crops', 'میری فصلیں', 'Meri Fasalein')),
              ],
            ),
          ),
        ),
        body: Directionality(
          textDirection: widget.isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: TabBarView(
            controller: _tabController,
            children: [
              // Tab 1: Add/Edit Crop - Same as before
              RefreshIndicator(
                onRefresh: _onRefresh,
                color: orange,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_editingFasal != null)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.blue.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.edit_rounded, color: Colors.blue, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _t('Editing mode - Save to update', 'ترمیم موڈ - محفوظ کریں', 'Edit mode - Save karein'),
                                  style: const TextStyle(color: Colors.blue, fontSize: 12),
                                  textAlign: widget.isUrdu ? TextAlign.right : TextAlign.left,
                                ),
                              ),
                              TextButton(
                                onPressed: _cancelEdit,
                                child: Text(
                                  _t('Cancel', 'منسوخ', 'Cancel'),
                                  style: const TextStyle(color: Colors.red, fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Profile Card
                      Container(
                        margin: const EdgeInsets.only(bottom: 24),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8)],
                        ),
                        child: Column(
                          children: [
                            const SizedBox(height: 20),
                            Center(
                              child: Stack(
                                children: [
                                  GestureDetector(
                                    onTap: _pickProfilePic,
                                    onLongPress: _profilePic != null ? _deleteProfilePic : null,
                                    child: Container(
                                      width: 80, height: 80,
                                      decoration: BoxDecoration(
                                        color: orange.withValues(alpha: 0.1),
                                        shape: BoxShape.circle,
                                        border: Border.all(color: orange, width: 2),
                                      ),
                                      child: ClipOval(
                                        child: _profilePic != null
                                            ? Image.file(_profilePic!, fit: BoxFit.cover)
                                            : Icon(Icons.person_rounded, size: 45, color: orange),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    bottom: 0, right: 5,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: orange,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 2),
                                      ),
                                      child: const Icon(Icons.camera_alt_rounded, size: 14, color: Colors.white),
                                    ),
                                  ),
                                  if (_profilePic != null)
                                    Positioned(
                                      top: 0, right: 5,
                                      child: GestureDetector(
                                        onTap: _deleteProfilePic,
                                        child: Container(
                                          padding: const EdgeInsets.all(2),
                                          decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                                          child: const Icon(Icons.close_rounded, size: 12, color: Colors.white),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                children: [
                                  _buildTextField(
                                    controller: _nameCtrl,
                                    label: _t('Full Name', 'پورا نام', 'Pura Naam'),
                                    icon: Icons.person_rounded,
                                    isDark: isDark,
                                    isRequired: true,
                                    textInputAction: TextInputAction.next,
                                    focusNode: _nameFocus,
                                    onSubmitted: () => FocusScope.of(context).requestFocus(_acresFocus),
                                  ),
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    child: Row(
                                      children: [
                                        Icon(Icons.phone_rounded, size: 18, color: Colors.grey[500]),
                                        const SizedBox(width: 12),
                                        Text('+92 ${_phoneCtrl.text}', style: TextStyle(fontSize: 14, color: Colors.grey[600])),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  _buildTextField(
                                    controller: _addressCtrl,
                                    label: _t('Address', 'پتہ', 'Pata'),
                                    icon: Icons.location_on_rounded,
                                    isDark: isDark,
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: () => FocusScope.of(context).unfocus(),
                                  ),
                                  const SizedBox(height: 16),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: _savePersonalInfo,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: orange,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                      child: _isSaving
                                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                          : Text(_t('Save Information', 'معلومات محفوظ کریں', 'Info Save')),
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
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(color: orange.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                            child: Icon(Icons.grass_rounded, color: orange, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            _t('Crop Details', 'فصل کی تفصیلات', 'Fasal Ki Tafseelat'),
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Crop Photos
                      Container(
                        margin: const EdgeInsets.only(bottom: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _t('Crop Photos', 'فصل کی تصاویر', 'Fasal Ki Tasaveer'),
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: isDark ? Colors.white70 : Colors.grey[700]),
                            ),
                            const SizedBox(height: 8),
                            GestureDetector(
                              onTap: _pickMultipleImages,
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(vertical: 20),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: orange.withValues(alpha: 0.3), width: 1.5),
                                ),
                                child: Column(
                                  children: [
                                    Icon(Icons.add_photo_alternate_rounded, size: 40, color: orange.withValues(alpha: 0.6)),
                                    const SizedBox(height: 8),
                                    Text(
                                      _t('Tap to add photos (Max 5)', 'تصاویر شامل کریں (زیادہ سے زیادہ 5)', 'Tasaveer shamil karein (Max 5)'),
                                      style: TextStyle(color: Colors.grey[500], fontSize: 12),
                                    ),
                                    if (_cropImages.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 8),
                                        child: Text(
                                          '${_cropImages.length}/5 ${_t('selected', 'منتخب', 'selected')}',
                                          style: TextStyle(color: orange, fontWeight: FontWeight.w500),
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
                                        margin: const EdgeInsets.only(right: 12),
                                        width: 80, height: 80,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(12),
                                          image: DecorationImage(image: FileImage(_cropImages[index]), fit: BoxFit.cover),
                                        ),
                                      ),
                                      Positioned(
                                        top: 4, right: 4,
                                        child: GestureDetector(
                                          onTap: () => setState(() => _cropImages.removeAt(index)),
                                          child: Container(
                                            padding: const EdgeInsets.all(2),
                                            decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.6), shape: BoxShape.circle),
                                            child: const Icon(Icons.close_rounded, size: 14, color: Colors.white),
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
                      Container(
                        margin: const EdgeInsets.only(bottom: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  _t('Crop Type', 'فصل کی قسم', 'Fasal Ki Qisam'),
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: isDark ? Colors.white70 : Colors.grey[700]),
                                ),
                                const Text(' *', style: TextStyle(color: Colors.red)),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Container(
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: !_isCustom
                                  ? DropdownButtonFormField<String>(
                                value: validCropType,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                ),
                                dropdownColor: isDark ? const Color(0xFF2A2A2A) : Colors.white,
                                items: cropsList.map((c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c, style: TextStyle(fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                                )).toList(),
                                onChanged: (v) => setState(() {
                                  _cropType = v!;
                                  if (v == cropsList.last) _isCustom = true;
                                }),
                              )
                                  : TextField(
                                controller: _customCtrl,
                                textAlign: widget.isUrdu ? TextAlign.right : TextAlign.left,
                                decoration: InputDecoration(
                                  hintText: _t('Enter crop name', 'فصل کا نام', 'Fasal ka naam'),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                                  _t('Select from list', 'فہرست سے انتخاب کریں', 'List se intekhab karein'),
                                  style: TextStyle(color: orange),
                                ),
                              ),
                          ],
                        ),
                      ),

                      // Acres Field
                      _buildTextField(
                        controller: _acresCtrl,
                        label: _t('Acres', 'ایکڑ', 'Acre'),
                        icon: Icons.crop_square_rounded,
                        isDark: isDark,
                        isRequired: true,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        focusNode: _acresFocus,
                        onSubmitted: () => FocusScope.of(context).requestFocus(_locationFocus),
                      ),
                      const SizedBox(height: 20),

                      // Location Field
                      _buildTextField(
                        controller: _locationCtrl,
                        label: _t('Location', 'مقام', 'Muqam'),
                        icon: Icons.location_on_rounded,
                        isDark: isDark,
                        isRequired: true,
                        textInputAction: TextInputAction.next,
                        focusNode: _locationFocus,
                        onSubmitted: () => FocusScope.of(context).requestFocus(_notesFocus),
                      ),
                      const SizedBox(height: 20),

                      // Notes Field
                      _buildTextField(
                        controller: _notesCtrl,
                        label: _t('Notes (Optional)', 'نوٹس (اختیاری)', 'Notes (Optional)'),
                        icon: Icons.note_rounded,
                        isDark: isDark,
                        maxLines: 3,
                        textInputAction: TextInputAction.done,
                        focusNode: _notesFocus,
                        onSubmitted: () => FocusScope.of(context).unfocus(),
                      ),
                      const SizedBox(height: 20),

                      // Ready Percentage Slider
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: orange.withValues(alpha: 0.2)),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _t('Crop Ready %', 'فصل تیاری %', 'Fasal Tayyari %'),
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: _getReadyColor(_readyPercent).withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '${_readyPercent.toInt()}%',
                                    style: TextStyle(fontWeight: FontWeight.bold, color: _getReadyColor(_readyPercent)),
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
                              inactiveColor: _getReadyColor(_readyPercent).withValues(alpha: 0.2),
                              onChanged: (v) => setState(() => _readyPercent = v),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _t('Just Planted', 'ابھی لگائی', 'Abhi Lagai'),
                                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                ),
                                Text(
                                  _t('Ready to Harvest', 'کٹائی کے لیے تیار', 'Katai Kay Liye Tayar'),
                                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Save Button
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: _isSaving ? null : _save,
                          icon: _isSaving
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : Icon(_editingFasal != null ? Icons.update_rounded : Icons.save_rounded),
                          label: Text(
                            _editingFasal != null
                                ? _t('Update Crop', 'فصل اپ ڈیٹ کریں', 'Fasal Update Karein')
                                : _t('Save Crop', 'فصل محفوظ کریں', 'Fasal Save Karein'),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _editingFasal != null ? Colors.blue : orange,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),

              // Tab 2: My Crops List
              _isLoading && _myFasals.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : _myFasals.isEmpty
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.grass_outlined, size: 64, color: Colors.grey.withValues(alpha: 0.4)),
                    const SizedBox(height: 16),
                    Text(
                      _t('No crops yet', 'ابھی کوئی فصل نہیں', 'Abhi koi fasal nahi'),
                      style: TextStyle(color: Colors.grey[500], fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _t('Tap + to add your first crop', '+ پر ٹیپ کریں اپنی پہلی فصل شامل کرنے کے لیے', '+ par tap karein apni pehli fasal shamil karne ke liye'),
                      style: TextStyle(fontSize: 12, color: Colors.grey[400]),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () => _tabController.animateTo(0),
                      icon: const Icon(Icons.add_rounded),
                      label: Text(_t('Add Crop', 'فصل شامل کریں', 'Fasal Shamil Karein')),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: orange,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              )
                  : RefreshIndicator(
                onRefresh: _onRefresh,
                color: orange,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _myFasals.length,
                  itemBuilder: (context, index) {
                    final crop = _myFasals[index];
                    final displayCrop = _getDisplayCrop(crop.cropType);
                    final readyColor = _getReadyColor(crop.readyPercent);

                    return Dismissible(
                      key: Key(crop.id.toString()),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(18)),
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.delete_rounded, color: Colors.white, size: 24),
                            const SizedBox(height: 4),
                            Text(
                              _t('Delete', 'حذف', 'Delete'),
                              style: const TextStyle(color: Colors.white, fontSize: 11),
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
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8)],
                            border: Border.all(color: readyColor.withValues(alpha: 0.2), width: 1),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Container(
                                  width: 55, height: 55,
                                  decoration: BoxDecoration(color: orange.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                                  child: _getCropThumbnail(crop),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        displayCrop,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                          color: isDark ? Colors.white : Colors.black,
                                          fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${crop.acres.toStringAsFixed(1)} ${_t('acres', 'ایکڑ', 'acres')}',
                                        style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                      ),
                                      Row(
                                        children: [
                                          Icon(Icons.location_on_rounded, size: 10, color: Colors.grey[500]),
                                          const SizedBox(width: 2),
                                          Expanded(
                                            child: Text(
                                              crop.location,
                                              style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Row(
                                        children: [
                                          Icon(Icons.access_time_rounded, size: 10, color: Colors.grey[500]),
                                          const SizedBox(width: 2),
                                          Text(
                                            _formatDateTime(crop.updatedAt),
                                            style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: readyColor.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '${crop.readyPercent.toInt()}%',
                                    style: TextStyle(color: readyColor, fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.edit_rounded, color: Colors.blue, size: 20),
                                  onPressed: () => _startEdit(crop),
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
      ),
    );
  }
}
//operator

class OperatorsScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final bool isRoman;
  final String farmerPhone;

  const OperatorsScreen({
    super.key,
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.isRoman,
    required this.farmerPhone,
  });

  @override
  State<OperatorsScreen> createState() => _OperatorsScreenState();
}

class _OperatorsScreenState extends State<OperatorsScreen> {
  List<Map<String, dynamic>> _operators = [];
  List<FasalInfoData> _allFasals = [];
  List<Deal> _allDeals = [];
  List<Review> _allReviews = [];
  bool _isLoading = true;
  Map<String, String> _farmerNames = {};
  Map<String, FasalInfoData> _farmerCrops = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      _allDeals = await database.getAllDeals();
      _allFasals = await database.getAllFasalInfo();
      _allReviews = await database.getAllReviews();

      for (final fasal in _allFasals) {
        if (fasal.farmerPhone.isNotEmpty) {
          if (fasal.farmerName.isNotEmpty) {
            _farmerNames[fasal.farmerPhone] = fasal.farmerName;
          }
          if (!_farmerCrops.containsKey(fasal.farmerPhone)) {
            _farmerCrops[fasal.farmerPhone] = fasal;
          }
        }
      }

      for (final deal in _allDeals) {
        if (deal.farmerPhone.isNotEmpty && !_farmerNames.containsKey(deal.farmerPhone)) {
          _farmerNames[deal.farmerPhone] = _t('Farmer', 'کسان', 'Kisan');
        }
      }

      final allOperatorPhones = _allReviews
          .where((r) => r.fromRole == 'farmer')
          .map((r) => r.toPhone)
          .toSet();

      final List<Map<String, dynamic>> ops = [];

      for (final phone in allOperatorPhones) {
        final reviews = _allReviews
            .where((r) => r.toPhone == phone && r.fromRole == 'farmer')
            .toList();

        if (reviews.isEmpty) continue;

        double avg = reviews.fold(0.0, (s, r) => s + r.rating) / reviews.length;
        String operatorName = _getOperatorNameFromDeals(phone);
        final enrichedReviews = await _enrichReviewsWithInfo(reviews);

        ops.add({
          'phone': phone,
          'name': operatorName,
          'rating': avg,
          'reviewCount': reviews.length,
          'allReviews': enrichedReviews,
        });
      }

      ops.sort((a, b) => (b['rating'] as double).compareTo(a['rating'] as double));
      if (mounted) setState(() => _operators = ops);
    } catch (e) {
      if (mounted) _showSnackBar('Error: $e', Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _getOperatorNameFromDeals(String operatorPhone) {
    final deal = _allDeals.firstWhere(
          (d) => d.operatorPhone == operatorPhone,
      orElse: () => Deal(
        id: 0, operatorPhone: '', farmerPhone: '', fasalInfoId: 0,
        status: '', notes: '', createdAt: DateTime.now(),
      ),
    );
    if (deal.notes.isNotEmpty) {
      final regex = RegExp(r'Operator: (.+)');
      final match = regex.firstMatch(deal.notes);
      if (match != null) return match.group(1)!;
    }
    return _t('Operator', 'آپریٹر', 'Operator');
  }

  String _getFarmerNameByPhone(String phone) {
    if (_farmerNames.containsKey(phone) && _farmerNames[phone]!.isNotEmpty) {
      return _farmerNames[phone]!;
    }
    return _t('Farmer', 'کسان', 'Kisan');
  }

  FasalInfoData? _getFarmerCrop(String phone) {
    return _farmerCrops[phone];
  }

  String _getCropNameForDeal(String farmerPhone, String operatorPhone) {
    final deal = _allDeals.firstWhere(
          (d) => d.farmerPhone == farmerPhone && d.operatorPhone == operatorPhone,
      orElse: () => Deal(
        id: 0, operatorPhone: '', farmerPhone: '', fasalInfoId: 0,
        status: '', notes: '', createdAt: DateTime.now(),
      ),
    );

    if (deal.id != 0) {
      final fasal = _allFasals.firstWhere(
            (f) => f.id == deal.fasalInfoId,
        orElse: () => FasalInfoData(
          id: 0, farmerPhone: '', farmerName: '', cropType: _t('Deleted Crop', 'حذف شدہ فصل', 'Deleted Fasal'),
          acres: 0, readyPercent: 0, location: '',
          photoPath: null, notes: '', isAvailable: false, isDeleted: true,
          deletedAt: null, updatedAt: DateTime.now(),
        ),
      );
      if (fasal.isDeleted) {
        return '${_getDisplayCrop(fasal.cropType)} (${_t('Deleted', 'حذف شدہ', 'Deleted')})';
      }
      return _getDisplayCrop(fasal.cropType);
    }
    return _t('General', 'عام', 'General');
  }

  Future<List<Map<String, dynamic>>> _enrichReviewsWithInfo(List<Review> reviews) async {
    List<Map<String, dynamic>> enriched = [];
    for (final rev in reviews) {
      final farmerName = _getFarmerNameByPhone(rev.fromPhone);
      final farmerPhone = rev.fromPhone;
      final cropName = _getCropNameForDeal(rev.fromPhone, rev.toPhone);
      final farmerCrop = _getFarmerCrop(rev.fromPhone);

      final deal = _allDeals.firstWhere(
            (d) => d.farmerPhone == rev.fromPhone && d.operatorPhone == rev.toPhone,
        orElse: () => Deal(id: 0, operatorPhone: '', farmerPhone: '', fasalInfoId: 0, status: '', notes: '', createdAt: DateTime.now()),
      );

      bool isCropDeleted = false;
      if (deal.id != 0) {
        final fasal = _allFasals.firstWhere(
              (f) => f.id == deal.fasalInfoId,
          orElse: () => FasalInfoData(
            id: 0, farmerPhone: '', farmerName: '', cropType: '',
            acres: 0, readyPercent: 0, location: '',
            photoPath: null, notes: '', isAvailable: false, isDeleted: true,
            deletedAt: null, updatedAt: DateTime.now(),
          ),
        );
        isCropDeleted = fasal.isDeleted;
      }

      enriched.add({
        'review': rev,
        'farmerName': farmerName,
        'farmerPhone': farmerPhone,
        'cropName': cropName,
        'isCropDeleted': isCropDeleted,
        'date': rev.createdAt,
        'farmerCrop': farmerCrop,
      });
    }
    enriched.sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
    return enriched;
  }

  String _t(String en, String ur, String roman) {
    if (widget.isUrdu) return ur;
    if (widget.isRoman) return roman;
    return en;
  }

  String _getDisplayCrop(String englishCrop) {
    if (widget.isUrdu) {
      switch(englishCrop) {
        case 'Wheat': return 'گندم';
        case 'Rice': return 'چاول';
        case 'Cotton': return 'کپاس';
        case 'Sugarcane': return 'گنا';
        case 'Corn': return 'مکئی';
        case 'Sunflower': return 'سورج مکھی';
        default: return englishCrop;
      }
    } else if (widget.isRoman) {
      switch(englishCrop) {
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

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (widget.isUrdu) {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} سال';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} ماہ';
      if (diff.inDays > 0) return '$diff دن';
      if (diff.inHours > 0) return '${diff.inHours} گھنٹے';
      if (diff.inMinutes > 0) return '${diff.inMinutes} منٹ';
      return 'ابھی';
    } else if (widget.isRoman) {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} saal';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} mah';
      if (diff.inDays > 0) return '$diff din';
      if (diff.inHours > 0) return '${diff.inHours} ghante';
      if (diff.inMinutes > 0) return '${diff.inMinutes} mint';
      return 'abhi';
    } else {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()}y';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()}m';
      if (diff.inDays > 0) return '${diff.inDays}d';
      if (diff.inHours > 0) return '${diff.inHours}h';
      if (diff.inMinutes > 0) return '${diff.inMinutes}m';
      return 'Now';
    }
  }

  String _getFullDateTime(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$minute';
  }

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

  void _showSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showFarmerInfo(String farmerName, String farmerPhone, FasalInfoData? crop) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 50, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(3))),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  width: 55, height: 55,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF57C00).withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person_rounded, size: 30, color: Color(0xFFF57C00)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _t('Farmer Information', 'کسان کی معلومات', 'Kisan Ki Maloomat'),
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        farmerName,
                        style: TextStyle(
                          fontSize: 20,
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
            const SizedBox(height: 20),
            _infoRow(Icons.phone_rounded, _t('Phone', 'فون', 'Phone'), '+92 $farmerPhone', isDark),
            if (crop != null) ...[
              _infoRow(Icons.grass_rounded, _t('Crop', 'فصل', 'Fasal'), _getDisplayCrop(crop.cropType), isDark),
              _infoRow(Icons.crop_square_rounded, _t('Acres', 'ایکڑ', 'Acre'), crop.acres.toStringAsFixed(1), isDark),
              _infoRow(Icons.location_on_rounded, _t('Location', 'مقام', 'Muqam'), crop.location, isDark),
            ],
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF57C00),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                minimumSize: const Size(double.infinity, 44),
              ),
              child: Text(_t('Close', 'بند کریں', 'Band Karein')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFF57C00).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: const Color(0xFFF57C00)),
          ),
          const SizedBox(width: 12),
          SizedBox(width: 80, child: Text(label, style: TextStyle(fontSize: 13, color: Colors.grey[500]))),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: isDark ? Colors.white : Colors.black,
                fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAllReviews(String operatorPhone, List<Map<String, dynamic>> enrichedReviews, String operatorName) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    double avgRating = 0;
    if (enrichedReviews.isNotEmpty) {
      double sum = 0;
      for (var r in enrichedReviews) sum += (r['review'] as Review).rating;
      avgRating = sum / enrichedReviews.length;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, sc) => Directionality(
          textDirection: widget.isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                Container(margin: const EdgeInsets.only(top: 12), width: 50, height: 5,
                    decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(3))),
                const SizedBox(height: 20),
                Text(_t('Operator Reviews', 'آپریٹر کے جائزے', 'Operator Ke Reviews'),
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black,
                        fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                const SizedBox(height: 6),
                Text(operatorName, style: TextStyle(fontSize: 16, color: Colors.grey[600], fontWeight: FontWeight.w500)),
                if (avgRating > 0)
                  Padding(padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      ...List.generate(avgRating.floor(), (i) => const Icon(Icons.star, size: 20, color: Color(0xFFF9A825))),
                      if (avgRating % 1 > 0) const Icon(Icons.star_half, size: 20, color: Color(0xFFF9A825)),
                      const SizedBox(width: 10),
                      Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: Color(0xFFF9A825).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                        child: Text('${avgRating.toStringAsFixed(1)} (${enrichedReviews.length})',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFFF9A825))),
                      ),
                    ]),
                  ),
                const Divider(),
                Expanded(
                  child: enrichedReviews.isEmpty
                      ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.star_outline, size: 60, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(_t('No reviews yet', 'ابھی کوئی جائزہ نہیں', 'Abhi koi review nahi'),
                        style: TextStyle(fontSize: 16, color: Colors.grey[500], fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                  ]))
                      : ListView.builder(
                    controller: sc,
                    padding: const EdgeInsets.all(16),
                    itemCount: enrichedReviews.length,
                    itemBuilder: (context, index) {
                      final item = enrichedReviews[index];
                      final rev = item['review'] as Review;
                      final farmerName = item['farmerName'] as String;
                      final farmerPhone = item['farmerPhone'] as String;
                      final cropName = item['cropName'] as String;
                      final isCropDeleted = item['isCropDeleted'] as bool;
                      final reviewDate = item['date'] as DateTime;
                      final farmerCrop = item['farmerCrop'] as FasalInfoData?;

                      return GestureDetector(
                        onTap: () => _showFarmerInfo(farmerName, farmerPhone, farmerCrop),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF8F9FA),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(width: 48, height: 48,
                                      decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.12), shape: BoxShape.circle),
                                      child: Icon(Icons.person_rounded, size: 24, color: Colors.green[700])),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(farmerName,
                                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold,
                                                color: isDark ? Colors.white : Colors.black,
                                                fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                                        Text('+92 $farmerPhone',
                                            style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      _formatDate(reviewDate),
                                      style: TextStyle(fontSize: 11, color: Colors.grey[500], fontWeight: FontWeight.w500),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isCropDeleted ? Colors.red.withValues(alpha: 0.08) : Colors.green.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.grass_rounded, size: 14,
                                        color: isCropDeleted ? Colors.red.shade400 : Colors.green[600]),
                                    const SizedBox(width: 6),
                                    Text(cropName,
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500,
                                            color: isCropDeleted ? Colors.red.shade400 : Colors.green[700],
                                            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  ...List.generate(rev.rating.toInt(), (i) => const Icon(Icons.star, size: 16, color: Color(0xFFF9A825))),
                                  if (rev.rating % 1 > 0) const Icon(Icons.star_half, size: 16, color: Color(0xFFF9A825)),
                                  const SizedBox(width: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Color(0xFFF9A825).withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(_getRatingText(rev.rating),
                                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFF9A825),
                                            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                                  ),
                                ],
                              ),
                              if (rev.comment.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: isDark ? Colors.grey[800] : Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.format_quote_rounded, size: 16, color: Colors.grey[400]),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(rev.comment,
                                            style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic,
                                                color: isDark ? Colors.grey[300] : Colors.grey[700],
                                                fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Text(
                                _getFullDateTime(reviewDate),
                                style: TextStyle(fontSize: 9, color: Colors.grey[400]),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        body: Directionality(
          textDirection: widget.isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: RefreshIndicator(
            onRefresh: _load,
            color: orange,
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _operators.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.people_outline_rounded, size: 80, color: Colors.grey.withValues(alpha: 0.4)),
                  const SizedBox(height: 16),
                  Text(_t('No operators found', 'کوئی آپریٹر نہیں ملا', 'Koi operator nahi mila'),
                      style: TextStyle(fontSize: 16, color: Colors.grey[500], fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                  const SizedBox(height: 8),
                  Text(_t('Operators appear when farmers give reviews', 'آپریٹرز یہاں نظر آئیں گے جب کسان انہیں جائزے دیں گے', 'Operators yahan nazar aayein ge jab kisan unhen reviews dein ge'),
                      style: TextStyle(fontSize: 13, color: Colors.grey[400], fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                ],
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _operators.length,
              itemBuilder: (context, index) {
                final op = _operators[index];
                final phone = op['phone'] as String;
                final name = op['name'] as String;
                final rating = op['rating'] as double;
                final reviewCount = op['reviewCount'] as int;
                final allReviews = op['allReviews'] as List<Map<String, dynamic>>;

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 4))],
                    border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(width: 60, height: 60,
                                decoration: BoxDecoration(color: const Color(0xFF2E7D32).withValues(alpha: 0.12), shape: BoxShape.circle),
                                child: const Icon(Icons.agriculture_rounded, color: Color(0xFF2E7D32), size: 30)),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(name,
                                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold,
                                          color: isDark ? Colors.white : Colors.black,
                                          fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                                  Text('+92 $phone', style: TextStyle(fontSize: 13, color: Colors.grey[500])),
                                  const SizedBox(height: 6),
                                  GestureDetector(
                                    onTap: () => _showAllReviews(phone, allReviews, name),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(color: Color(0xFFF9A825).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          ...List.generate(rating.floor(), (i) => const Icon(Icons.star, size: 14, color: Color(0xFFF9A825))),
                                          if (rating % 1 > 0) const Icon(Icons.star_half, size: 14, color: Color(0xFFF9A825)),
                                          const SizedBox(width: 6),
                                          Text('${rating.toStringAsFixed(1)} ($reviewCount)',
                                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFF9A825))),
                                          const SizedBox(width: 4),
                                          Icon(Icons.chevron_right_rounded, size: 14, color: Color(0xFFF9A825)),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Divider(),
                        const SizedBox(height: 12),

                        if (allReviews.isNotEmpty) ...[
                          Text(_t('Recent Reviews', 'حالیہ جائزے', 'Haliya Reviews'),
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: isDark ? Colors.white70 : Colors.grey[700],
                                  fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                          const SizedBox(height: 10),
                          ...allReviews.take(2).map((item) {
                            final rev = item['review'] as Review;
                            final farmerName = item['farmerName'] as String;
                            final cropName = item['cropName'] as String;
                            final isCropDeleted = item['isCropDeleted'] as bool;
                            final reviewDate = item['date'] as DateTime;

                            return GestureDetector(
                              onTap: () {
                                final farmerPhone = item['farmerPhone'] as String;
                                final farmerCrop = item['farmerCrop'] as FasalInfoData?;
                                _showFarmerInfo(farmerName, farmerPhone, farmerCrop);
                              },
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF8F9FA),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(Icons.person_rounded, size: 14, color: Colors.grey[500]),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(farmerName,
                                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500,
                                                  color: isDark ? Colors.white70 : Colors.grey[700],
                                                  fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: Colors.grey.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            _formatDate(reviewDate),
                                            style: TextStyle(fontSize: 9, color: Colors.grey[500]),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Row(children: List.generate(rev.rating.toInt(), (i) => const Icon(Icons.star, size: 12, color: Color(0xFFF9A825)))),
                                        const SizedBox(width: 8),
                                        Text(cropName,
                                            style: TextStyle(fontSize: 11,
                                                color: isCropDeleted ? Colors.red.shade400 : Colors.green[700],
                                                fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                                        if (isCropDeleted)
                                          Padding(
                                            padding: const EdgeInsets.only(left: 4),
                                            child: Text(_t('Deleted', 'حذف', 'Deleted'),
                                                style: TextStyle(fontSize: 9, color: Colors.red.shade400)),
                                          ),
                                      ],
                                    ),
                                    if (rev.comment.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Text(rev.comment, maxLines: 1, overflow: TextOverflow.ellipsis,
                                          style: TextStyle(fontSize: 11, color: Colors.grey[500],
                                              fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                        const SizedBox(height: 12),

                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _showAllReviews(phone, allReviews, name),
                            icon: const Icon(Icons.list_alt_rounded, size: 18, color: Color(0xFF1976D2)),
                            label: Text('${_t('View All Reviews', 'تمام جائزے دیکھیں', 'Tamam Reviews Dekhein')} ($reviewCount)',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.blue[700],
                                    fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: Colors.blue[700]!),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                          ),
                        ),

                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Row(
                            children: [
                              Icon(Icons.info_outline_rounded, size: 12, color: Colors.grey[500]),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  _t('Tap on any review to see farmer details',
                                      'کسی بھی جائزے پر ٹیپ کریں کسان کی تفصیلات دیکھنے کے لیے',
                                      'Kisi bhi review par tap karein kisan ki tafseelat dekhne ke liye'),
                                  style: TextStyle(fontSize: 10, color: Colors.grey[500],
                                      fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
 // ddeal screen

class MyDealsScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final bool isRoman;
  final String farmerPhone;

  const MyDealsScreen({
    super.key,
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.isRoman,
    required this.farmerPhone,
  });

  @override
  State<MyDealsScreen> createState() => _MyDealsScreenState();
}

class _MyDealsScreenState extends State<MyDealsScreen> {
  List<Deal> _deals = [];
  List<Review> _allReviews = [];
  List<FasalInfoData> _allFasals = [];
  Map<String, String> _farmerNames = {};
  bool _isLoading = true;
  String _tab = 'pending';
  Deal? _lastDeletedDeal;
  List<Review>? _lastDeletedReviews;
  Timer? _undoTimer;

  @override
  void initState() {
    super.initState();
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
    super.dispose();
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

      if (mounted) {
        setState(() {
          _deals = data;
          _allReviews = reviews;
          _allFasals = fasals;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Error: ${e.toString()}', Colors.red);
        setState(() => _isLoading = false);
      }
    }
  }

  String _t(String en, String ur, String roman) {
    if (widget.isUrdu) return ur;
    if (widget.isRoman) return roman;
    return en;
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (widget.isUrdu) {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} سال';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} ماہ';
      if (diff.inDays > 0) return '$diff دن';
      if (diff.inHours > 0) return '${diff.inHours} گھنٹے';
      if (diff.inMinutes > 0) return '${diff.inMinutes} منٹ';
      return 'ابھی';
    } else if (widget.isRoman) {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} saal';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} mah';
      if (diff.inDays > 0) return '$diff din';
      if (diff.inHours > 0) return '${diff.inHours} ghante';
      if (diff.inMinutes > 0) return '${diff.inMinutes} mint';
      return 'abhi';
    } else {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()}y';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()}m';
      if (diff.inDays > 0) return '${diff.inDays}d';
      if (diff.inHours > 0) return '${diff.inHours}h';
      if (diff.inMinutes > 0) return '${diff.inMinutes}m';
      return 'Now';
    }
  }

  String _getFullDateTime(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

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
    if (_farmerNames.containsKey(phone) && _farmerNames[phone]!.isNotEmpty) {
      return _farmerNames[phone]!;
    }
    return _t('Farmer', 'کسان', 'Kisan');
  }

  String _getCropNameForDeal(int fasalInfoId) {
    final fasal = _allFasals.firstWhere(
          (f) => f.id == fasalInfoId,
      orElse: () => FasalInfoData(
        id: 0, farmerPhone: '', farmerName: '', cropType: _t('Deleted Crop', 'حذف شدہ فصل', 'Deleted Fasal'),
        acres: 0, readyPercent: 0, location: '',
        photoPath: null, notes: '', isAvailable: false, isDeleted: true,
        deletedAt: null, updatedAt: DateTime.now(),
      ),
    );
    if (fasal.isDeleted) {
      return '${_getDisplayCrop(fasal.cropType)} ${_t('(Deleted)', '(حذف شدہ)', '(Deleted)')}';
    }
    return _getDisplayCrop(fasal.cropType);
  }

  String _getDisplayCrop(String englishCrop) {
    if (widget.isUrdu) {
      switch(englishCrop) {
        case 'Wheat': return 'گندم';
        case 'Rice': return 'چاول';
        case 'Cotton': return 'کپاس';
        case 'Sugarcane': return 'گنا';
        case 'Corn': return 'مکئی';
        case 'Sunflower': return 'سورج مکھی';
        default: return englishCrop;
      }
    } else if (widget.isRoman) {
      switch(englishCrop) {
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

  FasalInfoData? _getCropDetails(int fasalInfoId) {
    try {
      return _allFasals.firstWhere((f) => f.id == fasalInfoId);
    } catch (e) {
      return null;
    }
  }

  bool _hasFarmerReviewedOperator(String operatorPhone) {
    return _allReviews.any((r) => r.fromPhone == widget.farmerPhone && r.toPhone == operatorPhone);
  }

  Review? _getFarmerReviewForOperator(String operatorPhone) {
    try {
      return _allReviews.firstWhere((r) => r.fromPhone == widget.farmerPhone && r.toPhone == operatorPhone);
    } catch (e) {
      return null;
    }
  }

  List<Review> _getAllReviewsAboutOperator(String operatorPhone) {
    return _allReviews.where((r) => r.toPhone == operatorPhone).toList();
  }

  List<Review> _getReviewsFromOperatorsToFarmer() {
    return _allReviews.where((r) => r.toPhone == widget.farmerPhone && r.fromRole == 'operator').toList();
  }

  void _showSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showFarmerInfo(String farmerPhone, String farmerName, int fasalInfoId) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final crop = _getCropDetails(fasalInfoId);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 50, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(3))),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  width: 55, height: 55,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF57C00).withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person_rounded, size: 30, color: Color(0xFFF57C00)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _t('Farmer Information', 'کسان کی معلومات', 'Kisan Ki Maloomat'),
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        farmerName,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black,
                          fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                        ),
                      ),
                      Text(
                        '+92 $farmerPhone',
                        style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 12),
            Text(
              _t('Crop Details', 'فصل کی تفصیلات', 'Fasal Ki Tafseelat'),
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black),
            ),
            const SizedBox(height: 12),
            _infoRow(Icons.grass_rounded, _t('Crop', 'فصل', 'Fasal'), crop?.cropType ?? _t('N/A', 'معلوم نہیں', 'N/A'), isDark),
            _infoRow(Icons.crop_square_rounded, _t('Acres', 'ایکڑ', 'Acre'), crop?.acres.toStringAsFixed(1) ?? _t('N/A', 'معلوم نہیں', 'N/A'), isDark),
            _infoRow(Icons.percent_rounded, _t('Ready %', 'تیاری %', 'Tayari %'), crop?.readyPercent.toInt().toString() ?? _t('N/A', 'معلوم نہیں', 'N/A'), isDark),
            _infoRow(Icons.location_on_rounded, _t('Location', 'مقام', 'Muqam'), crop?.location ?? _t('N/A', 'معلوم نہیں', 'N/A'), isDark),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF57C00),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                minimumSize: const Size(double.infinity, 44),
              ),
              child: Text(_t('Close', 'بند کریں', 'Band Karein')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFF57C00).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: const Color(0xFFF57C00)),
          ),
          const SizedBox(width: 12),
          SizedBox(width: 80, child: Text(label, style: TextStyle(fontSize: 13, color: Colors.grey[500]))),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: isDark ? Colors.white : Colors.black,
                fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showOperatorReviews(String operatorPhone) {
    final allReviews = _getAllReviewsAboutOperator(operatorPhone);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    double avgRating = allReviews.isEmpty ? 0 : allReviews.fold(0.0, (s, r) => s + r.rating) / allReviews.length;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, sc) => Directionality(
          textDirection: widget.isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                Container(margin: const EdgeInsets.only(top: 12), width: 50, height: 5,
                    decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(3))),
                const SizedBox(height: 20),
                Text(_t('Operator Reviews', 'آپریٹر کے جائزے', 'Operator Ke Reviews'),
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black,
                        fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                const SizedBox(height: 8),
                Text('+92 $operatorPhone', style: TextStyle(fontSize: 14, color: Colors.grey[500])),
                if (avgRating > 0)
                  Padding(padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      ...List.generate(avgRating.floor(), (i) => const Icon(Icons.star, size: 18, color: Color(0xFFF9A825))),
                      if (avgRating % 1 > 0) const Icon(Icons.star_half, size: 18, color: Color(0xFFF9A825)),
                      const SizedBox(width: 10),
                      Text('${avgRating.toStringAsFixed(1)} (${allReviews.length})',
                          style: TextStyle(fontSize: 13, color: Colors.grey[600])),
                    ]),
                  ),
                const Divider(),
                Expanded(
                  child: allReviews.isEmpty
                      ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.star_outline, size: 60, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(_t('No reviews yet', 'ابھی کوئی جائزہ نہیں', 'Abhi koi review nahi'),
                        style: TextStyle(fontSize: 16, color: Colors.grey[500], fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                  ]))
                      : ListView.builder(
                    controller: sc,
                    padding: const EdgeInsets.all(16),
                    itemCount: allReviews.length,
                    itemBuilder: (context, index) {
                      final rev = allReviews[index];
                      final farmerName = _getFarmerNameByPhone(rev.fromPhone);
                      final cropName = _getCropNameForDeal(
                        _deals.firstWhere(
                              (d) => d.operatorPhone == operatorPhone && d.farmerPhone == rev.fromPhone,
                          orElse: () => _deals.first,
                        ).fasalInfoId,
                      );
                      final isCropDeleted = cropName.contains('Deleted');
                      return GestureDetector(
                        onTap: () {
                          final deal = _deals.firstWhere(
                                (d) => d.operatorPhone == operatorPhone && d.farmerPhone == rev.fromPhone,
                            orElse: () => _deals.first,
                          );
                          _showFarmerInfo(rev.fromPhone, farmerName, deal.fasalInfoId);
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF8F9FA),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(width: 48, height: 48,
                                      decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.12), shape: BoxShape.circle),
                                      child: Icon(Icons.person_rounded, size: 24, color: Colors.green[700])),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(farmerName,
                                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold,
                                                color: isDark ? Colors.white : Colors.black,
                                                fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                                        Text('+92 ${rev.fromPhone}',
                                            style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(_formatDate(rev.createdAt),
                                        style: TextStyle(fontSize: 11, color: Colors.grey[500], fontWeight: FontWeight.w500)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isCropDeleted ? Colors.red.withValues(alpha: 0.08) : Colors.green.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.grass_rounded, size: 14,
                                        color: isCropDeleted ? Colors.red.shade400 : Colors.green[600]),
                                    const SizedBox(width: 6),
                                    Text(cropName,
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500,
                                            color: isCropDeleted ? Colors.red.shade400 : Colors.green[700],
                                            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  ...List.generate(rev.rating.toInt(), (i) => const Icon(Icons.star, size: 16, color: Color(0xFFF9A825))),
                                  if (rev.rating % 1 > 0) const Icon(Icons.star_half, size: 16, color: Color(0xFFF9A825)),
                                  const SizedBox(width: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Color(0xFFF9A825).withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(_getRatingText(rev.rating),
                                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFF9A825),
                                            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                                  ),
                                ],
                              ),
                              if (rev.comment.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: isDark ? Colors.grey[800] : Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.format_quote_rounded, size: 16, color: Colors.grey[400]),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(rev.comment,
                                            style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic,
                                                color: isDark ? Colors.grey[300] : Colors.grey[700],
                                                fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Text(_getFullDateTime(rev.createdAt),
                                  style: TextStyle(fontSize: 9, color: Colors.grey[400])),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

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
          textDirection: widget.isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                Container(margin: const EdgeInsets.only(top: 12), width: 50, height: 5,
                    decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(3))),
                const SizedBox(height: 20),
                Text(_t('Reviews from Operators', 'آپریٹرز کے جائزے', 'Operators Ke Reviews'),
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black,
                        fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                const Divider(),
                Expanded(
                  child: myReviews.isEmpty
                      ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.star_outline, size: 60, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(_t('No reviews yet', 'ابھی کوئی جائزہ نہیں', 'Abhi koi review nahi'),
                        style: TextStyle(fontSize: 16, color: Colors.grey[500], fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                  ]))
                      : ListView.builder(
                    controller: sc,
                    padding: const EdgeInsets.all(16),
                    itemCount: myReviews.length,
                    itemBuilder: (context, index) {
                      final rev = myReviews[index];
                      final cropName = _getCropNameForDeal(
                        _deals.firstWhere(
                              (d) => d.operatorPhone == rev.fromPhone,
                          orElse: () => _deals.first,
                        ).fasalInfoId,
                      );
                      final isCropDeleted = cropName.contains('Deleted');
                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF8F9FA),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(width: 48, height: 48,
                                    decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.12), shape: BoxShape.circle),
                                    child: const Icon(Icons.agriculture_rounded, size: 24, color: Colors.orange)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(_t('Operator', 'آپریٹر', 'Operator'),
                                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16,
                                              color: isDark ? Colors.white : Colors.black,
                                              fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                                      Text('+92 ${rev.fromPhone}',
                                          style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(_formatDate(rev.createdAt),
                                      style: TextStyle(fontSize: 11, color: Colors.grey[500], fontWeight: FontWeight.w500)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: isCropDeleted ? Colors.red.withValues(alpha: 0.08) : Colors.green.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.grass_rounded, size: 14,
                                      color: isCropDeleted ? Colors.red.shade400 : Colors.green[600]),
                                  const SizedBox(width: 6),
                                  Text(cropName,
                                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500,
                                          color: isCropDeleted ? Colors.red.shade400 : Colors.green[700],
                                          fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                ...List.generate(rev.rating.toInt(), (i) => const Icon(Icons.star, size: 16, color: Color(0xFFF9A825))),
                                if (rev.rating % 1 > 0) const Icon(Icons.star_half, size: 16, color: Color(0xFFF9A825)),
                                const SizedBox(width: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Color(0xFFF9A825).withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(_getRatingText(rev.rating),
                                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFF9A825),
                                          fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                                ),
                              ],
                            ),
                            if (rev.comment.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: isDark ? Colors.grey[800] : Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.format_quote_rounded, size: 16, color: Colors.grey[400]),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(rev.comment,
                                          style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic,
                                              color: isDark ? Colors.grey[300] : Colors.grey[700],
                                              fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Text(_getFullDateTime(rev.createdAt),
                                style: TextStyle(fontSize: 9, color: Colors.grey[400])),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _deleteDeal(Deal deal) async {
    final relatedReviews = _allReviews.where((r) =>
    r.fromPhone == deal.farmerPhone && r.toPhone == deal.operatorPhone ||
        r.fromPhone == deal.operatorPhone && r.toPhone == deal.farmerPhone
    ).toList();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_t('Delete Deal', 'سودا حذف کریں', 'Deal Hatao'),
            style: TextStyle(fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_t('Are you sure?', 'کیا آپ یقین رکھتے ہیں؟', 'Kya aap sure hain?'),
                style: TextStyle(fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
            if (relatedReviews.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, size: 16, color: Colors.red),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _t('⚠️ This will also delete ${relatedReviews.length} review(s)!',
                            '⚠️ اس سے ${relatedReviews.length} جائزے بھی حذف ہو جائیں گے!',
                            '⚠️ Is se ${relatedReviews.length} reviews bhi delete ho jayenge!'),
                        style: TextStyle(fontSize: 12, color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_t('Cancel', 'منسوخ', 'Cancel'))),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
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
              content: Text(_t('Deal deleted', 'سودا حذف ہو گیا', 'Deal delete ho gaya'),
                  style: TextStyle(fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
              action: SnackBarAction(
                label: _t('UNDO', 'واپس', 'UNDO'),
                onPressed: () => _undoDelete(),
                textColor: Colors.orange,
              ),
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
        _showSnackBar(_t('Error deleting deal', 'خرابی', 'Error'), Colors.red);
      }
    }
  }

  Future<void> _undoDelete() async {
    if (_lastDeletedDeal == null) return;
    try {
      await database.insertDeal(DealsCompanion(
        operatorPhone: Value(_lastDeletedDeal!.operatorPhone),
        farmerPhone: Value(_lastDeletedDeal!.farmerPhone),
        fasalInfoId: Value(_lastDeletedDeal!.fasalInfoId),
        status: Value(_lastDeletedDeal!.status),
        notes: Value(_lastDeletedDeal!.notes),
      ));

      if (_lastDeletedReviews != null) {
        for (final review in _lastDeletedReviews!) {
          await database.insertReview(ReviewsCompanion(
            fromPhone: Value(review.fromPhone),
            toPhone: Value(review.toPhone),
            fromRole: Value(review.fromRole),
            rating: Value(review.rating),
            comment: Value(review.comment),
            createdAt: Value(review.createdAt),
          ));
        }
      }

      await _load();
      dataSyncNotifier.notifyDataChanged(screenName: 'MyDealsScreen');
      _showSnackBar(_t('Deal restored!', 'سودا واپس آ گیا!', 'Deal wapas aa gaya!'), Colors.green);
    } catch (e) {
      _showSnackBar(_t('Error restoring deal', 'خرابی', 'Error'), Colors.red);
    } finally {
      _lastDeletedDeal = null;
      _lastDeletedReviews = null;
      _undoTimer?.cancel();
    }
  }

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

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setS) {
          return Directionality(
            textDirection: widget.isUrdu ? TextDirection.rtl : TextDirection.ltr,
            child: AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Text(
                isEditing ? _t('Edit Review', 'جائزہ ترمیم کریں', 'Review Tarmeem Karein') : _t('Give Review', 'جائزہ دیں', 'Review Dein'),
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.grass_rounded, size: 14, color: Colors.green[600]),
                      const SizedBox(width: 6),
                      Text(cropName, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.green[700],
                          fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  Text('+92 ${deal.operatorPhone}', style: const TextStyle(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 16),
                  Text(_t('Rating', 'ریٹنگ', 'Rating'),
                      style: TextStyle(fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                  Wrap(alignment: WrapAlignment.center, children: List.generate(5, (i) => IconButton(
                    icon: Icon(i < rating ? Icons.star : Icons.star_border, color: Colors.amber, size: 32),
                    onPressed: () => setS(() { rating = i + 1.0; }),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                  ))),
                  const SizedBox(height: 16),
                  TextField(
                    onChanged: (value) => comment = value,
                    maxLines: 3,
                    textAlign: widget.isUrdu ? TextAlign.right : TextAlign.left,
                    decoration: InputDecoration(
                      hintText: _t('Write your review...', 'اپنا جائزہ لکھیں...', 'Apna review likhein...'),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: Text(_t('Cancel', 'منسوخ', 'Cancel'))),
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
                    _showSnackBar(isEditing ? _t('Review updated!', 'جائزہ اپ ڈیٹ!', 'Review updated!') : _t('Review submitted!', 'جائزہ جمع!', 'Review submitted!'), Colors.green);
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                  child: Text(_t('Submit', 'جمع', 'Submit')),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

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
      status == 'accepted' ? _t('Deal accepted!', 'سودا قبول!', 'Deal qabool!') : _t('Deal rejected', 'سودا مسترد', 'Deal reject'),
      status == 'accepted' ? Colors.green : Colors.red,
    );
  }

  List<Deal> get _filtered => _deals.where((d) => d.status == _tab).toList();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);
    final filteredDeals = _filtered;
    final operatorReviewsCount = _getReviewsFromOperatorsToFarmer().length;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        body: Directionality(
          textDirection: widget.isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: Column(
            children: [
              // Tabs
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    _buildTab('pending', _t('Pending', 'زیر التواء', 'Pending'), orange),
                    const SizedBox(width: 8),
                    _buildTab('accepted', _t('Accepted', 'منظور', 'Accepted'), orange),
                    const SizedBox(width: 8),
                    _buildTab('rejected', _t('Rejected', 'مسترد', 'Rejected'), orange),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _showOperatorReviewsForFarmer,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [Colors.green.shade500, Colors.green.shade700]),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.star_rate_rounded, size: 14, color: Colors.white),
                            const SizedBox(width: 4),
                            Text(
                              operatorReviewsCount > 0
                                  ? '${_t('Reviews', 'جائزے', 'Reviews')} ($operatorReviewsCount)'
                                  : _t('Reviews', 'جائزے', 'Reviews'),
                              style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Deals List
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _load,
                  color: orange,
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : filteredDeals.isEmpty
                      ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _tab == 'pending'
                              ? Icons.hourglass_empty_rounded
                              : _tab == 'accepted'
                              ? Icons.check_circle_outline_rounded
                              : Icons.cancel_outlined,
                          size: 60,
                          color: Colors.grey.withValues(alpha: 0.4),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _tab == 'pending'
                              ? _t('No pending deals', 'کوئی زیر التواء سودا نہیں', 'Koi pending deal nahi')
                              : _tab == 'accepted'
                              ? _t('No accepted deals', 'کوئی منظور شدہ سودا نہیں', 'Koi accepted deal nahi')
                              : _t('No rejected deals', 'کوئی مسترد شدہ سودا نہیں', 'Koi rejected deal nahi'),
                          style: TextStyle(fontSize: 14, color: Colors.grey[500], fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null),
                        ),
                        const SizedBox(height: 16),
                        if (_tab == 'pending')
                          ElevatedButton.icon(
                            onPressed: () => _load(),
                            icon: const Icon(Icons.refresh, size: 16),
                            label: Text(_t('Refresh', 'ریفریش', 'Refresh')),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: orange,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                      ],
                    ),
                  )
                      : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: filteredDeals.length,
                    itemBuilder: (context, index) {
                      final deal = filteredDeals[index];
                      final statusColor = deal.status == 'accepted'
                          ? Colors.green
                          : deal.status == 'rejected'
                          ? Colors.red
                          : Colors.orange;
                      final allReviews = _getAllReviewsAboutOperator(deal.operatorPhone);
                      final hasReviewed = _hasFarmerReviewedOperator(deal.operatorPhone);
                      final farmerReview = _getFarmerReviewForOperator(deal.operatorPhone);
                      final cropName = _getCropNameForDeal(deal.fasalInfoId);
                      final isCropDeleted = cropName.contains('Deleted');

                      return Dismissible(
                        key: Key(deal.id.toString()),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(18)),
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.delete_rounded, color: Colors.white, size: 24),
                              const SizedBox(height: 4),
                              Text(_t('Delete', 'حذف', 'Delete'),
                                  style: const TextStyle(color: Colors.white, fontSize: 11)),
                            ],
                          ),
                        ),
                        confirmDismiss: (_) async {
                          _deleteDeal(deal);
                          return false;
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8)],
                            border: Border.all(color: statusColor.withValues(alpha: 0.25), width: 1.5),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Header
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: statusColor.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Icon(
                                        deal.status == 'accepted'
                                            ? Icons.check_circle_rounded
                                            : deal.status == 'rejected'
                                            ? Icons.cancel_rounded
                                            : Icons.pending_rounded,
                                        color: statusColor,
                                        size: 24,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            cropName,
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                              color: isDark ? Colors.white : Colors.black,
                                              fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '+92 ${deal.operatorPhone}',
                                            style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                                          ),
                                          Row(
                                            children: [
                                              Icon(Icons.access_time_rounded, size: 12, color: Colors.grey[500]),
                                              const SizedBox(width: 4),
                                              Text(
                                                _formatDate(deal.createdAt),
                                                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: statusColor.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        deal.status == 'accepted'
                                            ? _t('Accepted', 'منظور', 'Accepted')
                                            : deal.status == 'rejected'
                                            ? _t('Rejected', 'مسترد', 'Rejected')
                                            : _t('Pending', 'زیر التواء', 'Pending'),
                                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: statusColor),
                                      ),
                                    ),
                                  ],
                                ),
                                // Rating Preview for Accepted
                                if (deal.status == 'accepted' && allReviews.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 12),
                                    child: Row(
                                      children: [
                                        ...List.generate(
                                          5,
                                              (i) => Icon(
                                            i < (allReviews.fold(0.0, (s, r) => s + r.rating) / allReviews.length).floor()
                                                ? Icons.star
                                                : Icons.star_border,
                                            size: 12,
                                            color: const Color(0xFFF9A825),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          '(${allReviews.length})',
                                          style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                        ),
                                      ],
                                    ),
                                  ),
                                // PENDING: Accept/Reject Buttons
                                if (deal.status == 'pending') ...[
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: () => _update(deal.id, 'rejected'),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: Colors.red,
                                            side: const BorderSide(color: Colors.red, width: 1.5),
                                            padding: const EdgeInsets.symmetric(vertical: 12),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                          ),
                                          child: Text(_t('Reject', 'مسترد', 'Reject'),
                                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: ElevatedButton(
                                          onPressed: () => _update(deal.id, 'accepted'),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.green,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(vertical: 12),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                          ),
                                          child: Text(_t('Accept', 'قبول', 'Accept'),
                                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                // ACCEPTED: View Reviews + Give/Edit Review Buttons
                                if (deal.status == 'accepted') ...[
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: () => _showOperatorReviews(deal.operatorPhone),
                                          icon: Icon(Icons.list_alt_rounded, size: 16, color: Colors.blue[600]),
                                          label: Text(
                                            '${_t('View All', 'سب دیکھیں', 'Sab Dekhein')} (${allReviews.length})',
                                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.blue[600]),
                                          ),
                                          style: OutlinedButton.styleFrom(
                                            side: BorderSide(color: Colors.blue[600]!),
                                            padding: const EdgeInsets.symmetric(vertical: 12),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: hasReviewed
                                            ? OutlinedButton.icon(
                                          onPressed: () => _showGiveReviewDialog(deal),
                                          icon: Icon(Icons.edit_rounded, size: 16, color: Colors.amber[700]),
                                          label: Text(_t('Edit', 'ترمیم', 'Edit'),
                                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.amber[700])),
                                          style: OutlinedButton.styleFrom(
                                            side: BorderSide(color: Colors.amber[700]!),
                                            padding: const EdgeInsets.symmetric(vertical: 12),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                          ),
                                        )
                                            : ElevatedButton.icon(
                                          onPressed: () => _showGiveReviewDialog(deal),
                                          icon: const Icon(Icons.star_rate_rounded, size: 16),
                                          label: Text(_t('Give Review', 'جائزہ دیں', 'Review Dein'),
                                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.amber,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(vertical: 12),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  // Farmer's own review preview
                                  if (hasReviewed && farmerReview != null && farmerReview.comment.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    GestureDetector(
                                      onTap: () => _showFarmerInfo(widget.farmerPhone, _getFarmerNameByPhone(widget.farmerPhone), deal.fasalInfoId),
                                      child: Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: Colors.amber.withValues(alpha: 0.08),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              farmerReview.comment,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(fontSize: 13, color: isDark ? Colors.white : Colors.black87,
                                                  fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null),
                                            ),
                                            const SizedBox(height: 6),
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.end,
                                              children: [
                                                Icon(Icons.access_time_rounded, size: 10, color: Colors.grey[500]),
                                                const SizedBox(width: 4),
                                                Text(
                                                  _formatDate(farmerReview.createdAt),
                                                  style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                                // REJECTED: Info message
                                if (deal.status == 'rejected') ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.red.withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.info_outline_rounded, size: 14, color: Colors.red.shade400),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            _t('This deal was rejected', 'یہ سودا مسترد کر دیا گیا تھا', 'Yeh deal reject kar di gayi thi'),
                                            style: TextStyle(fontSize: 12, color: Colors.red.shade700,
                                                fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTab(String tabValue, String label, Color orange) {
    final isSelected = _tab == tabValue;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = tabValue),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? orange.withValues(alpha: 0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? orange : Colors.grey.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? orange : Colors.grey[600],
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              fontSize: 14,
              fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
            ),
          ),
        ),
      ),
    );
  }
}
// ============================================================
// FARMER PROFILE SCREEN (FIXED - with isRoman)
// ============================================================

class FarmerProfileScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final bool isRoman;
  final String farmerPhone;
  final String farmerName;
  final VoidCallback onLogout;
  final Function(String) onNameUpdated;

  const FarmerProfileScreen({
    super.key,
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.isRoman,
    required this.farmerPhone,
    required this.farmerName,
    required this.onLogout,
    required this.onNameUpdated,
  });

  @override
  State<FarmerProfileScreen> createState() => _FarmerProfileScreenState();
}

class _FarmerProfileScreenState extends State<FarmerProfileScreen> {
  String _selectedLang = 'en';
  String _name = '';
  String _address = '';
  File? _profilePic;
  bool _isUpdatingName = false;
  bool _isUpdatingAddress = false;

  // Stats
  int _totalCrops = 0;
  int _activeDeals = 0;
  int _totalReviews = 0;
  bool _isLoadingStats = true;

  // Recent Activities
  List<Map<String, dynamic>> _recentActivities = [];
  bool _isLoadingActivities = true;

  @override
  void initState() {
    super.initState();
    _selectedLang = widget.selectedLang;
    _name = widget.farmerName;
    languageNotifier.addListener(_onLangChange);
    _loadData();
    _loadStats();
    _loadRecentActivities();
  }

  void _onLangChange() {
    if (mounted) {
      setState(() {
        _selectedLang = languageNotifier.value;
      });
    }
  }

  @override
  void dispose() {
    languageNotifier.removeListener(_onLangChange);
    super.dispose();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final picPath = prefs.getString('profile_pic');
    if (mounted) {
      setState(() {
        _name = prefs.getString('name') ?? widget.farmerName;
        _address = prefs.getString('address') ?? '';
        if (picPath != null && File(picPath).existsSync()) {
          _profilePic = File(picPath);
        }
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

  Future<void> _loadRecentActivities() async {
    if (!mounted) return;
    setState(() => _isLoadingActivities = true);
    try {
      final crops = await database.getFasalInfoByFarmer(widget.farmerPhone);
      final deals = await database.getDealsByFarmer(widget.farmerPhone);

      List<Map<String, dynamic>> activities = [];

      for (final crop in crops.take(3)) {
        activities.add({
          'type': 'crop',
          'title': _getDisplayCrop(crop.cropType),
          'subtitle': '${crop.acres.toStringAsFixed(1)} ${_t('acres', 'ایکڑ', 'acres')}, ${crop.location}',
          'date': crop.updatedAt,
          'icon': Icons.grass_rounded,
          'color': const Color(0xFF2E7D32),
        });
      }

      for (final deal in deals.take(3)) {
        activities.add({
          'type': 'deal',
          'title': '${_t('Deal with', 'سودا کے ساتھ', 'Saude ke saath')} +92${deal.operatorPhone}',
          'subtitle': '${_t('Status', 'حالت', 'Haalat')}: ${_getStatusText(deal.status)}',
          'date': deal.createdAt,
          'icon': Icons.handshake_rounded,
          'color': deal.status == 'accepted'
              ? Colors.green
              : deal.status == 'rejected'
              ? Colors.red
              : Colors.orange,
        });
      }

      activities.sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
      _recentActivities = activities.take(5).toList();

      if (mounted) setState(() => _isLoadingActivities = false);
    } catch (e) {
      if (mounted) setState(() => _isLoadingActivities = false);
    }
  }

  String _t(String en, String ur, String roman) {
    if (widget.isUrdu) return ur;
    if (widget.isRoman) return roman;
    return en;
  }

  bool get isUrdu => widget.isUrdu;
  bool get isRoman => widget.isRoman;

  String _getStatusText(String status) {
    if (status == 'accepted') {
      return _t('Accepted', 'منظور', 'Accepted');
    } else if (status == 'rejected') {
      return _t('Rejected', 'مسترد', 'Rejected');
    } else {
      return _t('Pending', 'زیر التواء', 'Pending');
    }
  }

  String _getDisplayCrop(String englishCrop) {
    if (widget.isUrdu) {
      switch(englishCrop) {
        case 'Wheat': return 'گندم';
        case 'Rice': return 'چاول';
        case 'Cotton': return 'کپاس';
        case 'Sugarcane': return 'گنا';
        case 'Corn': return 'مکئی';
        case 'Sunflower': return 'سورج مکھی';
        default: return englishCrop;
      }
    } else if (widget.isRoman) {
      switch(englishCrop) {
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

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (widget.isUrdu) {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} سال پہلے';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} مہینے پہلے';
      if (diff.inDays > 0) return '$diff دن پہلے';
      if (diff.inHours > 0) return '${diff.inHours} گھنٹے پہلے';
      if (diff.inMinutes > 0) return '${diff.inMinutes} منٹ پہلے';
      return 'ابھی ابھی';
    } else if (widget.isRoman) {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} saal pehle';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} mahine pehle';
      if (diff.inDays > 0) return '$diff din pehle';
      if (diff.inHours > 0) return '${diff.inHours} ghante pehle';
      if (diff.inMinutes > 0) return '${diff.inMinutes} minute pehle';
      return 'abhi abhi';
    } else {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()}y ago';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()}m ago';
      if (diff.inDays > 0) return '${diff.inDays}d ago';
      if (diff.inHours > 0) return '${diff.inHours}h ago';
      if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
      return 'Just now';
    }
  }

  Future<void> _changeLang(String lang) async {
    await LanguageManager.changeLanguage(lang);
    setState(() => _selectedLang = lang);
  }

  Future<void> _pickProfilePic() async {
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_t('Select Source', 'ماخذ منتخب کریں', 'Source Choose Karein'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(context, ImageSource.gallery),
            icon: const Icon(Icons.photo_library),
            label: Text(_t('Gallery', 'گیلری', 'Gallery')),
          ),
          TextButton.icon(
            onPressed: () => Navigator.pop(context, ImageSource.camera),
            icon: const Icon(Icons.camera_alt),
            label: Text(_t('Camera', 'کیمرہ', 'Camera')),
          ),
        ],
      ),
    );
    if (source != null) {
      final picked = await ImagePicker().pickImage(source: source, imageQuality: 70);
      if (picked != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('profile_pic', picked.path);
        if (mounted) setState(() => _profilePic = File(picked.path));
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_t('Profile photo updated!', 'تصویر اپ ڈیٹ!', 'Photo update!'),
              style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
        dataSyncNotifier.notifyDataChanged(screenName: 'FarmerProfileScreen');
      }
    }
  }

  Future<void> _deleteProfilePic() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_t('Remove Photo', 'تصویر ہٹائیں', 'Photo Hataein'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
        content: Text(_t('Remove profile picture?', 'پروفائل تصویر ہٹائیں؟', 'Profile photo hataein?'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_t('No', 'نہیں', 'No'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(_t('Yes', 'ہاں', 'Yes'), style: const TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('profile_pic');
      if (mounted) setState(() => _profilePic = null);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_t('Photo removed', 'تصویر ہٹا دی', 'Photo hata di'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
        backgroundColor: Colors.orange,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
      dataSyncNotifier.notifyDataChanged(screenName: 'FarmerProfileScreen');
    }
  }

  Future<void> _updateName() async {
    if (_name.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_t('Name cannot be empty', 'نام خالی نہیں ہو سکتا', 'Naam khali nahi ho sakta'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
      return;
    }

    setState(() => _isUpdatingName = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('name', _name.trim());
      widget.onNameUpdated(_name.trim());
      dataSyncNotifier.notifyDataChanged(screenName: 'FarmerProfileScreen');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_t('Name updated!', 'نام اپ ڈیٹ!', 'Name updated!'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_t('Address updated!', 'پتہ اپ ڈیٹ!', 'Address updated!'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
    } finally {
      if (mounted) setState(() => _isUpdatingAddress = false);
    }
  }

  Future<void> _logoutWithConfirmation() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_t('Logout', 'لاگ آؤٹ', 'Logout'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
        content: Text(_t('Are you sure you want to logout?', 'کیا آپ لاگ آؤٹ کرنا چاہتے ہیں؟', 'Kya aap logout karna chahte hain?'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_t('Cancel', 'منسوخ', 'Cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: Text(_t('Logout', 'لاگ آؤٹ', 'Logout')),
          ),
        ],
      ),
    );
    if (confirm == true) {
      widget.onLogout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Directionality(
        textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          body: RefreshIndicator(
            onRefresh: () async {
              await _loadData();
              await _loadStats();
              await _loadRecentActivities();
            },
            color: orange,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // ============================================================
                  // PROFILE CARD
                  // ============================================================
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [orange, orange.withValues(alpha: 0.85)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [BoxShadow(color: orange.withValues(alpha: 0.3), blurRadius: 15, offset: const Offset(0, 5))],
                    ),
                    child: Column(
                      children: [
                        // Profile Picture
                        GestureDetector(
                          onTap: _pickProfilePic,
                          onLongPress: _profilePic != null ? _deleteProfilePic : null,
                          child: Stack(
                            children: [
                              Container(
                                width: 80, height: 80,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2),
                                ),
                                child: ClipOval(
                                  child: _profilePic != null
                                      ? Image.file(_profilePic!, fit: BoxFit.cover)
                                      : Icon(Icons.person_rounded, size: 45, color: Colors.white),
                                ),
                              ),
                              Positioned(
                                bottom: 0, right: 0,
                                child: Container(
                                  width: 26, height: 26,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: orange, width: 1.5),
                                  ),
                                  child: Icon(Icons.camera_alt_rounded, size: 14, color: orange),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Name Edit Field
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: TextEditingController(text: _name),
                                onChanged: (v) => _name = v,
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                                textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                                decoration: InputDecoration(
                                  border: InputBorder.none,
                                  hintText: _t('Enter your name', 'اپنا نام درج کریں', 'Apna naam darj karein'),
                                  hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
                                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                                ),
                              ),
                            ),
                            if (_isUpdatingName)
                              const SizedBox(width: 8, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            else
                              IconButton(
                                icon: const Icon(Icons.check_circle, color: Colors.white, size: 22),
                                onPressed: _updateName,
                                tooltip: _t('Save', 'محفوظ', 'Save'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),

                        // Phone Number
                        Row(
                          children: [
                            Icon(Icons.phone_rounded, size: 14, color: Colors.white.withValues(alpha: 0.8)),
                            const SizedBox(width: 6),
                            Text(
                              '+92 ${widget.farmerPhone}',
                              style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.85)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // Address Edit Field
                        Row(
                          children: [
                            Icon(Icons.location_on_rounded, size: 14, color: Colors.white.withValues(alpha: 0.8)),
                            const SizedBox(width: 6),
                            Expanded(
                              child: TextField(
                                controller: TextEditingController(text: _address),
                                onChanged: (v) => _address = v,
                                style: TextStyle(fontSize: 13, color: Colors.white),
                                textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                                decoration: InputDecoration(
                                  border: InputBorder.none,
                                  hintText: _t('Enter your address', 'اپنا پتہ درج کریں', 'Apna pata darj karein'),
                                  hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                            ),
                            if (_isUpdatingAddress)
                              const SizedBox(width: 8, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            else
                              IconButton(
                                icon: const Icon(Icons.save_rounded, size: 18, color: Colors.white),
                                onPressed: _updateAddress,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                tooltip: _t('Save Address', 'پتہ محفوظ', 'Address Save'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // Farmer Badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _t('Farmer', 'کسان', 'Kisan'),
                            style: const TextStyle(fontSize: 12, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ============================================================
                  // STATISTICS SECTION
                  // ============================================================
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8)],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.analytics_rounded, color: orange, size: 22),
                            const SizedBox(width: 10),
                            Text(
                              _t('Statistics', 'اعدادوشمار', 'Statistics'),
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black,
                                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        if (_isLoadingStats)
                          const Center(child: CircularProgressIndicator())
                        else
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _buildStatCard(
                                icon: Icons.grass_rounded,
                                value: _totalCrops.toString(),
                                label: _t('Crops', 'فصلیں', 'Fasalein'),
                                color: const Color(0xFF2E7D32),
                                isDark: isDark,
                              ),
                              _buildStatCard(
                                icon: Icons.handshake_rounded,
                                value: _activeDeals.toString(),
                                label: _t('Active Deals', 'فعال سودے', 'Active Saude'),
                                color: orange,
                                isDark: isDark,
                              ),
                              _buildStatCard(
                                icon: Icons.star_rounded,
                                value: _totalReviews.toString(),
                                label: _t('Reviews', 'جائزے', 'Reviews'),
                                color: const Color(0xFFF9A825),
                                isDark: isDark,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ============================================================
                  // RECENT ACTIVITY SECTION
                  // ============================================================
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8)],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.history_rounded, color: orange, size: 22),
                            const SizedBox(width: 10),
                            Text(
                              _t('Recent Activity', 'حالیہ سرگرمیاں', 'Haliya Sargarmiyan'),
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black,
                                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (_isLoadingActivities)
                          const Center(child: CircularProgressIndicator())
                        else if (_recentActivities.isEmpty)
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Text(
                                _t('No recent activity', 'کوئی حالیہ سرگرمی نہیں', 'Koi haliya sargarmi nahi'),
                                style: TextStyle(fontSize: 13, color: Colors.grey[500],
                                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                              ),
                            ),
                          )
                        else
                          ..._recentActivities.map((activity) => _buildActivityItem(activity, isDark)),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ============================================================
                  // SETTINGS SECTION
                  // ============================================================
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8)],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.settings_rounded, color: orange, size: 22),
                            const SizedBox(width: 10),
                            Text(
                              _t('Settings', 'ترتیبات', 'Settings'),
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black,
                                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        // Language
                        _buildSettingRow(
                          icon: Icons.language_rounded,
                          title: _t('Language', 'زبان', 'Language'),
                          trailing: DropdownButton<String>(
                            value: _selectedLang,
                            underline: const SizedBox(),
                            icon: Icon(Icons.arrow_drop_down, color: orange),
                            dropdownColor: isDark ? const Color(0xFF2A2A2A) : Colors.white,
                            items: const [
                              DropdownMenuItem(value: 'en', child: Text('English 🇬🇧')),
                              DropdownMenuItem(value: 'ur', child: Text('اردو 🇵🇰')),
                              DropdownMenuItem(value: 'roman', child: Text('Roman Urdu')),
                            ],
                            onChanged: (value) {
                              if (value != null) _changeLang(value);
                            },
                          ),
                          isDark: isDark,
                        ),
                        const Divider(),
                        // Theme
                        _buildSettingRow(
                          icon: Theme.of(context).brightness == Brightness.dark ? Icons.wb_sunny_rounded : Icons.nightlight_rounded,
                          title: Theme.of(context).brightness == Brightness.dark
                              ? _t('Light Mode', 'روشن تھیم', 'Light Mode')
                              : _t('Dark Mode', 'تاریک تھیم', 'Dark Mode'),
                          trailing: Switch(
                            value: Theme.of(context).brightness == Brightness.dark,
                            onChanged: (_) => toggleTheme(),
                            activeColor: orange,
                          ),
                          isDark: isDark,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ============================================================
                  // ABOUT SECTION
                  // ============================================================
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8)],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.info_outline_rounded, color: orange, size: 22),
                            const SizedBox(width: 10),
                            Text(
                              _t('About', 'معلومات', 'About'),
                              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black,
                                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _infoRow(
                          Icons.agriculture_rounded,
                          _t('HarvestMate v1.0.0', 'ہارویسٹ میٹ v1.0.0', 'HarvestMate v1.0.0'),
                          isDark,
                          orange,
                        ),
                        const SizedBox(height: 10),
                        _infoRow(
                          Icons.school_rounded,
                          _t('Riphah International University Sahiwal', 'رفاہ انٹرنیشنل یونیورسٹی ساہیوال', 'Riphah International University Sahiwal'),
                          isDark,
                          orange,
                        ),
                        const SizedBox(height: 10),
                        _infoRow(
                          Icons.people_rounded,
                          _t('Fatima Saleem & Maham Arshad', 'فاطمہ سلیم و ماہم ارشد', 'Fatima Saleem & Maham Arshad'),
                          isDark,
                          orange,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ============================================================
                  // LOGOUT BUTTON
                  // ============================================================
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _logoutWithConfirmation,
                      icon: const Icon(Icons.logout_rounded, size: 20),
                      label: Text(
                        _t('Logout', 'لاگ آؤٹ', 'Logout'),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black),
          ),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildActivityItem(Map<String, dynamic> activity, bool isDark) {
    final date = activity['date'] as DateTime;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: (activity['color'] as Color).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(activity['icon'] as IconData, size: 20, color: activity['color'] as Color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity['title'],
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: isDark ? Colors.white : Colors.black,
                      fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  activity['subtitle'],
                  style: TextStyle(fontSize: 12, color: Colors.grey[500],
                      fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                ),
              ],
            ),
          ),
          Text(
            _formatDate(date),
            style: TextStyle(fontSize: 11, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingRow({
    required IconData icon,
    required String title,
    required Widget trailing,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFF57C00).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: const Color(0xFFF57C00)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black,
                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
            ),
          ),
          trailing,
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text, bool isDark, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 13, color: isDark ? Colors.white70 : Colors.grey[700],
                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
          ),
        ),
      ],
    );
  }
}