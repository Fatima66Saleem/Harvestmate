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
import '../operator/qr_generator_screen.dart';

// ============================================================
// CUSTOM SCAFFOLD WITH DRAWER FOR ALL SCREENS
// ============================================================

class CustomScaffold extends StatefulWidget {
  final Widget body;
  final String title;
  final String operatorPhone;
  final String operatorName;
  final File? profilePic;
  final VoidCallback onLangChange;
  final Function(String) onScreenChange;
  final String currentScreen;

  const CustomScaffold({
    super.key,
    required this.body,
    required this.title,
    required this.operatorPhone,
    required this.operatorName,
    this.profilePic,
    required this.onLangChange,
    required this.onScreenChange,
    this.currentScreen = 'Home',
  });

  @override
  State<CustomScaffold> createState() => _CustomScaffoldState();
}

class _CustomScaffoldState extends State<CustomScaffold> {
  late String _currentScreen;
  late String _currentLang;

  @override
  void initState() {
    super.initState();
    _currentScreen = widget.currentScreen;
    _currentLang = languageNotifier.value;
    // Listen to language changes
    languageNotifier.addListener(_onLanguageChange);
  }

  void _onLanguageChange() {
    if (mounted) {
      setState(() {
        _currentLang = languageNotifier.value;
      });
      widget.onLangChange();
    }
  }

  @override
  void dispose() {
    languageNotifier.removeListener(_onLanguageChange);
    super.dispose();
  }

  String _getDisplayText(String en, String ur, String roman) {
    if (_currentLang == 'ur') return ur;
    if (_currentLang == 'roman') return roman;
    return en;
  }

  bool get isUrdu => _currentLang == 'ur';
  bool get isRoman => _currentLang == 'roman';

  final List<Map<String, dynamic>> _drawerItems = [
    {'icon': Icons.home_rounded, 'label': 'Home', 'labelUr': 'ہوم', 'labelRoman': 'Home'},
    {'icon': Icons.people_rounded, 'label': 'Farmers', 'labelUr': 'کسان', 'labelRoman': 'Kisan'},
    {'icon': Icons.engineering_rounded, 'label': 'Workers', 'labelUr': 'مزدور', 'labelRoman': 'Mazdoor'},
    {'icon': Icons.agriculture_rounded, 'label': 'Jobs', 'labelUr': 'کام', 'labelRoman': 'Kaam'},
    {'icon': Icons.bar_chart_rounded, 'label': 'Profit', 'labelUr': 'منافع', 'labelRoman': 'Munaafa'},
    {'icon': Icons.payments_rounded, 'label': 'Payments', 'labelUr': 'ادائیگیاں', 'labelRoman': 'Adaigiyein'},
    {'icon': Icons.map_rounded, 'label': 'Fasal Map', 'labelUr': 'فصل کا نقشہ', 'labelRoman': 'Fasal Ka Naqsha'},
    {'icon': Icons.handshake_rounded, 'label': 'My Deals', 'labelUr': 'میرے سودے', 'labelRoman': 'Meray Sauday'},
    {'icon': Icons.qr_code_rounded, 'label': 'Business QR', 'labelUr': 'بزنس کیو آر', 'labelRoman': 'Business QR'},  // <-- ADD THIS
    {'icon': Icons.settings_rounded, 'label': 'Settings', 'labelUr': 'ترتیبات', 'labelRoman': 'Tarteebat'},
  ];

  void _navigateToScreen(BuildContext context, String label, String title) {
    if (_currentScreen == label) {
      Navigator.pop(context);
      return;
    }

    setState(() => _currentScreen = label);
    widget.onScreenChange(label);

    Widget screenWidget;
    if (label == 'Home') {
      screenWidget = HomeDashboard(
        operatorPhone: widget.operatorPhone,
        operatorName: widget.operatorName,
        profilePic: widget.profilePic,
        onScreenChange: (screen) {
          if (mounted) {
            setState(() => _currentScreen = screen);
            widget.onScreenChange(screen);
          }
        },
      );
    } else if (label == 'Farmers') {
      screenWidget = const FarmersScreen();
    } else if (label == 'Workers') {
      screenWidget = const WorkersScreen();
    } else if (label == 'Jobs') {
      screenWidget = const JobsScreen();
    } else if (label == 'Profit') {
      screenWidget = const ProfitScreen();
    } else if (label == 'Payments') {
      screenWidget = const FarmerPaymentsScreen();
    } else if (label == 'Fasal Map') {
      screenWidget = const FasalMapScreen();
    } else if (label == 'My Deals') {
      screenWidget = const OperatorDealsScreen();
    } else if (label == 'Business QR') {  // <-- ADD THIS
      screenWidget = QRGeneratorScreen(
        operatorPhone: widget.operatorPhone,
        operatorName: widget.operatorName,
        profilePic: widget.profilePic,
      );
    } else {
      screenWidget = const SettingsScreen();
    }

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => CustomScaffold(
          body: screenWidget,
          title: title,
          operatorPhone: widget.operatorPhone,
          operatorName: widget.operatorName,
          profilePic: widget.profilePic,
          onLangChange: widget.onLangChange,
          onScreenChange: widget.onScreenChange,
          currentScreen: label,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(0.3, 0);
          const end = Offset.zero;
          const curve = Curves.easeInOutCubic;
          var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          var offsetAnimation = animation.drive(tween);
          return SlideTransition(position: offsetAnimation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  Widget _buildLanguageToggle() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final green = const Color(0xFF2E7D32);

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
                _currentLang == 'en' ? '🇬🇧' : (_currentLang == 'ur' ? '🇵🇰' : '🇮🇳'),
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(width: 6),
              Text(
                _currentLang == 'en' ? 'EN' : (_currentLang == 'ur' ? 'اردو' : 'ROM'),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.white),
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
                value == 'ur' ? '✅ زبان تبدیل ہو گئی! اردو' :
                value == 'roman' ? '✅ Language changed to Roman Urdu!' :
                '✅ Language changed to English!',
              ),
              backgroundColor: green,
              duration: const Duration(seconds: 1),
              behavior: SnackBarBehavior.floating,
            ),
          );
        },
        itemBuilder: (context) => [
          const PopupMenuItem(value: 'en', child: Row(children: [Text('🇬🇧'), SizedBox(width: 12), Text('English')])),
          const PopupMenuItem(value: 'ur', child: Row(children: [Text('🇵🇰'), SizedBox(width: 12), Text('اردو')])),
          const PopupMenuItem(value: 'roman', child: Row(children: [Text('🇮🇳'), SizedBox(width: 12), Text('Roman Urdu')])),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final green = const Color(0xFF2E7D32);

    return WillPopScope(
      onWillPop: () async {
        if (_currentScreen != 'Home') {
          _navigateToScreen(context, 'Home', _getDisplayText('Dashboard', 'ڈیش بورڈ', 'Dashboard'));
          return false;
        }
        return await _showExitDialog(context);
      },
      child: Directionality(
        textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          appBar: AppBar(
            title: Text(
              widget.title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
            centerTitle: true,
            elevation: 0,
            backgroundColor: green,
            foregroundColor: Colors.white,
            leading: Builder(
              builder: (context) => IconButton(
                icon: const Icon(Icons.menu_rounded, size: 28),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
            actions: [
              _buildLanguageToggle(),
            ],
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
                    gradient: LinearGradient(colors: [green, green.withOpacity(0.8)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Hero(
                        tag: 'profileHero',
                        child: CircleAvatar(
                          radius: 40,
                          backgroundColor: Colors.white.withOpacity(0.2),
                          backgroundImage: widget.profilePic != null ? FileImage(widget.profilePic!) : null,
                          child: widget.profilePic == null
                              ? Icon(Icons.agriculture_rounded, size: 40, color: Colors.white)
                              : null,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        child: Text(
                          widget.operatorName,
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Container(
                          child: Text(
                            '+92 ${widget.operatorPhone}',
                            style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.8)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
                        child: Text(
                          _getDisplayText('Operator', 'آپریٹر', 'Operator'),
                          style: const TextStyle(fontSize: 13, color: Colors.white),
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
                      ..._drawerItems.map((item) {
                        final title = _getDisplayText(item['label'], item['labelUr'], item['labelRoman']);
                        final isSelected = _currentScreen == item['label'];
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(vertical: 2),
                          decoration: BoxDecoration(
                            color: isSelected ? green.withOpacity(0.1) : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            leading: Icon(item['icon'],
                              color: isSelected ? green : (isDark ? Colors.white70 : Colors.grey[700]),
                              size: 24,
                            ),
                            title: Text(
                              title,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                                color: isSelected ? green : (isDark ? Colors.white70 : Colors.grey[800]),
                                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () {
                              _navigateToScreen(context, item['label'], title);
                            },
                          ),
                        );
                      }),
                      const Divider(height: 24, thickness: 1),
                      ListTile(
                        leading: Icon(Icons.logout_rounded, color: Colors.red.withOpacity(0.8), size: 24),
                        title: Text(
                          _getDisplayText('Logout', 'لاگ آؤٹ', 'Logout'),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: Colors.red.withOpacity(0.8),
                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                          ),
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          _logout(context);
                        },
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'v2.0 | HarvestMate',
                    style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
          body: widget.body,
        ),
      ),
    );
  }

  Future<bool> _showExitDialog(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_getDisplayText('Exit App', 'ایپ سے باہر جائیں', 'Exit App'),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        content: Text(_getDisplayText('Do you want to exit the app?', 'کیا آپ ایپ سے باہر جانا چاہتے ہیں؟', 'Kya aap app se bahar jana chahte hain?'),
            style: const TextStyle(fontSize: 16)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(_getDisplayText('Cancel', 'منسوخ', 'Cancel'),
                  style: const TextStyle(fontSize: 15))),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              child: Text(_getDisplayText('Exit', 'باہر جائیں', 'Exit'),
                  style: const TextStyle(fontSize: 15))),
        ],
      ),
    );
    if (result == true) {
      SystemNavigator.pop();
    }
    return false;
  }

  Future<void> _logout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_getDisplayText('Logout', 'لاگ آؤٹ', 'Logout'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        content: Text(_getDisplayText('Are you sure?', 'کیا آپ یقین رکھتے ہیں؟', 'Kya app yaqeen rakhtay hain?'), style: const TextStyle(fontSize: 16)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_getDisplayText('Cancel', 'منسوخ', 'Cancel'), style: const TextStyle(fontSize: 15))),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white), child: Text(_getDisplayText('Logout', 'لاگ آؤٹ', 'Logout'), style: const TextStyle(fontSize: 15))),
        ],
      ),
    );
    if (confirm == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('phone');
      await prefs.remove('role');
      await prefs.remove('name');
      if (context.mounted) {
        Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const RoleSelectionScreen()), (route) => false);
      }
    }
  }
}

// ============================================================
// HOME SCREEN
// ============================================================

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _operatorPhone = '';
  String _operatorName = '';
  File? _profilePic;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
    _loadProfilePic();
  }

  Future<void> _loadProfilePic() async {
    final prefs = await SharedPreferences.getInstance();
    final picPath = prefs.getString('profile_pic');
    if (picPath != null && File(picPath).existsSync()) {
      if (mounted) setState(() => _profilePic = File(picPath));
    }
  }

  Future<void> _loadData() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) {
        setState(() {
          _operatorPhone = prefs.getString('phone') ?? '';
          _operatorName = prefs.getString('name') ?? 'Operator';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  String _getDisplayText(String en, String ur, String roman) {
    final lang = languageNotifier.value;
    if (lang == 'ur') return ur;
    if (lang == 'roman') return roman;
    return en;
  }

  bool get isUrdu => languageNotifier.value == 'ur';
  bool get isRoman => languageNotifier.value == 'roman';

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 20),
              Text(_getDisplayText('Loading...', 'لوڈ ہو رہا ہے...', 'Loading...'), style: const TextStyle(fontSize: 16)),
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
              const Icon(Icons.error_outline, size: 56, color: Colors.red),
              const SizedBox(height: 20),
              Text(_getDisplayText('Error loading data', 'ڈیٹا لوڈ کرنے میں خرابی', 'Error loading data'), style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 20),
              ElevatedButton(onPressed: _loadData, child: Text(_getDisplayText('Retry', 'دوبارہ کوشش کریں', 'Retry'), style: const TextStyle(fontSize: 15))),
            ],
          ),
        ),
      );
    }

    return CustomScaffold(
      body: HomeDashboard(
        operatorPhone: _operatorPhone,
        operatorName: _operatorName,
        profilePic: _profilePic,
        onScreenChange: (screen) {},
      ),
      title: _getDisplayText('Dashboard', 'ڈیش بورڈ', 'Dashboard'),
      operatorPhone: _operatorPhone,
      operatorName: _operatorName,
      profilePic: _profilePic,
      onLangChange: () {
        setState(() {});
      },
      onScreenChange: (screen) {},
      currentScreen: 'Home',
    );
  }
}

// ============================================================
// HOME DASHBOARD
// ============================================================

class HomeDashboard extends StatefulWidget {
  final String operatorPhone;
  final String operatorName;
  final File? profilePic;
  final Function(String)? onScreenChange;

  const HomeDashboard({
    super.key,
    required this.operatorPhone,
    required this.operatorName,
    this.profilePic,
    this.onScreenChange,
  });

  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<HomeDashboard> with SingleTickerProviderStateMixin {
  int _totalFarmers = 0;
  int _totalWorkers = 0;
  int _totalJobs = 0;
  int _completedJobs = 0;
  double _totalProfit = 0;
  double _totalIncome = 0;
  double _totalExpense = 0;
  bool _isLoading = true;
  List<Map<String, dynamic>> _recentJobs = [];
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  bool get isUrdu => languageNotifier.value == 'ur';
  bool get isRoman => languageNotifier.value == 'roman';

  String _getDisplayText(String en, String ur, String roman) {
    final lang = languageNotifier.value;
    if (lang == 'ur') return ur;
    if (lang == 'roman') return roman;
    return en;
  }

  void _onLanguageChange() {
    if (mounted) {
      setState(() {});
      _loadStats();
    }
  }

  @override
  void initState() {
    super.initState();
    languageNotifier.addListener(_onLanguageChange);
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(parent: _fadeController, curve: Curves.easeInOutCubic);
    _fadeController.forward();
    _loadStats();
  }

  @override
  void dispose() {
    languageNotifier.removeListener(_onLanguageChange);
    _fadeController.dispose();
    super.dispose();
  }

  String _getCropName(String enName) {
    final lang = languageNotifier.value;
    if (lang == 'ur') {
      switch (enName) {
        case 'Wheat': return 'گندم';
        case 'Rice': return 'چاول';
        case 'Cotton': return 'کپاس';
        case 'Sugarcane': return 'گنا';
        case 'Corn': return 'مکئی';
        case 'Sunflower': return 'سورج مکھی';
        default: return enName;
      }
    } else if (lang == 'roman') {
      switch (enName) {
        case 'Wheat': return 'Gandum';
        case 'Rice': return 'Chawal';
        case 'Cotton': return 'Kapaas';
        case 'Sugarcane': return 'Ganna';
        case 'Corn': return 'Makai';
        case 'Sunflower': return 'Sooraj Mukhi';
        default: return enName;
      }
    }
    return enName;
  }

  Future<void> _loadStats() async {
    if (!mounted) return;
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
      _recentJobs = recent.take(6).toList();

      if (mounted) {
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
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final green = const Color(0xFF2E7D32);
    final primaryGreen = const Color(0xFF388E3C);
    final lightGreen = const Color(0xFF4CAF50);
    final darkGreen = const Color(0xFF1B5E20);

    return Directionality(
      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: RefreshIndicator(
        onRefresh: _loadStats,
        color: green,
        child: FadeTransition(
          opacity: _fadeAnimation,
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
                      child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
                    );
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [primaryGreen, lightGreen, darkGreen],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: green.withOpacity(0.4),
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
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: widget.profilePic != null
                                ? Image.file(widget.profilePic!, fit: BoxFit.cover)
                                : Icon(Icons.agriculture_rounded, size: 42, color: Colors.white),
                          ),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.waving_hand, color: Colors.white.withOpacity(0.9), size: 18),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      _getDisplayText('Welcome back!', 'خوش آمدید!', 'Welcome back!'),
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.white.withOpacity(0.9),
                                        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.operatorName,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  letterSpacing: 0.5,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.phone, size: 12, color: Colors.white.withOpacity(0.8)),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          '+92 ${widget.operatorPhone}',
                                          style: const TextStyle(fontSize: 13, color: Colors.white),
                                          overflow: TextOverflow.ellipsis,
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

                // Statistics Section
                TweenAnimationBuilder(
                  tween: Tween<double>(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 700),
                  builder: (context, double value, child) {
                    return Transform.translate(
                      offset: Offset(0, 20 * (1 - value.clamp(0.0, 1.0))),
                      child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isDark
                            ? [const Color(0xFF1E1E1E), const Color(0xFF2A2A2A)]
                            : [Colors.white, const Color(0xFFF8F9FA)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                      border: Border.all(
                        color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: green.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(Icons.analytics_rounded, color: green, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              _getDisplayText('Statistics', 'اعدادوشمار', 'Statistics'),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: isDark ? Colors.white : Colors.black87,
                                letterSpacing: -0.3,
                                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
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
                            child: Row(
                              children: [
                                _buildEnhancedStatBox(Icons.people_rounded, _totalFarmers.toString(), _getDisplayText('Farmers', 'کسان', 'Kisan'), const Color(0xFF1976D2), isDark),
                                const SizedBox(width: 10),
                                _buildEnhancedStatBox(Icons.engineering_rounded, _totalWorkers.toString(), _getDisplayText('Workers', 'مزدور', 'Mazdoor'), const Color(0xFF7B1FA2), isDark),
                                const SizedBox(width: 10),
                                _buildEnhancedStatBox(Icons.agriculture_rounded, _totalJobs.toString(), _getDisplayText('Jobs', 'کام', 'Kaam'), green, isDark),
                                const SizedBox(width: 10),
                                _buildEnhancedStatBox(Icons.check_circle_rounded, _completedJobs.toString(), _getDisplayText('Completed', 'مکمل', 'Mukammal'), const Color(0xFF4CAF50), isDark),
                                const SizedBox(width: 10),
                                _buildEnhancedStatBox(Icons.trending_up_rounded, 'Rs ${(_totalIncome).toStringAsFixed(0)}', _getDisplayText('Income', 'آمدن', 'Aamadan'), const Color(0xFF4CAF50), isDark),
                                const SizedBox(width: 10),
                                _buildEnhancedStatBox(Icons.trending_down_rounded, 'Rs ${(_totalExpense).toStringAsFixed(0)}', _getDisplayText('Expense', 'خرچہ', 'Kharcha'), Colors.red, isDark),
                                const SizedBox(width: 10),
                                _buildEnhancedStatBox(Icons.account_balance_wallet_rounded, 'Rs ${(_totalProfit).toStringAsFixed(0)}', _getDisplayText('Profit', 'منافع', 'Munaafa'), Colors.orange, isDark),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Quick Actions
                TweenAnimationBuilder(
                  tween: Tween<double>(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 800),
                  builder: (context, double value, child) {
                    return Transform.scale(
                      scale: value.clamp(0.0, 1.0),
                      child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
                    );
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: green.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(Icons.flash_on_rounded, color: green, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            _getDisplayText('Quick Actions', 'فوری اقدامات', 'Quick Actions'),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white : Colors.black87,
                              letterSpacing: -0.3,
                              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          int crossAxisCount = constraints.maxWidth > 600 ? 4 : 2;
                          double aspectRatio = constraints.maxWidth > 600 ? 1.2 : 1.1;

                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: crossAxisCount,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: aspectRatio,
                            ),
                            itemCount: 8,
                            itemBuilder: (context, index) {
                              final actions = [
                                {'icon': Icons.people_rounded, 'color': const Color(0xFF1976D2), 'title': _getDisplayText('Farmers', 'کسان', 'Kisan'), 'subtitle': _getDisplayText('Manage Records', 'ریکارڈز منظم کریں', 'Manage Records'), 'screen': const FarmersScreen(), 'label': 'Farmers'},
                                {'icon': Icons.engineering_rounded, 'color': const Color(0xFF7B1FA2), 'title': _getDisplayText('Workers', 'مزدور', 'Mazdoor'), 'subtitle': _getDisplayText('Track Workforce', 'ورک فورس ٹریک کریں', 'Track Workforce'), 'screen': const WorkersScreen(), 'label': 'Workers'},
                                {'icon': Icons.agriculture_rounded, 'color': green, 'title': _getDisplayText('Jobs', 'کام', 'Kaam'), 'subtitle': _getDisplayText('Manage Tasks', 'کاموں کا انتظام', 'Manage Tasks'), 'screen': const JobsScreen(), 'label': 'Jobs'},
                                {'icon': Icons.bar_chart_rounded, 'color': const Color(0xFFF57C00), 'title': _getDisplayText('Profit', 'منافع', 'Munaafa'), 'subtitle': _getDisplayText('View Analytics', 'تجزیہ دیکھیں', 'View Analytics'), 'screen': const ProfitScreen(), 'label': 'Profit'},
                                {'icon': Icons.payments_rounded, 'color': const Color(0xFF9C27B0), 'title': _getDisplayText('Payments', 'ادائیگیاں', 'Payments'), 'subtitle': _getDisplayText('Track Dues', 'واجبات ٹریک کریں', 'Track Dues'), 'screen': const FarmerPaymentsScreen(), 'label': 'Payments'},
                                {'icon': Icons.map_rounded, 'color': const Color(0xFF00BCD4), 'title': _getDisplayText('Fasal Map', 'فصل کا نقشہ', 'Fasal Map'), 'subtitle': _getDisplayText('Crop Locations', 'فصل کے مقامات', 'Crop Locations'), 'screen': const FasalMapScreen(), 'label': 'Fasal Map'},
                                {'icon': Icons.handshake_rounded, 'color': const Color(0xFF795548), 'title': _getDisplayText('My Deals', 'میرے سودے', 'My Deals'), 'subtitle': _getDisplayText('Active Agreements', 'فعال معاہدے', 'Active Agreements'), 'screen': const OperatorDealsScreen(), 'label': 'My Deals'},
                                {'icon': Icons.settings_rounded, 'color': const Color(0xFF607D8B), 'title': _getDisplayText('Settings', 'ترتیبات', 'Settings'), 'subtitle': _getDisplayText('App Preferences', 'ایپ کی ترجیحات', 'App Preferences'), 'screen': const SettingsScreen(), 'label': 'Settings'},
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
                                child: _buildEnhancedActionCard(
                                    action['icon'] as IconData,
                                    action['color'] as Color,
                                    action['title'] as String,
                                    action['subtitle'] as String,
                                    isDark,
                                        () => _navigateToScreen(
                                        context,
                                        action['screen'] as Widget,
                                        action['title'] as String,
                                        action['label'] as String
                                    )
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Recent Jobs
                TweenAnimationBuilder(
                  tween: Tween<double>(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 900),
                  builder: (context, double value, child) {
                    return Transform.translate(
                      offset: Offset(0, 30 * (1 - value.clamp(0.0, 1.0))),
                      child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
                    );
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: green.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(Icons.history_rounded, color: green, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            _getDisplayText('Recent Jobs', 'حالیہ کام', 'Recent Jobs'),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white : Colors.black87,
                              letterSpacing: -0.3,
                              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (_isLoading)
                        const Center(child: CircularProgressIndicator())
                      else if (_recentJobs.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(40),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: isDark
                                  ? [const Color(0xFF1E1E1E), const Color(0xFF2A2A2A)]
                                  : [Colors.white, const Color(0xFFF8F9FA)],
                            ),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05)),
                          ),
                          child: Column(
                            children: [
                              Icon(Icons.inbox_rounded, size: 60, color: Colors.grey.withOpacity(0.4)),
                              const SizedBox(height: 16),
                              Text(
                                _getDisplayText('No jobs yet', 'ابھی کوئی کام نہیں', 'No jobs yet'),
                                style: TextStyle(fontSize: 16, color: Colors.grey[500]),
                              ),
                            ],
                          ),
                        )
                      else
                        ..._recentJobs.asMap().entries.map((entry) {
                          int index = entry.key;
                          var job = entry.value;
                          return TweenAnimationBuilder(
                            tween: Tween<double>(begin: 0, end: 1),
                            duration: Duration(milliseconds: 400 + (index * 120)),
                            curve: Curves.easeOutCubic,
                            builder: (context, double value, child) {
                              return Transform.translate(
                                offset: Offset(-30 * (1 - value.clamp(0.0, 1.0)), 0),
                                child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
                              );
                            },
                            child: _buildEnhancedJobCard(job, isDark, green),
                          );
                        }),
                    ],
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

  void _navigateToScreen(BuildContext context, Widget screen, String title, String label) {
    if (widget.onScreenChange != null) {
      widget.onScreenChange!(label);
    }

    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => CustomScaffold(
          body: screen,
          title: title,
          operatorPhone: widget.operatorPhone,
          operatorName: widget.operatorName,
          profilePic: widget.profilePic,
          onLangChange: () {},
          onScreenChange: (screenName) {
            if (widget.onScreenChange != null) {
              widget.onScreenChange!(screenName);
            }
          },
          currentScreen: label,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeInOutCubic;
          var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          var offsetAnimation = animation.drive(tween);
          return SlideTransition(position: offsetAnimation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  Widget _buildEnhancedStatBox(IconData icon, String value, String label, Color color, bool isDark) {
    return Container(
      width: 105,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF2A2A2A), const Color(0xFF1E1E1E)]
              : [Colors.white, const Color(0xFFF8F9FA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.15)),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color.withOpacity(0.15), color.withOpacity(0.05)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black87,
              letterSpacing: -0.5,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey[500],
              fontWeight: FontWeight.w500,
              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildEnhancedActionCard(IconData icon, Color color, String title, String subtitle, bool isDark, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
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
              color: color.withOpacity(0.15),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color.withOpacity(0.15), color.withOpacity(0.05)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(icon, color: color, size: 32),
            ),
            const SizedBox(height: 10),
            Flexible(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                  letterSpacing: -0.3,
                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 4),
            Flexible(
              child: Text(
                subtitle,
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
    );
  }

  Widget _buildEnhancedJobCard(Map<String, dynamic> job, bool isDark, Color green) {
    final profit = job['profit'] as double;
    final isProfit = profit >= 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.05),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [green.withOpacity(0.15), green.withOpacity(0.05)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Icons.agriculture_rounded, color: green, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  job['cropType'],
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: isDark ? Colors.white : Colors.black87,
                    letterSpacing: -0.3,
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.person_outline, size: 12, color: Colors.grey[500]),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        job['farmerName'],
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
              gradient: LinearGradient(
                colors: isProfit
                    ? [Colors.green.withOpacity(0.15), Colors.green.withOpacity(0.05)]
                    : [Colors.red.withOpacity(0.15), Colors.red.withOpacity(0.05)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isProfit ? Colors.green.withOpacity(0.3) : Colors.red.withOpacity(0.3),
              ),
            ),
            child: Column(
              children: [
                Text(
                  isProfit ? '📈' : '📉',
                  style: const TextStyle(fontSize: 12),
                ),
                Text(
                  'Rs ${profit.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isProfit ? Colors.green : Colors.red,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}