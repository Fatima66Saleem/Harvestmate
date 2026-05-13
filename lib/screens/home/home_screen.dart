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

  List<String> _getNavTitles() {
    if (_selectedLang == 'ur') {
      return ['ہوم', 'کسان', 'مزدور', 'کام', 'منافع', 'ادائیگیاں', 'فصل کا نقشہ', 'میرے سودے', 'ترتیبات'];
    } else if (_selectedLang == 'roman_ur') {
      return ['Home', 'Kisan', 'Mazdoor', 'Kaam', 'Munafa', 'Adaiyagiyan', 'Fasal Map', 'Mere Saude', 'Settings'];
    }
    return ['Home', 'Farmers', 'Workers', 'Jobs', 'Profit', 'Payments', 'Fasal Map', 'My Deals', 'Settings'];
  }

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
          _selectedLang = prefs.getString('language') ?? 'en';
          _operatorPhone = prefs.getString('phone') ?? '';
          _operatorName = prefs.getString('name') ?? 'Operator';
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
    HomeDashboard(
      selectedLang: _selectedLang,
      t: _t,
      isUrdu: isUrdu,
      operatorPhone: _operatorPhone,
      operatorName: _operatorName,
      profilePic: _profilePic,
      onNavigate: _navigate,
    ),
    const FarmersScreen(),
    const WorkersScreen(),
    const JobsScreen(),
    const ProfitScreen(),
    const FarmerPaymentsScreen(),
    const FasalMapScreen(),
    const OperatorDealsScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final green = const Color(0xFF2E7D32);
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
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.agriculture_rounded,
                    size: 20,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'HarvestMate',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  '🌾',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            centerTitle: true,
            elevation: 0,
            backgroundColor: green,
            foregroundColor: Colors.white,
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
                    gradient: LinearGradient(colors: [green, green.withValues(alpha: 0.8)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                        backgroundImage: _profilePic != null ? FileImage(_profilePic!) : null,
                        child: _profilePic == null
                            ? Icon(Icons.agriculture_rounded, size: 35, color: Colors.white)
                            : null,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _operatorName,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      Text(
                        '+92 $_operatorPhone',
                        style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.8)),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20)),
                        child: Text(
                          _t('Operator', 'آپریٹر', 'Operator'),
                          style: const TextStyle(fontSize: 11, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    children: List.generate(9, (i) {
                      final icons = [
                        Icons.home_outlined,
                        Icons.people_outline,
                        Icons.engineering_outlined,
                        Icons.agriculture_outlined,
                        Icons.bar_chart_outlined,
                        Icons.payments_outlined,
                        Icons.map_outlined,
                        Icons.history_outlined,
                        Icons.settings_outlined,
                      ];
                      final selIcons = [
                        Icons.home_rounded,
                        Icons.people_rounded,
                        Icons.engineering_rounded,
                        Icons.agriculture_rounded,
                        Icons.bar_chart_rounded,
                        Icons.payments_rounded,
                        Icons.map_rounded,
                        Icons.history_rounded,
                        Icons.settings_rounded,
                      ];
                      final isSelected = _currentIndex == i;
                      return ListTile(
                        leading: Icon(
                          isSelected ? selIcons[i] : icons[i],
                          color: isSelected ? green : (isDark ? Colors.grey[400] : Colors.grey[600]),
                          size: 22,
                        ),
                        title: Text(
                          navTitles[i],
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                            color: isSelected ? green : (isDark ? Colors.white : Colors.black),
                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                          ),
                        ),
                        selected: isSelected,
                        selectedTileColor: green.withValues(alpha: 0.1),
                        onTap: () { _navigate(i); Navigator.pop(context); },
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      );
                    }),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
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
                          const Icon(Icons.agriculture_rounded, size: 12, color: Color(0xFF2E7D32)),
                          const SizedBox(width: 4),
                          Text(
                            'HarvestMate 🌾',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: green,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'v1.0 | Riphah International University',
                        style: TextStyle(fontSize: 9, color: Colors.grey[500]),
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
// HOME DASHBOARD (Operator Home) - COMPLETE FIXED
// ============================================================

class HomeDashboard extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final String operatorPhone;
  final String operatorName;
  final File? profilePic;
  final Function(int) onNavigate;

  const HomeDashboard({
    super.key,
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.operatorPhone,
    required this.operatorName,
    this.profilePic,
    required this.onNavigate,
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
          'cropType': job.cropType,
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

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays > 365) return '${(diff.inDays / 365).floor()}y';
    if (diff.inDays > 30) return '${(diff.inDays / 30).floor()}M';
    if (diff.inDays > 0) return '${diff.inDays}d';
    if (diff.inHours > 0) return '${diff.inHours}h';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m';
    return 'Now';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final green = const Color(0xFF2E7D32);

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: RefreshIndicator(
        onRefresh: _loadStats,
        color: green,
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
                    colors: isDark ? [const Color(0xFF1B5E20), const Color(0xFF2E7D32)] : [const Color(0xFF2E7D32), const Color(0xFF43A047)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [BoxShadow(color: green.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8))],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 70, height: 70,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: ClipOval(
                        child: widget.profilePic != null
                            ? Image.file(widget.profilePic!, fit: BoxFit.cover)
                            : Icon(Icons.agriculture_rounded, size: 45, color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.t('Welcome back!', 'خوش آمدید!', 'Khush Amdeed!'),
                            style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.8), fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null),
                          ),
                          Text(
                            widget.operatorName,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(Icons.phone_rounded, size: 14, color: Colors.white.withValues(alpha: 0.8)),
                              const SizedBox(width: 6),
                              Text(
                                '+92 ${widget.operatorPhone}',
                                style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.85)),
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
                        widget.t('Operator', 'آپریٹر', 'Operator'),
                        style: const TextStyle(fontSize: 11, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Statistics Section
              Container(
                padding: const EdgeInsets.all(16),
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
                        Icon(Icons.analytics_rounded, color: green, size: 22),
                        const SizedBox(width: 8),
                        Text(
                          widget.t('Statistics', 'اعدادوشمار', 'Statistics'),
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_isLoading)
                      const Center(child: CircularProgressIndicator())
                    else
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildStatBox(Icons.people_rounded, _totalFarmers.toString(), widget.t('Farmers', 'کسان', 'Kisan'), const Color(0xFF1976D2), isDark),
                            const SizedBox(width: 12),
                            _buildStatBox(Icons.engineering_rounded, _totalWorkers.toString(), widget.t('Workers', 'مزدور', 'Mazdoor'), const Color(0xFF7B1FA2), isDark),
                            const SizedBox(width: 12),
                            _buildStatBox(Icons.agriculture_rounded, _totalJobs.toString(), widget.t('Jobs', 'کام', 'Kaam'), const Color(0xFF2E7D32), isDark),
                            const SizedBox(width: 12),
                            _buildStatBox(Icons.check_circle_rounded, _completedJobs.toString(), widget.t('Completed', 'مکمل', 'Mukammal'), Colors.green, isDark),
                            const SizedBox(width: 12),
                            _buildStatBox(Icons.trending_up_rounded, 'Rs ${_totalIncome.toStringAsFixed(0)}', widget.t('Income', 'آمدن', 'Aamdani'), Colors.green, isDark),
                            const SizedBox(width: 12),
                            _buildStatBox(Icons.trending_down_rounded, 'Rs ${_totalExpense.toStringAsFixed(0)}', widget.t('Expense', 'خرچہ', 'Kharcha'), Colors.red, isDark),
                            const SizedBox(width: 12),
                            _buildStatBox(Icons.account_balance_wallet_rounded, 'Rs ${_totalProfit.toStringAsFixed(0)}', widget.t('Profit', 'منافع', 'Munafa'), green, isDark),
                          ],
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Quick Actions
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.t('Quick Actions', 'فوری اقدامات', 'Quick Actions'),
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1A1A1A), fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null),
                  ),
                  const SizedBox(height: 16),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: 1.2,
                    children: [
                      _buildActionCard(Icons.people_rounded, const Color(0xFF1976D2), widget.t('Farmers', 'کسان', 'Kisan'), widget.t('Manage', 'منظم', 'Manage'), isDark, () => widget.onNavigate(1)),
                      _buildActionCard(Icons.engineering_rounded, const Color(0xFF7B1FA2), widget.t('Workers', 'مزدور', 'Mazdoor'), widget.t('Manage', 'منظم', 'Manage'), isDark, () => widget.onNavigate(2)),
                      _buildActionCard(Icons.agriculture_rounded, const Color(0xFF2E7D32), widget.t('Jobs', 'کام', 'Kaam'), widget.t('Manage', 'منظم', 'Manage'), isDark, () => widget.onNavigate(3)),
                      _buildActionCard(Icons.bar_chart_rounded, const Color(0xFFF57C00), widget.t('Profit', 'منافع', 'Munafa'), widget.t('View', 'دیکھیں', 'Dekhein'), isDark, () => widget.onNavigate(4)),
                      _buildActionCard(Icons.payments_rounded, const Color(0xFF9C27B0), widget.t('Payments', 'ادائیگیاں', 'Payments'), widget.t('View', 'دیکھیں', 'Dekhein'), isDark, () => widget.onNavigate(5)),
                      _buildActionCard(Icons.map_rounded, green, widget.t('Fasal Map', 'فصل کا نقشہ', 'Fasal Map'), widget.t('View', 'دیکھیں', 'Dekhein'), isDark, () => widget.onNavigate(6)),
                      _buildActionCard(Icons.history_rounded, const Color(0xFFF9A825), widget.t('My Deals', 'میرے سودے', 'Mere Saude'), widget.t('View', 'دیکھیں', 'Dekhein'), isDark, () => widget.onNavigate(7)),
                      _buildActionCard(Icons.settings_rounded, Colors.grey, widget.t('Settings', 'ترتیبات', 'Settings'), widget.t('Manage', 'منظم', 'Manage'), isDark, () => widget.onNavigate(8)),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Recent Jobs Section
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.history_rounded, color: green, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        widget.t('Recent Jobs', 'حالیہ کام', 'Haalia Kaam'),
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_isLoading)
                    const Center(child: CircularProgressIndicator())
                  else if (_recentJobs.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(40),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        children: [
                          Icon(Icons.inbox_rounded, size: 64, color: Colors.grey.withValues(alpha: 0.4)),
                          const SizedBox(height: 12),
                          Text(
                            widget.t('No jobs yet', 'ابھی کوئی کام نہیں', 'Abhi koi kaam nahi'),
                            style: TextStyle(color: Colors.grey[500]),
                          ),
                        ],
                      ),
                    )
                  else
                    ..._recentJobs.map((job) => _buildRecentJobCard(job, isDark, green)),
                ],
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatBox(IconData icon, String value, String label, Color color, bool isDark) {
    return Container(
      width: 100,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black),
            textAlign: TextAlign.center,
          ),
          Text(
            label,
            style: TextStyle(fontSize: 10, color: Colors.grey[500]),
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
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: color.withValues(alpha: 0.12), blurRadius: 8, offset: const Offset(0, 4))],
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1A1A1A), fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(fontSize: 10, color: Colors.grey[500], fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null),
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
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: green.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.agriculture_rounded, color: green, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  job['cropType'],
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: isDark ? Colors.white : Colors.black),
                ),
                Text(
                  job['farmerName'],
                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isProfit ? Colors.green.withValues(alpha: 0.1) : Colors.red.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'Rs ${profit.toStringAsFixed(0)}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: isProfit ? Colors.green : Colors.red,
              ),
            ),
          ),
        ],
      ),
    );
  }
}