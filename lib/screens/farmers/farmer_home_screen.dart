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
// FARMER HOME SCREEN (COMPLETE FIXED)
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
  late AnimationController _fadeController;
  late Animation<double> _fadeAnim;
  bool _isLoading = true;
  String? _error;

  List<String> _getNavTitles() {
    if (_selectedLang == 'ur') {
      return ['ہوم', 'میری فصل', 'آپریٹرز', 'سودے', 'پروفائل'];
    } else if (_selectedLang == 'roman_ur') {
      return ['Ghar', 'Meri Fasal', 'Operators', 'Saude', 'Profile'];
    }
    return ['Home', 'My Crop', 'Operators', 'Deals', 'Profile'];
  }

  @override
  void initState() {
    super.initState();
    _loadData();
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
    if (_selectedLang == 'roman_ur') return roman;
    return en;
  }

  bool get isUrdu => _selectedLang == 'ur';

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
      farmerName: _farmerName,
      farmerPhone: _farmerPhone,
      onNavigate: _navigate,
    ),
    FasalStatusScreen(
      selectedLang: _selectedLang,
      t: _t,
      isUrdu: isUrdu,
      farmerPhone: _farmerPhone,
      farmerName: _farmerName,
    ),
    OperatorsScreen(
      selectedLang: _selectedLang,
      t: _t,
      isUrdu: isUrdu,
      farmerPhone: _farmerPhone,
    ),
    MyDealsScreen(
      selectedLang: _selectedLang,
      t: _t,
      isUrdu: isUrdu,
      farmerPhone: _farmerPhone,
    ),
    FarmerProfileScreen(
      selectedLang: _selectedLang,
      t: _t,
      isUrdu: isUrdu,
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
            title: const Text('HarvestMate 🌾', style: TextStyle(fontWeight: FontWeight.bold)),
            centerTitle: true,
          ),
          drawer: Drawer(
            backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            width: 280,
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [orange, orange.withValues(alpha: 0.8)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.agriculture_rounded, color: Colors.white, size: 40),
                      const SizedBox(height: 10),
                      const Text('HarvestMate', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                      Text(_t('Farm Management App', 'فارم مینجمنٹ ایپ', 'Farm Management App'),
                          style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.8), fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.person_rounded, size: 14, color: Colors.white),
                            const SizedBox(width: 6),
                            Text(_farmerName, style: const TextStyle(fontSize: 12, color: Colors.white), overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    children: List.generate(5, (i) {
                      final icons = [Icons.home_outlined, Icons.grass_outlined, Icons.people_outline, Icons.handshake_outlined, Icons.person_outline];
                      final selIcons = [Icons.home_rounded, Icons.grass_rounded, Icons.people_rounded, Icons.handshake_rounded, Icons.person_rounded];
                      final isSelected = _currentIndex == i;
                      return ListTile(
                        leading: Icon(isSelected ? selIcons[i] : icons[i], color: isSelected ? orange : (isDark ? Colors.grey[400] : Colors.grey[600]), size: 22),
                        title: Text(navTitles[i],
                            style: TextStyle(fontSize: 14, fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                color: isSelected ? orange : (isDark ? Colors.white : Colors.black), fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                        selected: isSelected,
                        selectedTileColor: orange.withValues(alpha: 0.1),
                        onTap: () { _navigate(i); Navigator.pop(context); },
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      );
                    }),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(children: [
                    const Icon(Icons.language, size: 18),
                    const SizedBox(width: 8),
                    Text(_t('Language', 'زبان', 'Language')),
                    const Spacer(),
                    DropdownButton<String>(
                      value: _selectedLang,
                      underline: const SizedBox(),
                      items: const [
                        DropdownMenuItem(value: 'en', child: Text('English 🇬🇧')),
                        DropdownMenuItem(value: 'ur', child: Text('اردو 🇵🇰')),
                        DropdownMenuItem(value: 'roman_ur', child: Text('Roman Urdu')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          languageNotifier.value = value;
                          setState(() => _selectedLang = value);
                          Navigator.pop(context);
                        }
                      },
                    ),
                  ]),
                ),
                Padding(padding: const EdgeInsets.all(16), child: Text('v1.0 | Riphah International University', style: TextStyle(fontSize: 10, color: Colors.grey[500]), textAlign: TextAlign.center)),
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
// FARMER DASHBOARD (WITH REAL DATA & FIXED OVERFLOW)
// ============================================================

class FarmerDashboard extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final String farmerName;
  final String farmerPhone;
  final Function(int) onNavigate;

  const FarmerDashboard({
    super.key,
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.farmerName,
    required this.farmerPhone,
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
    setState(() => _isLoadingStats = true);
    try {
      final crops = await database.getFasalInfoByFarmer(widget.farmerPhone);
      final deals = await database.getDealsByFarmer(widget.farmerPhone);
      final acceptedDeals = deals.where((d) => d.status == 'accepted').length;
      final reviews = await database.getReviewsByFarmer(widget.farmerPhone);

      setState(() {
        _activeCrops = crops.length;
        _activeDeals = acceptedDeals;
        _totalReviews = reviews.length;
        _isLoadingStats = false;
      });
    } catch (e) {
      setState(() => _isLoadingStats = false);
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildWelcomeCard(isDark, orange),
              const SizedBox(height: 24),
              _buildStatsSection(isDark, orange),
              const SizedBox(height: 24),
              _buildQuickActions(isDark, orange),
              const SizedBox(height: 24),
              _buildTipsSection(isDark),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeCard(bool isDark, Color orange) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark ? [const Color(0xFF7B3F00), const Color(0xFFF57C00)] : [const Color(0xFFF57C00), const Color(0xFFFF9800)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [BoxShadow(color: orange.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56, height: 56,
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), shape: BoxShape.circle),
                child: const Icon(Icons.person_rounded, color: Colors.white, size: 32),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.t('Welcome back!', 'خوش آمدید!', 'Khush Amdeed!'),
                        style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.8), fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                    Text(widget.farmerName,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(widget.t('Share your crop & connect with operators', 'اپنی فصل شیئر کریں اور آپریٹرز سے رابطہ کریں', 'Apni fasal share karein aur operators se rabta karein'),
              style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.85), fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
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
        border: Border.all(color: orange.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.analytics_rounded, color: orange, size: 22),
              const SizedBox(width: 8),
              Text(widget.t('Farmer Stats', 'کسان کے اعدادوشمار', 'Kisan Ke Adad o Shumar'),
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
            ],
          ),
          const SizedBox(height: 16),
          if (_isLoadingStats)
            const Center(child: CircularProgressIndicator())
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(Icons.grass_rounded, widget.t('Active Crops', 'فعال فصلیں', 'Active Fasalein'), _activeCrops.toString(), isDark, orange),
                _buildStatItem(Icons.handshake_rounded, widget.t('Active Deals', 'فعال سودے', 'Active Saude'), _activeDeals.toString(), isDark, orange),
                _buildStatItem(Icons.star_rounded, widget.t('Reviews', 'جائزے', 'Reviews'), _totalReviews.toString(), isDark, orange),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String label, String value, bool isDark, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(height: 8),
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[500]), textAlign: TextAlign.center),
      ],
    );
  }

  Widget _buildQuickActions(bool isDark, Color orange) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.t('Quick Actions', 'فوری اقدامات', 'Quick Actions'),
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1A1A1A), fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
        const SizedBox(height: 16),
        // ✅ FIXED OVERFLOW - Using Wrap instead of GridView
        Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            _buildQuickCard(icon: Icons.grass_rounded, color: const Color(0xFF2E7D32), title: widget.t('My Crop', 'میری فصل', 'Meri Fasal'),
                subtitle: widget.t('Upload & edit', 'اپلوڈ اور ترمیم', 'Upload & edit'), isDark: isDark, onTap: () => widget.onNavigate(1)),
            _buildQuickCard(icon: Icons.people_rounded, color: const Color(0xFF1976D2), title: widget.t('Operators', 'آپریٹرز', 'Operators'),
                subtitle: widget.t('Find operators', 'آپریٹرز ڈھونڈیں', 'Operators dhundein'), isDark: isDark, onTap: () => widget.onNavigate(2)),
            _buildQuickCard(icon: Icons.handshake_rounded, color: const Color(0xFFF57C00), title: widget.t('My Deals', 'میرے سودے', 'Mere Saude'),
                subtitle: widget.t('View deals', 'سودے دیکھیں', 'Saude dekhein'), isDark: isDark, onTap: () => widget.onNavigate(3)),
            _buildQuickCard(icon: Icons.person_rounded, color: const Color(0xFF7B1FA2), title: widget.t('Profile', 'پروفائل', 'Profile'),
                subtitle: widget.t('My account', 'میرا اکاؤنٹ', 'Mera account'), isDark: isDark, onTap: () => widget.onNavigate(4)),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickCard({required IconData icon, required Color color, required String title, required String subtitle, required bool isDark, required VoidCallback onTap}) {
    return SizedBox(
      width: (MediaQuery.of(context).size.width - 60) / 2, // ✅ Fixed width for 2 columns
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: color.withValues(alpha: 0.12), blurRadius: 12, offset: const Offset(0, 4))],
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
                child: Icon(icon, color: color, size: 26),
              ),
              const SizedBox(height: 12),
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1A1A1A), fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
              const SizedBox(height: 4),
              Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: Colors.grey[500], fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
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
        Text(widget.t('Tips & Insights 🌱', 'نکات اور بصیرت 🌱', 'Tips aur Baseerat 🌱'),
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1A1A1A), fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
        const SizedBox(height: 12),
        _buildTipCard(
          icon: Icons.photo_camera,
          title: widget.t('Clear Photos', 'واضح تصاویر', 'Wazeh Tasaveer'),
          description: widget.t('Upload clear crop photos for better matching', 'بہتر میچنگ کے لیے واضح تصاویر اپلوڈ کریں', 'Behtar matching ke liye wazeh photos upload karein'),
          isDark: isDark,
        ),
        const SizedBox(height: 12),
        _buildTipCard(
          icon: Icons.star_rate,
          title: widget.t('Rate Operators', 'آپریٹرز کو ریٹ کریں', 'Operators Ko Rate Karein'),
          description: widget.t('Rate operators after harvest for better service', 'کٹائی کے بعد آپریٹر کو ریٹ کریں', 'Katai ke baad operator ko rate karein'),
          isDark: isDark,
        ),
        const SizedBox(height: 12),
        _buildTipCard(
          icon: Icons.notifications_active,
          title: widget.t('Stay Updated', 'اپ ڈیٹ رہیں', 'Update Rahein'),
          description: widget.t('Enable notifications for new deals', 'نئے سودوں کے لیے اطلاعات کو فعال کریں', 'Naye saudon ke liye ittilaat ko faaal karein'),
          isDark: isDark,
        ),
      ],
    );
  }

  Widget _buildTipCard({required IconData icon, required String title, required String description, required bool isDark}) {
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
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFF2E7D32).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: const Color(0xFF2E7D32), size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
                const SizedBox(height: 4),
                Text(description, style: TextStyle(fontSize: 12, color: Colors.grey[500], height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
// ============================================================
// FASAL STATUS SCREEN (FIXED - Language Change Error)
// ============================================================

class FasalStatusScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final String farmerPhone;
  final String farmerName;

  const FasalStatusScreen({
    super.key,
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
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
    if (widget.selectedLang == 'ur') {
      return ['گندم', 'چاول', 'کپاس', 'گنا', 'مکئی', 'سورج مکھی', 'دیگر'];
    } else if (widget.selectedLang == 'roman_ur') {
      return ['Gandum', 'Chawal', 'Kapas', 'Ganna', 'Makai', 'Suraj Mukhi', 'Other'];
    }
    return ['Wheat', 'Rice', 'Cotton', 'Sugarcane', 'Corn', 'Sunflower', 'Other'];
  }

  // ✅ FIX: Get valid crop type for current language
  String _getValidCropType() {
    final cropsList = _getCropsList();
    if (cropsList.contains(_cropType)) {
      return _cropType;
    }
    return cropsList[0];
  }

  // ✅ FIX: Update crop type when language changes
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
    if (widget.selectedLang == 'ur') {
      switch(englishCrop) {
        case 'Wheat': return 'گندم';
        case 'Rice': return 'چاول';
        case 'Cotton': return 'کپاس';
        case 'Sugarcane': return 'گنا';
        case 'Corn': return 'مکئی';
        case 'Sunflower': return 'سورج مکھی';
        default: return englishCrop;
      }
    } else if (widget.selectedLang == 'roman_ur') {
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
    if (widget.selectedLang == 'ur') return ur;
    if (widget.selectedLang == 'roman_ur') return roman;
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

    if (widget.selectedLang == 'ur') {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} سال پہلے';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} مہینے پہلے';
      if (diff.inDays > 0) return '$diff دن پہلے';
      if (diff.inHours > 0) return '${diff.inHours} گھنٹے پہلے';
      if (diff.inMinutes > 0) return '${diff.inMinutes} منٹ پہلے';
      return 'ابھی ابھی';
    } else if (widget.selectedLang == 'roman_ur') {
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
        content: Text(message),
        backgroundColor: color,
        duration: Duration(seconds: duration),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ==================== Data Methods ====================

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
      _showSnackBar(_t('✅ Info saved!', '✅ معلومات محفوظ!', '✅ Info save!'), Colors.green);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickProfilePic() async {
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_t('Select Source', 'ماخذ منتخب کریں', 'Source Choose Karein')),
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
        _showSnackBar(_t('✅ Profile updated!', '✅ تصویر اپ ڈیٹ!', '✅ Photo updated!'), Colors.green);
      }
    }
  }

  Future<void> _deleteProfilePic() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_t('Remove Photo', 'تصویر ہٹائیں', 'Photo Hataein')),
        content: Text(_t('Remove profile picture?', 'پروفائل تصویر ہٹائیں؟', 'Profile photo hataein?')),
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
        title: Text(widget.t('Delete Crop', 'فصل حذف کریں', 'Fasal Hatao')),
        content: Text(widget.t('Are you sure?', 'کیا آپ یقین رکھتے ہیں؟', 'Kya aap sure hain?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(widget.t('Cancel', 'منسوخ', 'Cancel'))),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white), child: Text(widget.t('Delete', 'حذف', 'Delete'))),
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
              content: Text(widget.t('Crop deleted', 'فصل حذف ہو گئی', 'Fasal delete ho gayi')),
              action: SnackBarAction(label: widget.t('UNDO', 'واپس', 'UNDO'), onPressed: () => _undoDeleteCrop(), textColor: Colors.orange),
              duration: const Duration(seconds: 5),
              behavior: SnackBarBehavior.floating,
            ),
          );
          _undoTimer?.cancel();
          _undoTimer = Timer(const Duration(seconds: 5), () { if (mounted) _lastDeletedCrop = null; });
        }
      } catch (e) {
        if (mounted) _showSnackBar(widget.t('Error', 'خرابی', 'Error'), Colors.red);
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
      if (mounted) _showSnackBar(widget.t('Crop restored!', 'فصل واپس آ گئی!', 'Fasal wapas aa gayi!'), Colors.green);
    } catch (e) {
      if (mounted) _showSnackBar(widget.t('Error', 'خرابی', 'Error'), Colors.red);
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
      builder: (context) => Container(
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
            Text(displayCrop, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
            const SizedBox(height: 8),
            Text(_t('Crop Details', 'فصل کی تفصیلات', 'Fasal Ki Tafseelat'),
                style: TextStyle(fontSize: 14, color: Colors.grey[500])),
            const SizedBox(height: 20),

            // Farmer Info Card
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

            // Crop Photos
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

            // Crop Details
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
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      _showSnackBar(widget.t('Save your name first', 'پہلے نام محفوظ کریں', 'Pehle naam save karein'), Colors.red);
      return;
    }
    if (_acresCtrl.text.trim().isEmpty) {
      _showSnackBar(widget.t('Acres required', 'ایکڑ ضروری ہے', 'Acre zaroori hai'), Colors.red);
      return;
    }
    if (_locationCtrl.text.trim().isEmpty) {
      _showSnackBar(widget.t('Location required', 'مقام ضروری ہے', 'Muqam zaroori hai'), Colors.red);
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
        _showSnackBar(widget.t('✅ Crop updated!', '✅ فصل اپ ڈیٹ!', '✅ Fasal update!'), Colors.green);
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
        _showSnackBar(widget.t('✅ Crop saved!', '✅ فصل محفوظ!', '✅ Fasal save!'), Colors.green);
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
            Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: isDark ? Colors.white70 : Colors.grey[700])),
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
          decoration: InputDecoration(
            hintText: label,
            hintStyle: TextStyle(fontSize: 13, color: Colors.grey[500]),
            prefixIcon: Icon(icon, size: 18, color: const Color(0xFFF57C00)),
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

  // ✅ FIX: Handle language change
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

    // ✅ FIX: Ensure _cropType is valid for current language
    final validCropType = _getValidCropType();

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.t('My Crops', 'میری فصلیں', 'Meri Fasalein'),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
            ),
          ),
          centerTitle: true,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.home_rounded),
            onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false),
          ),
          bottom: TabBar(
            controller: _tabController,
            isScrollable: true,  // ✅ This makes tabs scrollable
            tabAlignment: TabAlignment.center,
            tabs: [
              Tab(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_circle_outline, size: 18),
                    const SizedBox(width: 6),
                    Flexible(  // ✅ This prevents overflow without changing font size
                      child: Text(
                        widget.t('Add Crop', 'فصل شامل کریں', 'Fasal Shamil Karein'),
                        overflow: TextOverflow.ellipsis,
                        softWrap: false,
                      ),
                    ),
                  ],
                ),
              ),
              Tab(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.grass_rounded, size: 18),
                    const SizedBox(width: 6),
                    Flexible(  // ✅ This prevents overflow without changing font size
                      child: Text(
                        widget.t('My Crops', 'میری فصلیں', 'Meri Fasalein'),
                        overflow: TextOverflow.ellipsis,
                        softWrap: false,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            indicatorColor: orange,
            labelColor: orange,
            unselectedLabelColor: Colors.grey,
            labelStyle: TextStyle(
              fontSize: 14,  // ✅ Same size, no change
              fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
            ),
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            // Tab 1: Add/Edit Crop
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
                                widget.t('Editing mode - Save to update', 'ترمیم موڈ - محفوظ کریں', 'Edit mode - Save karein'),
                                style: const TextStyle(color: Colors.blue, fontSize: 12),
                              ),
                            ),
                            TextButton(
                              onPressed: _cancelEdit,
                              child: Text(
                                widget.t('Cancel', 'منسوخ', 'Cancel'),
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
                                  label: widget.t('Full Name', 'پورا نام', 'Pura Naam'),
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
                                  label: widget.t('Address', 'پتہ', 'Pata'),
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
                                        : Text(widget.t('Save Information', 'معلومات محفوظ کریں', 'Info Save')),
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
                          widget.t('Crop Details', 'فصل کی تفصیلات', 'Fasal Ki Tafseelat'),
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
                            widget.t('Crop Photos', 'فصل کی تصاویر', 'Fasal Ki Tasaveer'),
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
                                    widget.t('Tap to add photos (Max 5)', 'تصاویر شامل کریں (زیادہ سے زیادہ 5)', 'Tasaveer shamil karein (Max 5)'),
                                    style: TextStyle(color: Colors.grey[500], fontSize: 12),
                                  ),
                                  if (_cropImages.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Text(
                                        '${_cropImages.length}/5 ${widget.t('selected', 'منتخب', 'selected')}',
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

                    // Crop Type Dropdown - ✅ FIXED with valid value
                    Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                widget.t('Crop Type', 'فصل کی قسم', 'Fasal Ki Qisam'),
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
                              decoration: InputDecoration(
                                hintText: widget.t('Enter crop name', 'فصل کا نام', 'Fasal ka naam'),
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
                                widget.t('Select from list', 'فہرست سے انتخاب کریں', 'List se intekhab karein'),
                                style: TextStyle(color: orange),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Acres Field
                    _buildTextField(
                      controller: _acresCtrl,
                      label: widget.t('Acres', 'ایکڑ', 'Acre'),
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
                      label: widget.t('Location', 'مقام', 'Muqam'),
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
                      label: widget.t('Notes (Optional)', 'نوٹس (اختیاری)', 'Notes (Optional)'),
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
                                widget.t('Crop Ready %', 'فصل تیاری %', 'Fasal Tayyari %'),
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
                                widget.t('Just Planted', 'ابھی لگائی', 'Abhi Lagai'),
                                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                              ),
                              Text(
                                widget.t('Ready to Harvest', 'کٹائی کے لیے تیار', 'Katai Kay Liye Tayar'),
                                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Save Button
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _save,
                        icon: _isSaving
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : Icon(_editingFasal != null ? Icons.update_rounded : Icons.save_rounded),
                        label: Text(
                          _editingFasal != null
                              ? widget.t('Update Crop', 'فصل اپ ڈیٹ کریں', 'Fasal Update Karein')
                              : widget.t('Save Crop', 'فصل محفوظ کریں', 'Fasal Save Karein'),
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
                    widget.t('No crops yet', 'ابھی کوئی فصل نہیں', 'Abhi koi fasal nahi'),
                    style: TextStyle(color: Colors.grey[500], fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.t('Tap + to add your first crop', '+ پر ٹیپ کریں اپنی پہلی فصل شامل کرنے کے لیے', '+ par tap karein apni pehli fasal shamil karne ke liye'),
                    style: TextStyle(fontSize: 12, color: Colors.grey[400]),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: () => _tabController.animateTo(0),
                    icon: const Icon(Icons.add_rounded),
                    label: Text(widget.t('Add Crop', 'فصل شامل کریں', 'Fasal Shamil Karein')),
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
                            widget.t('Delete', 'حذف', 'Delete'),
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
    );
  }
}
// ============================================================
// OPERATORS SCREEN (Farmer Side) - COMPLETE FIXED
// ============================================================

class OperatorsScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final String farmerPhone;

  const OperatorsScreen({
    super.key,
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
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

  // ✅ FIX: Separate map for farmer names (store even if crop deleted)
  Map<String, String> _farmerNames = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      _allDeals = await database.getAllDeals();
      // ✅ Get ALL crops (including deleted) for farmer names
      _allFasals = await database.getAllFasalInfo();
      _allReviews = await database.getAllReviews();

      // ✅ Build farmer names map from ALL crops (including deleted)
      for (final fasal in _allFasals) {
        if (fasal.farmerPhone.isNotEmpty && fasal.farmerName.isNotEmpty) {
          _farmerNames[fasal.farmerPhone] = fasal.farmerName;
        }
      }

      // ✅ Also get names from deals if not found in crops
      for (final deal in _allDeals) {
        if (deal.farmerPhone.isNotEmpty && !_farmerNames.containsKey(deal.farmerPhone)) {
          // Try to extract name from deal notes
          if (deal.notes.isNotEmpty) {
            final regex = RegExp(r'Farmer: (.+)');
            final match = regex.firstMatch(deal.notes);
            if (match != null) {
              _farmerNames[deal.farmerPhone] = match.group(1)!;
            } else {
              _farmerNames[deal.farmerPhone] = _t('Farmer', 'کسان', 'Kisan');
            }
          } else {
            _farmerNames[deal.farmerPhone] = _t('Farmer', 'کسان', 'Kisan');
          }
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

  // ✅ FIX: Get farmer name from stored map
  String _getFarmerNameByPhone(String phone) {
    if (_farmerNames.containsKey(phone) && _farmerNames[phone]!.isNotEmpty) {
      return _farmerNames[phone]!;
    }
    return _t('Farmer', 'کسان', 'Kisan');
  }

  String _getCropNameForDeal(String farmerPhone, String operatorPhone) {
    // First try to find active crop
    final deal = _allDeals.firstWhere(
          (d) => d.farmerPhone == farmerPhone && d.operatorPhone == operatorPhone,
      orElse: () => Deal(
        id: 0, operatorPhone: '', farmerPhone: '', fasalInfoId: 0,
        status: '', notes: '', createdAt: DateTime.now(),
      ),
    );

    if (deal.id != 0) {
      // Check in all crops (including deleted)
      final fasal = _allFasals.firstWhere(
            (f) => f.id == deal.fasalInfoId,
        orElse: () => FasalInfoData(
          id: 0, farmerPhone: '', farmerName: '', cropType: _t('Deleted Crop', 'حذف شدہ فصل', 'Deleted Fasal'),
          acres: 0, readyPercent: 0, location: '',
          photoPath: null, notes: '', isAvailable: false, isDeleted: true,
          deletedAt: null, updatedAt: DateTime.now(),
        ),
      );

      // ✅ If crop is deleted, show with (Deleted) tag
      if (fasal.isDeleted) {
        return '${_getDisplayCrop(fasal.cropType)} ${_t('(Deleted)', '(حذف شدہ)', '(Deleted)')}';
      }
      return _getDisplayCrop(fasal.cropType);
    }
    return _t('General', 'عام', 'General');
  }

  Future<List<Map<String, dynamic>>> _enrichReviewsWithInfo(List<Review> reviews) async {
    List<Map<String, dynamic>> enriched = [];
    for (final rev in reviews) {
      // ✅ Use stored farmer name
      final farmerName = _getFarmerNameByPhone(rev.fromPhone);
      final cropName = _getCropNameForDeal(rev.fromPhone, rev.toPhone);

      // ✅ Check if crop is deleted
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
        'cropName': cropName,
        'isCropDeleted': isCropDeleted,
        'date': rev.createdAt,
      });
    }
    enriched.sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
    return enriched;
  }

  String _t(String en, String ur, String roman) {
    if (widget.selectedLang == 'ur') return ur;
    if (widget.selectedLang == 'roman_ur') return roman;
    return en;
  }

  String _getDisplayCrop(String englishCrop) {
    if (widget.selectedLang == 'ur') {
      switch(englishCrop) {
        case 'Wheat': return 'گندم';
        case 'Rice': return 'چاول';
        case 'Cotton': return 'کپاس';
        case 'Sugarcane': return 'گنا';
        case 'Corn': return 'مکئی';
        case 'Sunflower': return 'سورج مکھی';
        default: return englishCrop;
      }
    } else if (widget.selectedLang == 'roman_ur') {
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
    if (widget.selectedLang == 'ur') {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} سال پہلے';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} مہینے پہلے';
      if (diff.inDays > 0) return '$diff دن پہلے';
      if (diff.inHours > 0) return '${diff.inHours} گھنٹے پہلے';
      if (diff.inMinutes > 0) return '${diff.inMinutes} منٹ پہلے';
      return 'ابھی ابھی';
    } else if (widget.selectedLang == 'roman_ur') {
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

  String _getFullDateTime(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _getRatingText(double rating) {
    if (widget.selectedLang == 'ur') {
      if (rating <= 1.5) return 'بری';
      if (rating <= 2.5) return 'ٹھیک';
      if (rating <= 3.5) return 'اچھا';
      if (rating <= 4.5) return 'بہت اچھا';
      return 'شاندار';
    } else if (widget.selectedLang == 'roman_ur') {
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
      SnackBar(content: Text(message), backgroundColor: color, duration: const Duration(seconds: 2)),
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
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 50, height: 5,
                  decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(3)),
                ),
                const SizedBox(height: 20),
                Text(
                  _t('Operator Reviews', 'آپریٹر کے جائزے', 'Operator Ke Reviews'),
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black),
                ),
                const SizedBox(height: 6),
                Text(operatorName, style: TextStyle(fontSize: 16, color: Colors.grey[600], fontWeight: FontWeight.w500)),
                if (avgRating > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ...List.generate(avgRating.floor(), (i) => const Icon(Icons.star, size: 20, color: Color(0xFFF9A825))),
                        if (avgRating % 1 > 0) const Icon(Icons.star_half, size: 20, color: Color(0xFFF9A825)),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Color(0xFFF9A825).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${avgRating.toStringAsFixed(1)} (${enrichedReviews.length})',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFFF9A825)),
                          ),
                        ),
                      ],
                    ),
                  ),
                const Divider(),
                Expanded(
                  child: enrichedReviews.isEmpty
                      ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.star_outline, size: 60, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          _t('No reviews yet', 'ابھی کوئی جائزہ نہیں', 'Abhi koi review nahi'),
                          style: TextStyle(fontSize: 16, color: Colors.grey[500]),
                        ),
                      ],
                    ),
                  )
                      : ListView.builder(
                    controller: sc,
                    padding: const EdgeInsets.all(16),
                    itemCount: enrichedReviews.length,
                    itemBuilder: (context, index) {
                      final item = enrichedReviews[index];
                      final rev = item['review'] as Review;
                      final farmerName = item['farmerName'] as String;
                      final cropName = item['cropName'] as String;
                      final isCropDeleted = item['isCropDeleted'] as bool;
                      final reviewDate = item['date'] as DateTime;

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
                                Container(
                                  width: 48, height: 48,
                                  decoration: BoxDecoration(
                                    color: Colors.green.withValues(alpha: 0.12),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(Icons.person_rounded, size: 24, color: Colors.green[700]),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        farmerName,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: isDark ? Colors.white : Colors.black,
                                          fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                                        ),
                                      ),
                                      Text(
                                        '+92 ${rev.fromPhone}',
                                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      _getFullDateTime(reviewDate),
                                      style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _formatDate(reviewDate),
                                      style: TextStyle(fontSize: 10, color: Colors.grey[400]),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Icon(Icons.grass_rounded, size: 14, color: Colors.green[600]),
                                const SizedBox(width: 6),
                                Text(
                                  cropName,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: isCropDeleted ? Colors.red.shade400 : Colors.green[700],
                                  ),
                                ),
                                if (isCropDeleted) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.red.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      _t('Deleted', 'حذف شدہ', 'Deleted'),
                                      style: TextStyle(fontSize: 9, color: Colors.red.shade400),
                                    ),
                                  ),
                                ],
                              ],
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
                                  child: Text(
                                    _getRatingText(rev.rating),
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFF9A825)),
                                  ),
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
                                      child: Text(
                                        rev.comment,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontStyle: FontStyle.italic,
                                          color: isDark ? Colors.grey[300] : Colors.grey[700],
                                          fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _t('Operators', 'آپریٹرز', 'Operators'),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
            ),
          ),
          centerTitle: true,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.home_rounded),
            onPressed: () {
              Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
            },
            tooltip: _t('Home', 'ہوم', 'Home'),
          ),
        ),
        body: Directionality(
          textDirection: widget.isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: RefreshIndicator(
            onRefresh: _load,
            color: orange,
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _operators.isEmpty
                ? ListView(
              children: [
                const SizedBox(height: 100),
                Center(
                  child: Column(
                    children: [
                      Icon(Icons.people_outline_rounded, size: 80, color: Colors.grey.withValues(alpha: 0.4)),
                      const SizedBox(height: 16),
                      Text(
                        _t('No operators found', 'کوئی آپریٹر نہیں ملا', 'Koi operator nahi mila'),
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey[500],
                          fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _t(
                          'Operators will appear here when farmers give them reviews',
                          'آپریٹرز یہاں نظر آئیں گے جب کسان انہیں جائزے دیں گے',
                          'Operators yahan nazar aayein ge jab kisan unhen reviews dein ge',
                        ),
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[400],
                          fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ],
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
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                    border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 60, height: 60,
                              decoration: BoxDecoration(
                                color: const Color(0xFF2E7D32).withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.agriculture_rounded,
                                color: Color(0xFF2E7D32),
                                size: 30,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? Colors.white : Colors.black,
                                      fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                                    ),
                                  ),
                                  Text(
                                    '+92 $phone',
                                    style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                                  ),
                                  const SizedBox(height: 6),
                                  GestureDetector(
                                    onTap: () => _showAllReviews(phone, allReviews, name),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: Color(0xFFF9A825).withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          ...List.generate(rating.floor(), (i) => const Icon(Icons.star, size: 14, color: Color(0xFFF9A825))),
                                          if (rating % 1 > 0) const Icon(Icons.star_half, size: 14, color: Color(0xFFF9A825)),
                                          const SizedBox(width: 6),
                                          Text(
                                            '${rating.toStringAsFixed(1)} ($reviewCount)',
                                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFF9A825)),
                                          ),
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
                          Text(
                            _t('Recent Reviews', 'حالیہ جائزے', 'Haliya Reviews'),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white70 : Colors.grey[700],
                            ),
                          ),
                          const SizedBox(height: 10),
                          ...allReviews.take(2).map((item) {
                            final rev = item['review'] as Review;
                            final farmerName = item['farmerName'] as String;
                            final cropName = item['cropName'] as String;
                            final isCropDeleted = item['isCropDeleted'] as bool;
                            final reviewDate = item['date'] as DateTime;

                            return Container(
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
                                        child: Text(
                                          '$farmerName • $cropName',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color: isCropDeleted ? Colors.red.shade400 : (isDark ? Colors.white70 : Colors.grey[700]),
                                          ),
                                        ),
                                      ),
                                      Text(
                                        _formatDate(reviewDate),
                                        style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                                      ),
                                    ],
                                  ),
                                  if (rev.comment.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      rev.comment,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                    ),
                                  ],
                                  if (isCropDeleted)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(
                                        _t('(Crop deleted)', '(فصل حذف شدہ)', '(Fasal deleted)'),
                                        style: TextStyle(fontSize: 9, color: Colors.red.shade400),
                                      ),
                                    ),
                                ],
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
                            label: Text(
                              '${_t('View All Reviews', 'تمام جائزے دیکھیں', 'Tamam Reviews Dekhein')} ($reviewCount)',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.blue[700]),
                            ),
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
                                  _t(
                                    'To give a review, go to My Deals → Accepted tab',
                                    'ریویو دینے کے لیے میرے سودے → منظور شدہ ٹیب پر جائیں',
                                    'Review dene ke liye Mere Saude → Accepted tab par jayein',
                                  ),
                                  style: TextStyle(fontSize: 10, color: Colors.grey[500]),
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
// ============================================================
// MY DEALS SCREEN (Farmer Side)
// ============================================================

class MyDealsScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final String farmerPhone;

  const MyDealsScreen({
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.farmerPhone,
  });

  @override
  State<MyDealsScreen> createState() => _MyDealsScreenState();
}

class _MyDealsScreenState extends State<MyDealsScreen> {
  List<Deal> _deals = [];
  List<Review> _allReviews = [];
  List<FasalInfoData> _allFasals = [];
  bool _isLoading = true;
  String _tab = 'pending';
  Deal? _lastDeletedDeal;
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
    setState(() => _isLoading = true);
    try {
      final data = await database.getDealsByFarmer(widget.farmerPhone);
      final reviews = await database.getAllReviews();
      final fasals = await database.getAllFasalInfo();
      setState(() {
        _deals = data;
        _allReviews = reviews;
        _allFasals = fasals;
        _isLoading = false;
      });
    } catch (e) {
      _showSnackBar('Error: ${e.toString()}', Colors.red);
      setState(() => _isLoading = false);
    }
  }

  String _t(String en, String ur, String roman) {
    if (widget.selectedLang == 'ur') return ur;
    if (widget.selectedLang == 'roman_ur') return roman;
    return en;
  }

  String _formatDateTime(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (widget.selectedLang == 'ur') {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} سال پہلے';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} مہینے پہلے';
      if (diff.inDays > 0) return '$diff دن پہلے';
      if (diff.inHours > 0) return '${diff.inHours} گھنٹے پہلے';
      if (diff.inMinutes > 0) return '${diff.inMinutes} منٹ پہلے';
      return 'ابھی ابھی';
    } else if (widget.selectedLang == 'roman_ur') {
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

  String _getFullDateTime(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _getRatingText(double rating) {
    if (widget.selectedLang == 'ur') {
      if (rating <= 1.5) return 'بری';
      if (rating <= 2.5) return 'ٹھیک';
      if (rating <= 3.5) return 'اچھا';
      if (rating <= 4.5) return 'بہت اچھا';
      return 'شاندار';
    } else if (widget.selectedLang == 'roman_ur') {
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
    final fasal = _allFasals.firstWhere((f) => f.farmerPhone == phone,
        orElse: () => FasalInfoData(id: 0, farmerPhone: '', farmerName: _t('Unknown', 'نامعلوم', 'Unknown'),
            cropType: '', acres: 0, readyPercent: 0, location: '', photoPath: null, notes: '', isAvailable: false, isDeleted: false, deletedAt: null, updatedAt: DateTime.now()));
    return fasal.farmerName;
  }

  String _getCropNameForDeal(int fasalInfoId) {
    final fasal = _allFasals.firstWhere((f) => f.id == fasalInfoId,
        orElse: () => FasalInfoData(id: 0, farmerPhone: '', farmerName: '', cropType: _t('Unknown', 'نامعلوم', 'Unknown'),
            acres: 0, readyPercent: 0, location: '', photoPath: null, notes: '', isAvailable: false, isDeleted: false, deletedAt: null, updatedAt: DateTime.now()));
    return fasal.cropType;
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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: color, duration: const Duration(seconds: 2)));
  }

  Future<void> _deleteDeal(Deal deal) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_t('Delete Deal', 'سودا حذف کریں', 'Deal Hatao')),
        content: Text(_t('Are you sure?', 'کیا آپ یقین رکھتے ہیں؟', 'Kya aap sure hain?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_t('Cancel', 'منسوخ', 'Cancel'))),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white), child: Text(_t('Delete', 'حذف کریں', 'Delete'))),
        ],
      ),
    );

    if (confirm == true) {
      try {
        _lastDeletedDeal = deal;
        await database.deleteDeal(deal.id);
        await _load();
        dataSyncNotifier.notifyDataChanged(screenName: 'MyDealsScreen');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_t('Deal deleted', 'سودا حذف ہو گیا', 'Deal delete ho gaya')),
              action: SnackBarAction(label: _t('UNDO', 'واپس', 'UNDO'), onPressed: () => _undoDelete(), textColor: Colors.orange),
              duration: const Duration(seconds: 5),
              behavior: SnackBarBehavior.floating,
            ),
          );
          _undoTimer?.cancel();
          _undoTimer = Timer(const Duration(seconds: 5), () { if (mounted) _lastDeletedDeal = null; });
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
      await _load();
      dataSyncNotifier.notifyDataChanged(screenName: 'MyDealsScreen');
      _showSnackBar(_t('Deal restored!', 'سودا واپس آ گیا!', 'Deal wapas aa gaya!'), Colors.green);
    } catch (e) {
      _showSnackBar(_t('Error restoring deal', 'خرابی', 'Error'), Colors.red);
    } finally {
      _lastDeletedDeal = null;
      _undoTimer?.cancel();
    }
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
            decoration: BoxDecoration(color: isDark ? const Color(0xFF1E1E1E) : Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(28))),
            child: Column(
              children: [
                Container(margin: const EdgeInsets.only(top: 12), width: 50, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(3))),
                const SizedBox(height: 20),
                Text(_t('Reviews from Operators', 'آپریٹرز کے جائزے', 'Operators Ke Reviews'),
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
                const Divider(),
                Expanded(
                  child: myReviews.isEmpty
                      ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.star_outline, size: 60, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(_t('No reviews yet', 'ابھی کوئی جائزہ نہیں', 'Abhi koi review nahi'), style: TextStyle(fontSize: 16, color: Colors.grey[500])),
                  ]))
                      : ListView.builder(
                    controller: sc,
                    padding: const EdgeInsets.all(16),
                    itemCount: myReviews.length,
                    itemBuilder: (context, index) {
                      final rev = myReviews[index];
                      final cropName = _getCropNameForDeal(
                        _deals.firstWhere((d) => d.operatorPhone == rev.fromPhone, orElse: () => _deals.first).fasalInfoId,
                      );
                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF8F9FA), borderRadius: BorderRadius.circular(20)),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Container(width: 48, height: 48, decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.12), shape: BoxShape.circle),
                                child: const Icon(Icons.agriculture_rounded, size: 24, color: Colors.orange)),
                            const SizedBox(width: 12),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(_t('Operator', 'آپریٹر', 'Operator'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : Colors.black)),
                              Text('+92 ${rev.fromPhone}', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                            ])),
                            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                              Text(_getFullDateTime(rev.createdAt), style: TextStyle(fontSize: 10, color: Colors.grey[500])),
                            ]),
                          ]),
                          const SizedBox(height: 10),
                          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(16)),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Icon(Icons.grass_rounded, size: 14, color: Colors.green[600]),
                              const SizedBox(width: 6),
                              Text(cropName, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.green[700])),
                            ]),
                          ),
                          const SizedBox(height: 10),
                          Row(children: [
                            ...List.generate(rev.rating.toInt(), (i) => const Icon(Icons.star, size: 16, color: Color(0xFFF9A825))),
                            if (rev.rating % 1 > 0) const Icon(Icons.star_half, size: 16, color: Color(0xFFF9A825)),
                          ]),
                          if (rev.comment.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Container(padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: isDark ? Colors.grey[800] : Colors.white, borderRadius: BorderRadius.circular(14)),
                              child: Row(children: [
                                Icon(Icons.format_quote_rounded, size: 16, color: Colors.grey[400]),
                                const SizedBox(width: 8),
                                Expanded(child: Text(rev.comment, style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic, color: isDark ? Colors.grey[300] : Colors.grey[700]))),
                              ]),
                            ),
                          ],
                        ]),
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

  void _viewAllOperatorReviews(String operatorPhone) {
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
            decoration: BoxDecoration(color: isDark ? const Color(0xFF1E1E1E) : Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(28))),
            child: Column(
              children: [
                Container(margin: const EdgeInsets.only(top: 12), width: 50, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(3))),
                const SizedBox(height: 20),
                Text(_t('Operator Reviews', 'آپریٹر کے جائزے', 'Operator Ke Reviews'), style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
                const SizedBox(height: 8),
                Text('+92 $operatorPhone', style: TextStyle(fontSize: 14, color: Colors.grey[500])),
                if (avgRating > 0)
                  Padding(padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      ...List.generate(avgRating.floor(), (i) => const Icon(Icons.star, size: 18, color: Color(0xFFF9A825))),
                      if (avgRating % 1 > 0) const Icon(Icons.star_half, size: 18, color: Color(0xFFF9A825)),
                      const SizedBox(width: 10),
                      Text('${avgRating.toStringAsFixed(1)} (${allReviews.length})', style: TextStyle(fontSize: 13, color: Colors.grey[600])),
                    ]),
                  ),
                const Divider(),
                Expanded(
                  child: allReviews.isEmpty
                      ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.star_outline, size: 60, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(_t('No reviews yet', 'ابھی کوئی جائزہ نہیں', 'Abhi koi review nahi'), style: TextStyle(fontSize: 16, color: Colors.grey[500])),
                  ]))
                      : ListView.builder(
                    controller: sc,
                    padding: const EdgeInsets.all(16),
                    itemCount: allReviews.length,
                    itemBuilder: (context, index) {
                      final rev = allReviews[index];
                      final reviewerName = _getFarmerNameByPhone(rev.fromPhone);
                      final cropName = _getCropNameForDeal(
                        _deals.firstWhere((d) => d.operatorPhone == operatorPhone && d.farmerPhone == rev.fromPhone, orElse: () => _deals.first).fasalInfoId,
                      );
                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF8F9FA), borderRadius: BorderRadius.circular(20)),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Container(width: 48, height: 48, decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.12), shape: BoxShape.circle),
                                child: Icon(Icons.person_rounded, size: 24, color: Colors.green[700])),
                            const SizedBox(width: 12),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(reviewerName, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isDark ? Colors.white : Colors.black)),
                              Text('+92 ${rev.fromPhone}', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                            ])),
                            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                              Text(_getFullDateTime(rev.createdAt), style: TextStyle(fontSize: 10, color: Colors.grey[500])),
                            ]),
                          ]),
                          const SizedBox(height: 10),
                          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(16)),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Icon(Icons.grass_rounded, size: 14, color: Colors.green[600]),
                              const SizedBox(width: 6),
                              Text(cropName, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.green[700])),
                            ]),
                          ),
                          const SizedBox(height: 10),
                          Row(children: [
                            ...List.generate(rev.rating.toInt(), (i) => const Icon(Icons.star, size: 16, color: Color(0xFFF9A825))),
                            if (rev.rating % 1 > 0) const Icon(Icons.star_half, size: 16, color: Color(0xFFF9A825)),
                          ]),
                          if (rev.comment.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Container(padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: isDark ? Colors.grey[800] : Colors.white, borderRadius: BorderRadius.circular(14)),
                              child: Row(children: [
                                Icon(Icons.format_quote_rounded, size: 16, color: Colors.grey[400]),
                                const SizedBox(width: 8),
                                Expanded(child: Text(rev.comment, style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic, color: isDark ? Colors.grey[300] : Colors.grey[700]))),
                              ]),
                            ),
                          ],
                        ]),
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
              title: Text(isEditing ? _t('Edit Review', 'جائزہ ترمیم کریں', 'Review Tarmeem Karein') : _t('Give Review', 'جائزہ دیں', 'Review Dein'),
                  textAlign: TextAlign.center),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.grass_rounded, size: 14, color: Colors.green[600]),
                      const SizedBox(width: 6),
                      Text(cropName, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.green[700])),
                    ]),
                  ),
                  const SizedBox(height: 12),
                  Text('+92 ${deal.operatorPhone}', style: const TextStyle(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 16),
                  Text(_t('Rating', 'ریٹنگ', 'Rating')),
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
      status == 'accepted' ? _t('✅ Deal accepted!', '✅ سودا قبول!', '✅ Deal qabool!') : _t('❌ Deal rejected', '❌ سودا مسترد', '❌ Deal reject'),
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
      child: Directionality(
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
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.green.shade500, Colors.green.shade700]), borderRadius: BorderRadius.circular(20)),
                      child: Row(children: [
                        const Icon(Icons.star_rate_rounded, size: 14, color: Colors.white),
                        const SizedBox(width: 4),
                        Text(operatorReviewsCount > 0 ? '${_t('Reviews', 'جائزے', 'Reviews')} ($operatorReviewsCount)' : _t('Reviews', 'جائزے', 'Reviews'), style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w500)),
                      ]),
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
                      Icon(_tab == 'pending' ? Icons.hourglass_empty_rounded : _tab == 'accepted' ? Icons.check_circle_outline_rounded : Icons.cancel_outlined,
                          size: 60, color: Colors.grey.withValues(alpha: 0.4)),
                      const SizedBox(height: 12),
                      Text(_tab == 'pending' ? _t('No pending deals', 'کوئی زیر التواء سودا نہیں', 'Koi pending deal nahi') :
                      _tab == 'accepted' ? _t('No accepted deals', 'کوئی منظور شدہ سودا نہیں', 'Koi accepted deal nahi') :
                      _t('No rejected deals', 'کوئی مسترد شدہ سودا نہیں', 'Koi rejected deal nahi'),
                          style: TextStyle(fontSize: 13, color: Colors.grey[500])),
                    ],
                  ),
                )
                    : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: filteredDeals.length,
                  itemBuilder: (context, index) {
                    final deal = filteredDeals[index];
                    final statusColor = deal.status == 'accepted' ? Colors.green : deal.status == 'rejected' ? Colors.red : Colors.orange;
                    final allReviews = _getAllReviewsAboutOperator(deal.operatorPhone);
                    final hasReviewed = _hasFarmerReviewedOperator(deal.operatorPhone);
                    final farmerReview = _getFarmerReviewForOperator(deal.operatorPhone);
                    final cropName = _getCropNameForDeal(deal.fasalInfoId);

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
                            Text(_t('Delete', 'حذف', 'Delete'), style: const TextStyle(color: Colors.white, fontSize: 11)),
                          ],
                        ),
                      ),
                      confirmDismiss: (_) async { _deleteDeal(deal); return false; },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8)],
                          border: Border.all(color: statusColor.withValues(alpha: 0.25), width: 1.5),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Header
                              Row(children: [
                                Container(padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                                    child: Icon(deal.status == 'accepted' ? Icons.check_circle_rounded : deal.status == 'rejected' ? Icons.cancel_rounded : Icons.pending_rounded,
                                        color: statusColor, size: 22)),
                                const SizedBox(width: 12),
                                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(cropName, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: isDark ? Colors.white : Colors.black)),
                                  Text('+92 ${deal.operatorPhone}', style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                                  Row(children: [
                                    Icon(Icons.access_time_rounded, size: 10, color: Colors.grey[500]),
                                    const SizedBox(width: 4),
                                    Text(_formatDateTime(deal.createdAt), style: TextStyle(fontSize: 9, color: Colors.grey[500])),
                                  ]),
                                ])),
                                Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                                    child: Text(deal.status == 'accepted' ? _t('Accepted', 'منظور', 'Accepted') :
                                    deal.status == 'rejected' ? _t('Rejected', 'مسترد', 'Rejected') : _t('Pending', 'زیر التواء', 'Pending'),
                                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: statusColor))),
                              ]),
                              // Rating Preview
                              if (deal.status == 'accepted' && allReviews.isNotEmpty)
                                Padding(padding: const EdgeInsets.only(top: 10),
                                    child: Row(children: [
                                      ...List.generate(5, (i) => Icon(i < (allReviews.fold(0.0, (s, r) => s + r.rating) / allReviews.length).floor() ? Icons.star : Icons.star_border,
                                          size: 11, color: const Color(0xFFF9A825))),
                                      const SizedBox(width: 6),
                                      Text('(${allReviews.length})', style: TextStyle(fontSize: 9, color: Colors.grey[500])),
                                    ])),
                              // Pending: Accept/Reject
                              if (deal.status == 'pending') ...[
                                const SizedBox(height: 14),
                                Row(children: [
                                  Expanded(child: OutlinedButton(onPressed: () => _update(deal.id, 'rejected'),
                                      style: OutlinedButton.styleFrom(foregroundColor: Colors.red, side: const BorderSide(color: Colors.red, width: 1.5),
                                          padding: const EdgeInsets.symmetric(vertical: 10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                                      child: Text(_t('Reject', 'مسترد', 'Reject')))),
                                  const SizedBox(width: 10),
                                  Expanded(child: ElevatedButton(onPressed: () => _update(deal.id, 'accepted'),
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(vertical: 10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                                      child: Text(_t('Accept', 'قبول', 'Accept')))),
                                ]),
                              ],
                              // Accepted: Reviews
                              if (deal.status == 'accepted') ...[
                                const SizedBox(height: 14),
                                Row(children: [
                                  Expanded(child: OutlinedButton.icon(
                                      onPressed: () => _viewAllOperatorReviews(deal.operatorPhone),
                                      icon: Icon(Icons.list_alt_rounded, size: 15, color: Colors.blue[600]),
                                      label: Text('${_t('View All', 'سب دیکھیں', 'Sab Dekhein')} (${allReviews.length})'),
                                      style: OutlinedButton.styleFrom(side: BorderSide(color: Colors.blue[600]!), padding: const EdgeInsets.symmetric(vertical: 10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))))),
                                  const SizedBox(width: 10),
                                  Expanded(child: hasReviewed
                                      ? OutlinedButton.icon(
                                      onPressed: () => _showGiveReviewDialog(deal),
                                      icon: Icon(Icons.edit_rounded, size: 15, color: Colors.amber[700]),
                                      label: Text(_t('Edit', 'ترمیم', 'Edit')),
                                      style: OutlinedButton.styleFrom(side: BorderSide(color: Colors.amber[700]!), padding: const EdgeInsets.symmetric(vertical: 10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))))
                                      : ElevatedButton.icon(
                                      onPressed: () => _showGiveReviewDialog(deal),
                                      icon: const Icon(Icons.star_rate_rounded, size: 15),
                                      label: Text(_t('Give Review', 'جائزہ دیں', 'Review Dein')),
                                      style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))))),
                                ]),
                                if (hasReviewed && farmerReview != null && farmerReview.comment.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Container(padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(color: Colors.amber.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
                                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                      Text(farmerReview.comment, maxLines: 2, overflow: TextOverflow.ellipsis,
                                          style: TextStyle(fontSize: 12, color: isDark ? Colors.white : Colors.black87)),
                                      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                                        Icon(Icons.access_time_rounded, size: 10, color: Colors.grey[500]),
                                        const SizedBox(width: 4),
                                        Text(_getFullDateTime(farmerReview.createdAt), style: TextStyle(fontSize: 9, color: Colors.grey[500])),
                                      ]),
                                    ]),
                                  ),
                                ],
                              ],
                              // Rejected: Info
                              if (deal.status == 'rejected') ...[
                                const SizedBox(height: 12),
                                Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
                                  child: Row(children: [
                                    Icon(Icons.info_outline_rounded, size: 14, color: Colors.red.shade400),
                                    const SizedBox(width: 8),
                                    Expanded(child: Text(_t('This deal was rejected', 'یہ سودا مسترد کر دیا گیا تھا', 'Yeh deal reject kar di gayi thi'),
                                        style: TextStyle(fontSize: 11, color: Colors.red.shade700))),
                                  ]),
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
    );
  }

  Widget _buildTab(String tabValue, String label, Color orange) {
    final isSelected = _tab == tabValue;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = tabValue),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? orange.withValues(alpha: 0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: isSelected ? orange : Colors.grey.withValues(alpha: 0.3), width: 1.5),
          ),
          child: Text(label, textAlign: TextAlign.center, style: TextStyle(color: isSelected ? orange : Colors.grey[600], fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500, fontSize: 13)),
        ),
      ),
    );
  }
}

// ============================================================
// FARMER PROFILE SCREEN
// ============================================================

class FarmerProfileScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final String farmerPhone;
  final String farmerName;
  final VoidCallback onLogout;
  final Function(String) onNameUpdated;

  const FarmerProfileScreen({
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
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
  String _cnic = '';
  String _address = '';
  File? _profilePic;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _selectedLang = widget.selectedLang;
    _name = widget.farmerName;
    languageNotifier.addListener(_onLangChange);
    _loadData();
  }

  void _onLangChange() {
    if (mounted) setState(() => _selectedLang = languageNotifier.value);
  }

  @override
  void dispose() {
    languageNotifier.removeListener(_onLangChange);
    super.dispose();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final picPath = prefs.getString('profile_pic');
    setState(() {
      _name = prefs.getString('name') ?? widget.farmerName;
      _cnic = prefs.getString('cnic') ?? '';
      _address = prefs.getString('address') ?? '';
      if (picPath != null && File(picPath).existsSync()) {
        _profilePic = File(picPath);
      }
    });
  }

  String _t(String en, String ur, String roman) {
    if (_selectedLang == 'ur') return ur;
    if (_selectedLang == 'roman_ur') return roman;
    return en;
  }

  bool get isUrdu => _selectedLang == 'ur';

  Future<void> _changeLang(String lang) async {
    await LanguageManager.changeLanguage(context, lang);
    setState(() => _selectedLang = lang);
  }

  Future<void> _pickProfilePic() async {
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_t('Select Source', 'ماخذ منتخب کریں', 'Source Choose Karein')),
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
        setState(() => _profilePic = File(picked.path));
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_t('✅ Profile photo updated!', '✅ تصویر اپ ڈیٹ!', '✅ Photo update!')),
          backgroundColor: Colors.green,
        ));
      }
    }
  }

  Future<void> _updateName() async {
    setState(() => _isUpdating = true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('name', _name);
    widget.onNameUpdated(_name);
    dataSyncNotifier.notifyDataChanged(screenName: 'FarmerProfileScreen');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(_t('Name updated!', 'نام اپ ڈیٹ ہو گیا!', 'Name updated!')),
      backgroundColor: Colors.green,
    ));
    setState(() => _isUpdating = false);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Directionality(
        textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: RefreshIndicator(
          onRefresh: _loadData,
          color: orange,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Profile Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark ? [const Color(0xFF7B3F00), const Color(0xFFF57C00)] : [const Color(0xFFF57C00), const Color(0xFFFF9800)],
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: orange.withValues(alpha: 0.3), blurRadius: 15, offset: const Offset(0, 5))],
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: _pickProfilePic,
                        child: Stack(
                          children: [
                            Container(
                              width: 70, height: 70,
                              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                              child: _profilePic != null ? ClipOval(child: Image.file(_profilePic!, fit: BoxFit.cover)) : const Icon(Icons.person_rounded, color: Colors.white, size: 38),
                            ),
                            Positioned(bottom: 0, right: 0,
                              child: Container(width: 22, height: 22,
                                  decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: orange, width: 1.5)),
                                  child: Icon(Icons.camera_alt_rounded, size: 12, color: orange)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: TextField(
                                  controller: TextEditingController(text: _name),
                                  onChanged: (v) => _name = v,
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                                  decoration: const InputDecoration(border: InputBorder.none, hintText: 'Name', hintStyle: TextStyle(color: Colors.white70)),
                                )),
                                if (_isUpdating) const SizedBox(width: 8, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                else IconButton(icon: const Icon(Icons.edit, color: Colors.white, size: 18), onPressed: _updateName),
                              ],
                            ),
                            Text('+92 ${widget.farmerPhone}', style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.85))),
                            if (_cnic.isNotEmpty) Text('CNIC: $_cnic', style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.8))),
                            if (_address.isNotEmpty) Text(_address, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.8))),
                            Container(margin: const EdgeInsets.only(top: 4), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(10)),
                              child: Text(_t('Farmer', 'کسان', 'Kisan'), style: const TextStyle(fontSize: 11, color: Colors.white)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const SizedBox(height: 24),
                // Language
                _section(_t('Language', 'زبان', 'Zabaan'), isDark),
                const SizedBox(height: 10),
                Container(padding: const EdgeInsets.all(14), decoration: _card(isDark),
                  child: Row(children: [
                    Expanded(child: _langChip('English', 'en', orange, isDark)),
                    const SizedBox(width: 8),
                    Expanded(child: _langChip('اردو', 'ur', orange, isDark)),
                    const SizedBox(width: 8),
                    Expanded(child: _langChip('Roman', 'roman_ur', orange, isDark)),
                  ]),
                ),
                const SizedBox(height: 20),
                // Theme
                _section(_t('Theme', 'تھیم', 'Theme'), isDark),
                const SizedBox(height: 10),
                ValueListenableBuilder<ThemeMode>(
                  valueListenable: themeNotifier,
                  builder: (_, mode, __) {
                    final dark = mode == ThemeMode.dark;
                    return GestureDetector(
                      onTap: toggleTheme,
                      child: Container(padding: const EdgeInsets.all(14), decoration: _card(isDark),
                        child: Row(children: [
                          Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: orange.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                              child: Icon(dark ? Icons.wb_sunny_rounded : Icons.nightlight_rounded, color: orange)),
                          const SizedBox(width: 12),
                          Expanded(child: Text(dark ? _t('Switch to Light', 'روشن تھیم', 'Light Theme') : _t('Switch to Dark', 'تاریک تھیم', 'Dark Theme'),
                              style: TextStyle(fontWeight: FontWeight.w600, color: isDark ? Colors.white : Colors.black))),
                          Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey[400]),
                        ]),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                // About
                _section(_t('About', 'معلومات', 'About'), isDark),
                const SizedBox(height: 10),
                Container(padding: const EdgeInsets.all(14), decoration: _card(isDark),
                  child: Column(children: [
                    _infoRow(Icons.agriculture_rounded, 'HarvestMate v1.0', isDark, orange),
                    const Divider(height: 20),
                    _infoRow(Icons.school_rounded, 'Riphah International University Sahiwal', isDark, orange),
                    const Divider(height: 20),
                    _infoRow(Icons.people_rounded, 'Fatima Saleem & Maham Arshad', isDark, orange),
                  ]),
                ),
                const SizedBox(height: 24),
                // Logout
                SizedBox(width: double.infinity, height: 52,
                  child: ElevatedButton.icon(
                    onPressed: widget.onLogout,
                    icon: const Icon(Icons.logout_rounded),
                    label: Text(_t('Logout', 'لاگ آؤٹ', 'Logout'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _section(String title, bool isDark) => Align(alignment: Alignment.centerLeft,
      child: Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.grey[700])));

  BoxDecoration _card(bool isDark) => BoxDecoration(
      color: isDark ? const Color(0xFF1E1E1E) : Colors.white, borderRadius: BorderRadius.circular(16),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)]);

  Widget _langChip(String label, String lang, Color primary, bool isDark) {
    final isSelected = _selectedLang == lang;
    return GestureDetector(
      onTap: () => _changeLang(lang),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? primary.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isSelected ? primary : Colors.grey.withValues(alpha: 0.3), width: 1.5),
        ),
        child: Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected ? primary : (isDark ? Colors.grey[400] : Colors.grey[700]))),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text, bool isDark, Color color) => Row(
    children: [
      Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, color: color, size: 18)),
      const SizedBox(width: 12),
      Expanded(child: Text(text, style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : Colors.grey[700]))),
    ],
  );
}