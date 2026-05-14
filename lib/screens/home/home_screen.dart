// lib/screens/home/home_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import '../../utils/language_manager.dart';
import '../../main.dart';
import '../login/role_selection_screen.dart';
import '../../db/database.dart';
import '../../db/database_instance.dart';
import '../farmers/farmers_screen.dart';
import '../workers/workers_screen.dart';
import '../jobs/jobs_screen.dart';
import '../profit/profit_screen.dart';
import '../farmer_payments/farmer_payments_screen.dart';
import '../settings/settings_screen.dart';
import '../operator/fasal_map_screen.dart';
import '../operator/operator_deals_screen.dart';
import 'package:flutter/services.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _currentIndex = 0;
  String _selectedLang = 'en';
  String _operatorPhone = '';
  String _operatorName = '';
  File? _profilePic;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnim;
  bool _isLoading = true;
  String? _error;

  final List<Map<String, dynamic>> _bottomNavItems = [
    {'icon': Icons.home_rounded, 'label': 'Home', 'labelUr': 'ہوم', 'labelRoman': 'Home'},
    {'icon': Icons.map_rounded, 'label': 'Fasal Map', 'labelUr': 'فصل کا نقشہ', 'labelRoman': 'Fasal Map'},
    {'icon': Icons.handshake_rounded, 'label': 'My Deals', 'labelUr': 'میرے سودے', 'labelRoman': 'Mere Saude'},
  ];

  final List<Map<String, dynamic>> _drawerItems = [
    {'icon': Icons.people_rounded, 'label': 'Farmers', 'labelUr': 'کسان', 'labelRoman': 'Kisan'},
    {'icon': Icons.engineering_rounded, 'label': 'Workers', 'labelUr': 'مزدور', 'labelRoman': 'Mazdoor'},
    {'icon': Icons.work_rounded, 'label': 'Jobs', 'labelUr': 'کام', 'labelRoman': 'Kaam'},
    {'icon': Icons.bar_chart_rounded, 'label': 'Profit', 'labelUr': 'منافع', 'labelRoman': 'Munafa'},
    {'icon': Icons.payments_rounded, 'label': 'Payments', 'labelUr': 'ادائیگیاں', 'labelRoman': 'Adaiygaan'},
    {'icon': Icons.settings_rounded, 'label': 'Settings', 'labelUr': 'ترتیبات', 'labelRoman': 'Settings'},
  ];

  String _getBottomNavLabel(int index) {
    final item = _bottomNavItems[index];
    if (_selectedLang == 'ur') return item['labelUr'];
    if (_selectedLang == 'roman_ur') return item['labelRoman'];
    return item['label'];
  }

  String _t(String en, String ur, String roman) {
    if (_selectedLang == 'ur') return ur;
    if (_selectedLang == 'roman_ur') return roman;
    return en;
  }

  bool get isUrdu => _selectedLang == 'ur';

  @override
  void initState() {
    super.initState();
    _loadData();
    _loadProfilePic();
    languageNotifier.addListener(_onLangChange);
    _fadeController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _fadeController, curve: Curves.easeIn));
    _fadeController.forward();
  }

  void _onLangChange() {
    if (mounted) setState(() => _selectedLang = languageNotifier.value);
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
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) {
        setState(() {
          _selectedLang = languageNotifier.value;
          _operatorPhone = prefs.getString('phone') ?? '';
          _operatorName = prefs.getString('name') ?? 'Operator';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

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

  // All screens wrapped with Scaffold that have their own AppBar and BottomNav
  // But we will use the main Scaffold's AppBar and BottomNav by pushing screens differently
  List<Widget> get _screens => [
    HomeDashboard(
      selectedLang: _selectedLang,
      t: _t,
      isUrdu: isUrdu,
      operatorPhone: _operatorPhone,
      operatorName: _operatorName,
      profilePic: _profilePic,
    ),
    const FasalMapScreen(),
    const OperatorDealsScreen(),
  ];

  // For drawer navigation - push new screens without losing main scaffold
  void _navigateToScreen(Widget screen) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(
              screen is FarmersScreen ? _t('Farmers', 'کسان', 'Kisan') :
              screen is WorkersScreen ? _t('Workers', 'مزدور', 'Mazdoor') :
              screen is JobsScreen ? _t('Jobs', 'کام', 'Kaam') :
              screen is ProfitScreen ? _t('Profit', 'منافع', 'Munafa') :
              screen is FarmerPaymentsScreen ? _t('Payments', 'ادائیگیاں', 'Adaiygaan') :
              _t('Settings', 'ترتیبات', 'Settings'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            centerTitle: true,
            elevation: 0,
            backgroundColor: const Color(0xFF2E7D32),
            foregroundColor: Colors.white,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              _buildLanguageSelector(context),
            ],
          ),
          body: screen,
        ),
      ),
    );
  }

  Widget _buildLanguageSelector(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final green = const Color(0xFF2E7D32);
    final lightGreen = const Color(0xFFC8E6C9);

    return Container(
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.15) : lightGreen,
        borderRadius: BorderRadius.circular(16),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedLang,
          dropdownColor: isDark ? const Color(0xFF2A2A2A) : Colors.white,
          icon: Icon(Icons.arrow_drop_down, color: isDark ? Colors.white : green, size: 18),
          style: TextStyle(color: isDark ? Colors.white : green, fontSize: 11),
          items: const [
            DropdownMenuItem(value: 'en', child: Row(children: [Text('🇬🇧', style: TextStyle(fontSize: 14)), SizedBox(width: 6), Text('EN', style: TextStyle(fontSize: 11))])),
            DropdownMenuItem(value: 'ur', child: Row(children: [Text('🇵🇰', style: TextStyle(fontSize: 14)), SizedBox(width: 6), Text('اردو', style: TextStyle(fontSize: 11))])),
            DropdownMenuItem(value: 'roman_ur', child: Row(children: [Text('🇵🇰', style: TextStyle(fontSize: 14)), SizedBox(width: 6), Text('Roman', style: TextStyle(fontSize: 11))])),
          ],
          onChanged: (value) {
            if (value != null) {
              languageNotifier.value = value;
              setState(() => _selectedLang = value);
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final green = const Color(0xFF2E7D32);
    final lightGreen = const Color(0xFFC8E6C9);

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
              _getBottomNavLabel(_currentIndex),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            centerTitle: true,
            elevation: 0,
            backgroundColor: green,
            foregroundColor: Colors.white,
            leading: Builder(
              builder: (context) => IconButton(
                icon: const Icon(Icons.menu_rounded, size: 22),
                onPressed: () => Scaffold.of(context).openDrawer(),
                tooltip: _t('Menu', 'مینو', 'Menu'),
              ),
            ),
            actions: [
              _buildLanguageSelector(context),
            ],
          ),
          drawer: Drawer(
            backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            width: 260,
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 40, 16, 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [green, green.withOpacity(0.8)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: Colors.white.withOpacity(0.2),
                        backgroundImage: _profilePic != null ? FileImage(_profilePic!) : null,
                        child: _profilePic == null
                            ? Icon(Icons.agriculture_rounded, size: 30, color: Colors.white)
                            : null,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _operatorName,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          '+92 $_operatorPhone',
                          style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.8)),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(16)),
                        child: Text(
                          _t('Operator', 'آپریٹر', 'Operator'),
                          style: const TextStyle(fontSize: 10, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    children: [
                      ..._drawerItems.map((item) {
                        final title = _selectedLang == 'ur' ? item['labelUr'] : (_selectedLang == 'roman_ur' ? item['labelRoman'] : item['label']);
                        return ListTile(
                          leading: Icon(item['icon'], color: green, size: 20),
                          title: Text(
                            title,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: isDark ? Colors.white : Colors.black87,
                              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                            ),
                          ),
                          dense: true,
                          onTap: () {
                            Navigator.pop(context);
                            final label = item['label'];
                            if (label == 'Farmers') {
                              _navigateToScreen(const FarmersScreen());
                            } else if (label == 'Workers') {
                              _navigateToScreen(const WorkersScreen());
                            } else if (label == 'Jobs') {
                              _navigateToScreen(const JobsScreen());
                            } else if (label == 'Profit') {
                              _navigateToScreen(const ProfitScreen());
                            } else if (label == 'Payments') {
                              _navigateToScreen(const FarmerPaymentsScreen());
                            } else if (label == 'Settings') {
                              _navigateToScreen(const SettingsScreen());
                            }
                          },
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        );
                      }),
                      const Divider(),
                      ListTile(
                        leading: Icon(Icons.logout_rounded, color: Colors.red, size: 20),
                        title: Text(
                          _t('Logout', 'لاگ آؤٹ', 'Logout'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Colors.red,
                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                          ),
                        ),
                        dense: true,
                        onTap: () {
                          Navigator.pop(context);
                          _logout();
                        },
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    'v1.0 | Riphah University',
                    style: TextStyle(fontSize: 9, color: Colors.grey[500]),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
          body: IndexedStack(
            index: _currentIndex,
            children: _screens,
          ),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: _navigate,
            type: BottomNavigationBarType.fixed,
            backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            selectedItemColor: green,
            unselectedItemColor: isDark ? Colors.grey[500] : Colors.grey[600],
            selectedLabelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            unselectedLabelStyle: const TextStyle(fontSize: 10),
            items: List.generate(_bottomNavItems.length, (index) {
              final label = _getBottomNavLabel(index);
              final icon = _bottomNavItems[index]['icon'] as IconData;
              return BottomNavigationBarItem(
                icon: Icon(icon, size: 22),
                activeIcon: Icon(icon, size: 24),
                label: label,
              );
            }),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// HOME DASHBOARD (Operator Home) - Full Language Support
// ============================================================

class HomeDashboard extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final String operatorPhone;
  final String operatorName;
  final File? profilePic;

  const HomeDashboard({
    super.key,
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.operatorPhone,
    required this.operatorName,
    this.profilePic,
  });

  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<HomeDashboard> {
  int _totalFarmers = 0;
  int _totalWorkers = 0;
  int _totalJobs = 0;
  int _completedJobs = 0;
  double _totalProfit = 0;
  double _totalIncome = 0;
  double _totalExpense = 0;
  bool _isLoading = true;
  List<Map<String, dynamic>> _recentJobs = [];

  String _getCropName(String enName) {
    if (widget.selectedLang == 'ur') {
      switch (enName) {
        case 'Wheat': return 'گندم';
        case 'Rice': return 'چاول';
        case 'Cotton': return 'کپاس';
        case 'Sugarcane': return 'گنا';
        case 'Corn': return 'مکئی';
        case 'Sunflower': return 'سورج مکھی';
        default: return enName;
      }
    } else if (widget.selectedLang == 'roman_ur') {
      switch (enName) {
        case 'Wheat': return 'Gandum';
        case 'Rice': return 'Chawal';
        case 'Cotton': return 'Kapas';
        case 'Sugarcane': return 'Ganna';
        case 'Corn': return 'Makai';
        case 'Sunflower': return 'Suraj Mukhi';
        default: return enName;
      }
    }
    return enName;
  }

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() => _isLoading = true);
    try {
      final farmers = await appDatabase.getAllFarmers(widget.operatorPhone);
      final workers = await appDatabase.getAllWorkers(widget.operatorPhone);
      final jobs = await appDatabase.getAllJobs(widget.operatorPhone);
      final allFarmers = await appDatabase.getAllFarmers(widget.operatorPhone);

      double totalProfit = 0;
      double totalIncome = 0;
      double totalExpense = 0;
      int completed = 0;
      List<Map<String, dynamic>> recent = [];

      for (final job in jobs) {
        totalProfit += job.netProfit;
        totalIncome += job.totalIncome;
        totalExpense += job.totalExpense;
        if (job.status == 'completed') completed++;

        final farmer = allFarmers.firstWhere(
              (f) => f.id == job.farmerId,
          orElse: () => Farmer(id: 0, userPhone: '', name: 'Unknown', phone: '', address: '', cnic: '', totalCredit: 0, totalDebit: 0, createdAt: DateTime.now()),
        );

        recent.add({
          'cropType': _getCropName(job.cropType),
          'farmerName': farmer.name,
          'profit': job.netProfit,
          'date': job.jobDate,
        });
      }

      recent.sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
      _recentJobs = recent.take(5).toList();

      setState(() {
        _totalFarmers = farmers.length;
        _totalWorkers = workers.length;
        _totalJobs = jobs.length;
        _completedJobs = completed;
        _totalProfit = totalProfit;
        _totalIncome = totalIncome;
        _totalExpense = totalExpense;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final green = const Color(0xFF2E7D32);

    return RefreshIndicator(
      onRefresh: _loadStats,
      color: green,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [green, const Color(0xFF43A047)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: green.withOpacity(0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 60, height: 60,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: ClipOval(
                      child: widget.profilePic != null
                          ? Image.file(widget.profilePic!, fit: BoxFit.cover)
                          : Icon(Icons.agriculture_rounded, size: 35, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.t('Welcome back!', 'خوش آمدید!', 'Khush Amdeed!'),
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withOpacity(0.8),
                            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                          ),
                        ),
                        Text(
                          widget.operatorName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            '+92 ${widget.operatorPhone}',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white.withOpacity(0.85),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      widget.t('Operator', 'آپریٹر', 'Operator'),
                      style: const TextStyle(fontSize: 10, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Statistics Section
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.analytics_rounded, color: green, size: 20),
                      const SizedBox(width: 6),
                      Text(
                        widget.t('Statistics', 'اعدادوشمار', 'Statistics'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : Colors.black87,
                          fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_isLoading)
                    const Center(child: CircularProgressIndicator())
                  else
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildStatBox(Icons.people_rounded, _totalFarmers.toString(), widget.t('Farmers', 'کسان', 'Kisan'), const Color(0xFF1976D2), isDark),
                          const SizedBox(width: 8),
                          _buildStatBox(Icons.engineering_rounded, _totalWorkers.toString(), widget.t('Workers', 'مزدور', 'Mazdoor'), const Color(0xFF7B1FA2), isDark),
                          const SizedBox(width: 8),
                          _buildStatBox(Icons.agriculture_rounded, _totalJobs.toString(), widget.t('Jobs', 'کام', 'Kaam'), green, isDark),
                          const SizedBox(width: 8),
                          _buildStatBox(Icons.check_circle_rounded, _completedJobs.toString(), widget.t('Completed', 'مکمل', 'Mukammal'), const Color(0xFF4CAF50), isDark),
                          const SizedBox(width: 8),
                          _buildStatBox(Icons.trending_up_rounded, 'Rs ${_totalIncome.toStringAsFixed(0)}', widget.t('Income', 'آمدن', 'Aamdani'), const Color(0xFF4CAF50), isDark),
                          const SizedBox(width: 8),
                          _buildStatBox(Icons.trending_down_rounded, 'Rs ${_totalExpense.toStringAsFixed(0)}', widget.t('Expense', 'خرچہ', 'Kharcha'), Colors.red, isDark),
                          const SizedBox(width: 8),
                          _buildStatBox(Icons.account_balance_wallet_rounded, 'Rs ${_totalProfit.toStringAsFixed(0)}', widget.t('Profit', 'منافع', 'Munafa'), green, isDark),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Quick Actions
            Text(
              widget.t('Quick Actions', 'فوری اقدامات', 'Quick Actions'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : Colors.black87,
                fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
              ),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.4,
              children: [
                _buildActionCard(Icons.people_rounded, const Color(0xFF1976D2), widget.t('Farmers', 'کسان', 'Kisan'), widget.t('Manage', 'منظم', 'Manage'), isDark, () {
                  _navigateToScreen(const FarmersScreen());
                }),
                _buildActionCard(Icons.engineering_rounded, const Color(0xFF7B1FA2), widget.t('Workers', 'مزدور', 'Mazdoor'), widget.t('Manage', 'منظم', 'Manage'), isDark, () {
                  _navigateToScreen(const WorkersScreen());
                }),
                _buildActionCard(Icons.agriculture_rounded, green, widget.t('Jobs', 'کام', 'Kaam'), widget.t('Manage', 'منظم', 'Manage'), isDark, () {
                  _navigateToScreen(const JobsScreen());
                }),
                _buildActionCard(Icons.bar_chart_rounded, const Color(0xFFF57C00), widget.t('Profit', 'منافع', 'Munafa'), widget.t('View', 'دیکھیں', 'Dekhein'), isDark, () {
                  _navigateToScreen(const ProfitScreen());
                }),
                _buildActionCard(Icons.payments_rounded, const Color(0xFF9C27B0), widget.t('Payments', 'ادائیگیاں', 'Payments'), widget.t('View', 'دیکھیں', 'Dekhein'), isDark, () {
                  _navigateToScreen(const FarmerPaymentsScreen());
                }),
                _buildActionCard(Icons.settings_rounded, Colors.grey, widget.t('Settings', 'ترتیبات', 'Settings'), widget.t('Manage', 'منظم', 'Manage'), isDark, () {
                  _navigateToScreen(const SettingsScreen());
                }),
              ],
            ),
            const SizedBox(height: 20),

            // Recent Jobs
            Row(
              children: [
                Icon(Icons.history_rounded, color: green, size: 20),
                const SizedBox(width: 6),
                Text(
                  widget.t('Recent Jobs', 'حالیہ کام', 'Haalia Kaam'),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.black87,
                    fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_recentJobs.isEmpty)
              Container(
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Icon(Icons.inbox_rounded, size: 50, color: Colors.grey.withOpacity(0.4)),
                    const SizedBox(height: 10),
                    Text(
                      widget.t('No jobs yet', 'ابھی کوئی کام نہیں', 'Abhi koi kaam nahi'),
                      style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                    ),
                  ],
                ),
              )
            else
              ..._recentJobs.map((job) => _buildRecentJobCard(job, isDark, green)),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _navigateToScreen(Widget screen) {
    String title = '';
    if (screen is FarmersScreen) title = widget.t('Farmers', 'کسان', 'Kisan');
    else if (screen is WorkersScreen) title = widget.t('Workers', 'مزدور', 'Mazdoor');
    else if (screen is JobsScreen) title = widget.t('Jobs', 'کام', 'Kaam');
    else if (screen is ProfitScreen) title = widget.t('Profit', 'منافع', 'Munafa');
    else if (screen is FarmerPaymentsScreen) title = widget.t('Payments', 'ادائیگیاں', 'Adaiygaan');
    else if (screen is SettingsScreen) title = widget.t('Settings', 'ترتیبات', 'Settings');

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            centerTitle: true,
            elevation: 0,
            backgroundColor: const Color(0xFF2E7D32),
            foregroundColor: Colors.white,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              Container(
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark ? Colors.white.withOpacity(0.15) : const Color(0xFFC8E6C9),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: widget.selectedLang,
                    dropdownColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF2A2A2A) : Colors.white,
                    icon: Icon(Icons.arrow_drop_down, color: Theme.of(context).brightness == Brightness.dark ? Colors.white : const Color(0xFF2E7D32), size: 18),
                    style: TextStyle(color: Theme.of(context).brightness == Brightness.dark ? Colors.white : const Color(0xFF2E7D32), fontSize: 11),
                    items: const [
                      DropdownMenuItem(value: 'en', child: Row(children: [Text('🇬🇧', style: TextStyle(fontSize: 14)), SizedBox(width: 6), Text('EN', style: TextStyle(fontSize: 11))])),
                      DropdownMenuItem(value: 'ur', child: Row(children: [Text('🇵🇰', style: TextStyle(fontSize: 14)), SizedBox(width: 6), Text('اردو', style: TextStyle(fontSize: 11))])),
                      DropdownMenuItem(value: 'roman_ur', child: Row(children: [Text('🇵🇰', style: TextStyle(fontSize: 14)), SizedBox(width: 6), Text('Roman', style: TextStyle(fontSize: 11))])),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        languageNotifier.value = value;
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
          body: screen,
        ),
      ),
    );
  }

  Widget _buildStatBox(IconData icon, String value, String label, Color color, bool isDark) {
    return Container(
      width: 95,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black87,
            ),
            textAlign: TextAlign.center,
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 8,
              color: Colors.grey[500],
              fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard(IconData icon, Color color, String title, String subtitle, bool isDark, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.1),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
          border: Border.all(color: color.withOpacity(0.15)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 9,
                color: Colors.grey[500],
                fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentJobCard(Map<String, dynamic> job, bool isDark, Color green) {
    final profit = job['profit'] as double;
    final isProfit = profit >= 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 4,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.agriculture_rounded, color: green, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  job['cropType'],
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: isDark ? Colors.white : Colors.black87,
                    fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                ),
                Text(
                  job['farmerName'],
                  style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isProfit ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Rs ${profit.toStringAsFixed(0)}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isProfit ? Colors.green : Colors.red,
              ),
            ),
          ),
        ],
      ),
    );
  }
}