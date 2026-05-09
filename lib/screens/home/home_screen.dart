import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../../utils/language_manager.dart';
import '../farmers/farmers_screen.dart';
import '../workers/workers_screen.dart';
import '../jobs/jobs_screen.dart';
import '../profit/profit_screen.dart';
import '../farmer_payments/farmer_payments_screen.dart';
import '../settings/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../db/database_instance.dart';
import '../../db/database.dart';
import '../operator/fasal_map_screen.dart';
import '../operator/operator_deals_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  String _selectedLang = 'en';
  String _userPhone = '';
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _loadLanguage();
    _loadUserPhone();
  }

  Future<void> _loadLanguage() async {
    final lang = await LanguageManager.getSavedLanguage();
    setState(() => _selectedLang = lang);
  }

  Future<void> _loadUserPhone() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _userPhone = prefs.getString('phone') ?? '');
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(_t('Exit App', 'ایپ بند کریں', 'App Band Karein')),
        content: Text(_t('Are you sure?', 'کیا آپ یقین رکھتے ہیں؟', 'Kya aap sure hain?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_t('No', 'نہیں', 'Nahi'))),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), style: ElevatedButton.styleFrom(backgroundColor: Colors.red), child: Text(_t('Yes', 'ہاں', 'Haan'))),
        ],
      ),
    );
    return shouldExit ?? false;
  }

  List<Widget> get _screens => [
    HomeDashboard(selectedLang: _selectedLang, t: _t, userPhone: _userPhone),
    const FarmersScreen(),
    const WorkersScreen(),
    const JobsScreen(),
    const ProfitScreen(),
    const FarmerPaymentsScreen(),
    const FasalMapScreen(),
    const OperatorDealsScreen(),
    SettingsScreen(),
  ];

  void _navigateTo(int index) {
    setState(() => _currentIndex = index);
    _scaffoldKey.currentState?.closeDrawer();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (!didPop) {
          final shouldPop = await _onWillPop();
          if (shouldPop && mounted) {
            Navigator.of(context).pop();
          }
        }
      },
      child: Scaffold(
        key: _scaffoldKey,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.menu_rounded),
            onPressed: () => _scaffoldKey.currentState?.openDrawer(),
          ),
          title: const Text(
            'HarvestMate 🌾',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          centerTitle: true,
          elevation: 0,
        ),
        drawer: Drawer(
          child: Container(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                DrawerHeader(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [const Color(0xFF2E7D32), const Color(0xFF43A047)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      const Text(
                        '🌾',
                        style: TextStyle(fontSize: 40),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'HarvestMate',
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        _t('Farm Management App', 'فارم مینجمنٹ ایپ', 'Farm Management App'),
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12),
                      ),
                    ],
                  ),
                ),
                _drawerItem(Icons.home_rounded, _t('Home', 'ہوم', 'Ghar'), 0),
                _drawerItem(Icons.people_rounded, _t('Farmers', 'کسان', 'Kisan'), 1),
                _drawerItem(Icons.engineering_rounded, _t('Workers', 'مزدور', 'Mazdoor'), 2),
                _drawerItem(Icons.agriculture_rounded, _t('Jobs', 'کام', 'Kaam'), 3),
                _drawerItem(Icons.bar_chart_rounded, _t('Profit', 'منافع', 'Munafa'), 4),
                _drawerItem(Icons.payments_rounded, _t('Payments', 'ادائیگیاں', 'Payments'), 5),
                _drawerItem(Icons.map_rounded, _t('Fasal Map', 'فصل کا نقشہ', 'Fasal Map'), 6),
                _drawerItem(Icons.history_rounded, _t('My Deals', 'میرے سودے', 'Mere Saude'), 7),
                _drawerItem(Icons.settings_rounded, _t('Settings', 'ترتیبات', 'Settings'), 8),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    _t('v1.0 | Riphah International University', 'v1.0 | رفاہ انٹرنیشنل یونیورسٹی', 'v1.0 | Riphah International University'),
                    style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
        body: IndexedStack(
          index: _currentIndex,
          children: _screens,
        ),
      ),
    );
  }

  Widget _drawerItem(IconData icon, String title, int index) {
    final isSelected = _currentIndex == index;
    final primary = Theme.of(context).colorScheme.primary;

    return ListTile(
      leading: Icon(icon, color: isSelected ? primary : Colors.grey[500]),
      title: Text(
        title,
        style: TextStyle(
          color: isSelected ? primary : null,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
      trailing: isSelected ? Icon(Icons.check_rounded, color: primary, size: 18) : null,
      selected: isSelected,
      onTap: () => _navigateTo(index),
    );
  }
}

// ── Home Dashboard ─────────────────────────────────────────────────────────
class HomeDashboard extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final String userPhone;

  const HomeDashboard({
    super.key,
    required this.selectedLang,
    required this.t,
    required this.userPhone,
  });

  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<HomeDashboard> {
  bool get isUrdu => widget.selectedLang == 'ur';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    if (widget.userPhone.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    return StreamBuilder<List<Farmer>>(
      stream: appDatabase.watchAllFarmers(widget.userPhone),
      builder: (context, farmerSnap) {
        return StreamBuilder<List<Worker>>(
          stream: appDatabase.watchAllWorkers(widget.userPhone),
          builder: (context, workerSnap) {
            return StreamBuilder<List<Job>>(
              stream: appDatabase.watchAllJobs(widget.userPhone),
              builder: (context, jobSnap) {
                final farmers = farmerSnap.data ?? [];
                final workers = workerSnap.data ?? [];
                final jobs = jobSnap.data ?? [];

                double totalNetProfit = 0;
                double totalIncome = 0;
                double totalExpense = 0;
                int completedJobs = 0;

                for (final job in jobs) {
                  totalNetProfit += job.netProfit;
                  totalIncome += job.totalIncome;
                  totalExpense += job.totalExpense;
                  if (job.status == 'completed') completedJobs++;
                }

                final recentJobs = jobs.length > 3 ? jobs.sublist(jobs.length - 3) : jobs;

                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Hero Card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isDark ? [const Color(0xFF1B5E20), const Color(0xFF2E7D32)] : [const Color(0xFF2E7D32), const Color(0xFF66BB6A)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [BoxShadow(color: primary.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8))],
                        ),
                        child: Column(
                          children: [
                            const Text(
                              '🌾',
                              style: TextStyle(fontSize: 50),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              widget.t('Welcome to HarvestMate!', 'ہارویسٹ میٹ میں خوش آمدید!', 'HarvestMate mein Khush Amdeed!'),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _statChip(widget.t('Jobs', 'کام', 'Kaam'), jobs.length.toString(), Icons.agriculture_rounded),
                                _statChip(widget.t('Profit', 'منافع', 'Munafa'), 'Rs ${totalNetProfit.toStringAsFixed(0)}', Icons.trending_up_rounded),
                                _statChip(widget.t('Farmers', 'کسان', 'Kisan'), farmers.length.toString(), Icons.people_rounded),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Stats Grid
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.3,
                        children: [
                          _statCard(widget.t('Farmers', 'کسان', 'Kisan'), farmers.length.toString(), Icons.people_rounded, const Color(0xFF1976D2), isDark),
                          _statCard(widget.t('Workers', 'مزدور', 'Mazdoor'), workers.length.toString(), Icons.engineering_rounded, const Color(0xFF7B1FA2), isDark),
                          _statCard(widget.t('Completed', 'مکمل', 'Mukammal'), completedJobs.toString(), Icons.check_circle_rounded, Colors.green, isDark),
                          _statCard(widget.t('Income', 'آمدن', 'Aamdani'), 'Rs ${totalIncome.toStringAsFixed(0)}', Icons.arrow_upward_rounded, Colors.green, isDark),
                          _statCard(widget.t('Expense', 'خرچہ', 'Kharcha'), 'Rs ${totalExpense.toStringAsFixed(0)}', Icons.arrow_downward_rounded, Colors.red, isDark),
                          _statCard(widget.t('Net Profit', 'خالص منافع', 'Net Munafa'), 'Rs ${totalNetProfit.toStringAsFixed(0)}', Icons.account_balance_wallet_rounded, primary, isDark),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Recent Jobs
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            widget.t('Recent Jobs', 'حالیہ کام', 'Haalia Kaam'),
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1A1A1A)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      if (recentJobs.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(40),
                          decoration: BoxDecoration(color: isDark ? const Color(0xFF1E1E1E) : Colors.white, borderRadius: BorderRadius.circular(20)),
                          child: Column(
                            children: [
                              Icon(Icons.inbox_rounded, size: 64, color: Colors.grey.withValues(alpha: 0.4)),
                              const SizedBox(height: 12),
                              Text(widget.t('No jobs yet', 'ابھی کوئی کام نہیں', 'Abhi koi kaam nahi'), style: TextStyle(color: Colors.grey[500])),
                            ],
                          ),
                        )
                      else
                        ...recentJobs.reversed.map((job) {
                          final farmer = farmers.firstWhere(
                                (f) => f.id == job.farmerId,
                            orElse: () => Farmer(
                              id: 0,
                              userPhone: '',
                              name: 'Unknown',
                              phone: '',
                              address: '',
                              cnic: '',
                              totalCredit: 0,
                              totalDebit: 0,
                              createdAt: DateTime.now(),
                            ),
                          );
                          return _jobCard(job, farmer, isDark);
                        }),
                      const SizedBox(height: 16),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _statChip(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 22),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 9), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)],
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
          Text(title, style: TextStyle(fontSize: 10, color: Colors.grey[500]), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _jobCard(Job job, Farmer farmer, bool isDark) {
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
            decoration: BoxDecoration(color: const Color(0xFF2E7D32).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.agriculture_rounded, color: Color(0xFF2E7D32), size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(job.cropType, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: isDark ? Colors.white : Colors.black)),
                Text(farmer.name, style: TextStyle(fontSize: 11, color: Colors.grey[500])),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: job.netProfit >= 0 ? Colors.green.withValues(alpha: 0.1) : Colors.red.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'Rs ${job.netProfit.toStringAsFixed(0)}',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: job.netProfit >= 0 ? Colors.green : Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}