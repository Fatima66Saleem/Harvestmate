import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../db/database_instance.dart';
import '../../utils/data_sync_notifier.dart';
import '../../utils/language_manager.dart';
import '../../utils/profile_pic_manager.dart';
import '../../utils/ui_constants.dart';
import '../../utils/format_helper.dart';
import '../../utils/farmer_balance_helper.dart';
import '../../utils/auth_session.dart';
import '../../utils/session_helper.dart';
import '../../utils/phone_session.dart';
import '../farmer_payments/farmer_payments_screen.dart';
import '../farmers/farmers_screen.dart';
import '../jobs/jobs_screen.dart';
import '../operator/fasal_map_screen.dart';
import '../operator/operator_deals_screen.dart';
import '../operator/operator_calendar_screen.dart';
import '../operator/qr_generator_screen.dart';
import '../profit/profit_screen.dart';
import '../shared/harvestmate_qr_scanner_screen.dart';
import '../settings/settings_screen.dart';
import '../workers/workers_screen.dart';
import '../maintenance/maintenance_screen.dart';
import '../../widgets/language_menu_button.dart';
import '../../widgets/weather_widget.dart';
import '../../services/live_location_service.dart';

// ============================================================
// HELPERS
// ============================================================

class HapticHelper {
  static void light() {
    try {
      HapticFeedback.lightImpact();
    } catch (_) {}
  }

  static void select() {
    try {
      HapticFeedback.selectionClick();
    } catch (_) {}
  }
}

String _tr(String en, String ur, String roman, [String? lang]) {
  final l = lang ?? languageNotifier.value;
  if (l == 'ur') return ur;
  if (l == 'roman') return roman;
  return en;
}

// ============================================================
// MAIN SHELL
// ============================================================

class MainShell extends StatefulWidget {
  final String operatorPhone;
  final String operatorName;
  final File? profilePic;

  const MainShell({
    super.key,
    required this.operatorPhone,
    required this.operatorName,
    this.profilePic,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _currentIndex = 0;
  File? _profilePic;
  late String _lang;
  final _dashboardKey = GlobalKey<_HomeDashboardState>();

  @override
  void initState() {
    super.initState();
    _lang = languageNotifier.value;
    languageNotifier.addListener(_onLangChange);
    dataSyncNotifier.addListener(_onDataSync);
    WidgetsBinding.instance.addObserver(this);
    _profilePic = widget.profilePic;
    _loadProfilePic();
    LiveLocationService().startTracking();
  }

  @override
  void dispose() {
    LiveLocationService().stopTracking();
    WidgetsBinding.instance.removeObserver(this);
    languageNotifier.removeListener(_onLangChange);
    dataSyncNotifier.removeListener(_onDataSync);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      dataSyncNotifier.manualSync();
    }
  }

  void _onDataSync() {
    _loadProfilePic();
    _dashboardKey.currentState?.refresh();
  }

  void _onLangChange() {
    if (mounted) setState(() => _lang = languageNotifier.value);
  }

  Future<void> _loadProfilePic() async {
    final pic = await ProfilePicManager.loadForRole(
      'operator',
      widget.operatorPhone,
    );
    if (mounted) setState(() => _profilePic = pic);
  }

  String tr(String en, String ur, String roman) => _tr(en, ur, roman, _lang);

  bool get isUrdu => _lang == 'ur';

  static const _navItems = [
    (icon: Icons.home_rounded, label: 'Home', ur: 'ہوم', ro: 'Home'),
    (icon: Icons.people_rounded, label: 'Farmers', ur: 'کسان', ro: 'Kisan'),
    (icon: Icons.agriculture_rounded, label: 'Jobs', ur: 'کام', ro: 'Kaam'),
    (
      icon: Icons.bar_chart_rounded,
      label: 'Profit',
      ur: 'منافع',
      ro: 'Munaafa',
    ),
    (icon: Icons.apps_rounded, label: 'More', ur: 'مزید', ro: 'Mazeed'),
  ];

  String get _title {
    return switch (_currentIndex) {
      0 => tr('Home', 'ہوم', 'Home'),
      1 => tr('Farmers', 'کسان', 'Kisan'),
      2 => tr('Jobs', 'نوکریاں', 'Nokriyan'),
      3 => tr('Financials', 'مالیات', 'Maaliyat'),
      _ => 'HarvestMate',
    };
  }

  void _openScreen(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  void _showMoreSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final items = [
      (
        icon: Icons.engineering_rounded,
        color: UIConstants.purple,
        label: tr('Workers', 'مزدور', 'Mazdoor'),
        screen: const WorkersScreen(),
      ),
      (
        icon: Icons.payments_rounded,
        color: const Color(0xFF9C27B0),
        label: tr('Payments', 'ادائیگیاں', 'Payments'),
        screen: const FarmerPaymentsScreen(),
      ),
      (
        icon: Icons.map_rounded,
        color: const Color(0xFF00BCD4),
        label: tr('Fasal Map', 'فصل کا نقشہ', 'Fasal Map'),
        screen: const FasalMapScreen(),
      ),
      (
        icon: Icons.handshake_rounded,
        color: const Color(0xFF795548),
        label: tr('My Deals', 'میرے سودے', 'My Deals'),
        screen: const OperatorDealsScreen(),
      ),
      (
        icon: Icons.calendar_month_rounded,
        color: const Color(0xFFE91E63),
        label: tr('Calendar', 'کیلنڈر', 'Calendar'),
        screen: const OperatorCalendarScreen(),
      ),
      (
        icon: Icons.build_circle_rounded,
        color: const Color(0xFFE65100),
        label: tr('Maintenance', 'دیکھ بھال', 'Maintenance'),
        screen: const MaintenanceScreen(),
      ),
      (
        icon: Icons.qr_code_scanner_rounded,
        color: const Color(0xFF00897B),
        label: tr('Scan QR', 'QR سکین', 'QR Scan'),
        screen: HarvestMateQrScannerScreen(operatorPhone: widget.operatorPhone),
      ),
      (
        icon: Icons.qr_code_rounded,
        color: const Color(0xFF0288D1),
        label: tr('Business QR', 'بزنس کیو آر', 'Business QR'),
        screen: QRGeneratorScreen(
          operatorPhone: widget.operatorPhone,
          operatorName: widget.operatorName,
          profilePic: _profilePic,
        ),
      ),
      (
        icon: Icons.settings_rounded,
        color: const Color(0xFF607D8B),
        label: tr('Settings', 'ترتیبات', 'Settings'),
        screen: const SettingsScreen(),
      ),
    ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final bottomInset = MediaQuery.viewPaddingOf(ctx).bottom;
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.85,
          ),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 48,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[400],
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: UIConstants.green.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.apps_rounded,
                          color: UIConstants.green,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          tr('More Features', 'مزید خدمات', 'Mazeed Features'),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.9,
                        ),
                    itemCount: items.length,
                    itemBuilder: (_, i) {
                      final item = items[i];
                      return Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            HapticHelper.light();
                            Navigator.pop(ctx);
                            if (item.icon == Icons.qr_code_scanner_rounded) {
                              openHarvestMateQrScanFlow(
                                context,
                                operatorPhone: widget.operatorPhone,
                              );
                            } else {
                              _openScreen(item.screen);
                            }
                          },
                          borderRadius: BorderRadius.circular(20),
                          child: Ink(
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF2A2A2A)
                                  : item.color.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: item.color.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: item.color.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(
                                    item.icon,
                                    color: item.color,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  child: Text(
                                    item.label,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? Colors.white70
                                          : Colors.black87,
                                    ),
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _logout();
                      },
                      icon: const Icon(Icons.logout, color: UIConstants.red),
                      label: Text(
                        tr('Logout', 'لاگ آؤٹ', 'Logout'),
                        style: const TextStyle(
                          color: UIConstants.red,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(
                          color: UIConstants.red.withValues(alpha: 0.35),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _bottomNav() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return NavigationBar(
      selectedIndex: _currentIndex,
      onDestinationSelected: (index) {
        HapticHelper.select();
        if (index == 4) {
          _showMoreSheet();
          return;
        }
        setState(() => _currentIndex = index);
        if (index == 0) _dashboardKey.currentState?.refresh();
      },
      backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      indicatorColor: UIConstants.green.withValues(alpha: 0.15),
      labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
      destinations: _navItems
          .map(
            (item) => NavigationDestination(
              icon: Icon(item.icon),
              selectedIcon: Icon(item.icon, color: UIConstants.green),
              label: tr(item.label, item.ur, item.ro),
            ),
          )
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (_currentIndex != 0) {
          setState(() => _currentIndex = 0);
          return;
        }
        if (await _showExitDialog()) {
          SystemNavigator.pop();
        }
      },
      child: Directionality(
        textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: isDark
              ? const Color(0xFF121212)
              : const Color(0xFFF5F8F5),
          appBar: AppBar(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Colors.white,
            title: Text(
              _title,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            centerTitle: true,
            elevation: 0,
            actions: const [LanguageMenuButton()],
          ),
          body: IndexedStack(
            index: _currentIndex.clamp(0, 3),
            children: [
              HomeDashboard(
                key: _dashboardKey,
                operatorPhone: widget.operatorPhone,
                operatorName: widget.operatorName,
                profilePic: _profilePic,
                onNavigate: (index) => setState(() => _currentIndex = index),
                onOpenScreen: _openScreen,
              ),
              const FarmersScreen(),
              const JobsScreen(),
              const ProfitScreen(),
            ],
          ),
          bottomNavigationBar: _bottomNav(),
        ),
      ),
    );
  }

  Future<bool> _showExitDialog() async {
    return await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
            title: Text(tr('Exit', 'بند کریں', 'Band Karein')),
            content: Text(
              tr(
                'Exit HarvestMate?',
                'HarvestMate بند کریں؟',
                'HarvestMate band karein?',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(tr('Cancel', 'منسوخ', 'Cancel')),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                ),
                child: Text(tr('Exit', 'بند کریں', 'Band Karein')),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text(tr('Logout', 'لاگ آؤٹ', 'Logout')),
        content: Text(
          tr(
            'Are you sure?',
            'کیا آپ یقین رکھتے ہیں؟',
            'Kya aap yaqeen rakhte hain?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Cancel', 'منسوخ', 'Cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: UIConstants.red),
            child: Text(tr('Logout', 'لاگ آؤٹ', 'Logout')),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await SessionHelper.logout(context);
    }
  }
}

// ============================================================
// HOME SCREEN ENTRY
// ============================================================

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _phone = '';
  String _name = '';
  File? _pic;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    dataSyncNotifier.addListener(_onDataSync);
    _load();
  }

  @override
  void dispose() {
    dataSyncNotifier.removeListener(_onDataSync);
    super.dispose();
  }

  void _onDataSync() {
    if (mounted) _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final phone = await AuthSession.operatorPhoneKey();
    final pic = await ProfilePicManager.loadForRole('operator', phone);
    if (!mounted) return;
    setState(() {
      _phone = phone;
      _name = prefs.getString('name') ?? 'User';
      _pic = pic;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: UIConstants.green),
        ),
      );
    }
    return MainShell(
      operatorPhone: _phone,
      operatorName: _name,
      profilePic: _pic,
    );
  }
}

// ============================================================
// DASHBOARD WIDGETS
// ============================================================

class _SectionCard extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final Color iconColor;
  final String title;
  final Widget? trailing;
  final Widget child;

  const _SectionCard({
    required this.isDark,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(UIConstants.borderRadiusMedium),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    icon,
                    color: iconColor,
                    size: UIConstants.iconSizeMedium,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: UIConstants.fontSizeTitle,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
          ),
          const Divider(height: 1),
          child,
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final Color color;
  final String value;
  final String label;
  final VoidCallback? onTap;

  const _StatTile({
    required this.isDark,
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tile = Container(
      constraints: const BoxConstraints(minHeight: 96),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: UIConstants.fontSizeHeading,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black87,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: UIConstants.fontSizeCaption,
              color: Colors.grey[500],
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );

    if (onTap == null) return tile;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: tile,
      ),
    );
  }
}

class _ListRow extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Color subtitleColor;
  final VoidCallback onTap;
  final Widget? trailing;

  const _ListRow({
    required this.isDark,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.subtitleColor,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: UIConstants.fontSizeBody,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: UIConstants.fontSizeSmall,
                        color: subtitleColor,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
              Icon(
                isRtl ? Icons.chevron_left : Icons.chevron_right,
                size: 20,
                color: Colors.grey[400],
              ),
            ],
          ),
        ),
      ),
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
  final ValueChanged<int>? onNavigate;
  final void Function(Widget screen)? onOpenScreen;

  const HomeDashboard({
    super.key,
    required this.operatorPhone,
    required this.operatorName,
    this.profilePic,
    this.onNavigate,
    this.onOpenScreen,
  });

  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<HomeDashboard> {
  int _farmers = 0;
  int _workers = 0;
  int _jobs = 0;
  int _completed = 0;
  double _profit = 0;
  double _income = 0;
  double _expense = 0;
  bool _loading = true;
  bool _error = false;
  List<Map<String, dynamic>> _pendingJobs = [];
  List<Map<String, dynamic>> _paymentDue = [];
  List<Map<String, dynamic>> _recentJobs = [];
  bool _isDemo = false;
  int _selectedAlertTab = 0;

  @override
  void initState() {
    super.initState();
    languageNotifier.addListener(_onLangChange);
    dataSyncNotifier.addListener(_onDataSync);
    _loadData();
  }

  @override
  void dispose() {
    languageNotifier.removeListener(_onLangChange);
    dataSyncNotifier.removeListener(_onDataSync);
    super.dispose();
  }

  void _onDataSync() => refresh();

  void refresh() {
    if (mounted) _loadData();
  }

  void _onLangChange() {
    if (mounted) setState(() {});
  }

  String tr(String en, String ur, String roman) => _tr(en, ur, roman);

  bool get isUrdu => languageNotifier.value == 'ur';

  String _cropName(String en) {
    const urMap = {
      'Wheat': 'گندم',
      'Rice': 'چاول',
      'Cotton': 'کپاس',
      'Sugarcane': 'گنا',
      'Corn': 'مکئی',
    };
    const romanMap = {
      'Wheat': 'Gandum',
      'Rice': 'Chawal',
      'Cotton': 'Kapaas',
      'Sugarcane': 'Ganna',
      'Corn': 'Makai',
    };
    final lang = languageNotifier.value;
    if (lang == 'ur') return urMap[en] ?? en;
    if (lang == 'roman') return romanMap[en] ?? en;
    return en;
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = false;
    });

    try {
      final isDemo = await PhoneSession.isDemoSession();
      await FarmerBalanceHelper.syncOperatorLedger(widget.operatorPhone);
      final farmers = await appDatabase.getAllFarmers(widget.operatorPhone);
      final workers = await appDatabase.getAllWorkers(widget.operatorPhone);
      final jobs = await appDatabase.getAllJobs(widget.operatorPhone);
      final allPayments = await appDatabase.getAllFarmerPayments(
        widget.operatorPhone,
      );

      double profit = 0;
      double income = 0;
      double expense = 0;
      var completed = 0;
      final recent = <Map<String, dynamic>>[];
      final pending = <Map<String, dynamic>>[];
      final payments = <Map<String, dynamic>>[];

      final farmerMap = {for (final f in farmers) f.id: f};
      final now = DateTime.now();

      for (final job in jobs) {
        profit += job.netProfit;
        income += job.totalIncome;
        expense += job.totalExpense;
        if (job.status == 'completed') completed++;

        final farmerName =
            farmerMap[job.farmerId]?.name ??
            tr('Unknown', 'نامعلوم', 'Unknown');

        recent.add({
          'crop': _cropName(job.cropType),
          'farmer': farmerName,
          'profit': job.netProfit,
          'profitFormatted': FormatHelper.money(job.netProfit),
          'isPositive': job.netProfit >= 0,
          'date': job.jobDate,
          'status': job.status,
        });

        if (job.status != 'completed') {
          final days = now.difference(job.jobDate).inDays;
          pending.add({
            'crop': _cropName(job.cropType),
            'farmer': farmerName,
            'days': days,
          });
        }
      }

      for (final farmer in farmers) {
        final summary = FarmerBalanceHelper.forFarmer(
          farmerId: farmer.id,
          allJobs: jobs,
          allPayments: allPayments,
        );
        if (summary.remaining > 0) {
          payments.add({
            'name': farmer.name,
            'due': summary.remaining,
            'dueFormatted': FormatHelper.money(summary.remaining),
          });
        }
      }

      recent.sort(
        (a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime),
      );
      pending.sort((a, b) => (b['days'] as int).compareTo(a['days'] as int));
      payments.sort(
        (a, b) => (b['due'] as double).compareTo(a['due'] as double),
      );

      int initialTab = _selectedAlertTab;
      if (pending.isEmpty && payments.isNotEmpty) {
        initialTab = 1;
      } else if (payments.isEmpty && pending.isNotEmpty) {
        initialTab = 0;
      }

      if (!mounted) return;
      setState(() {
        _farmers = farmers.length;
        _workers = workers.length;
        _jobs = jobs.length;
        _completed = completed;
        _profit = profit;
        _income = income;
        _expense = expense;
        _recentJobs = recent.take(5).toList();
        _pendingJobs = pending;
        _paymentDue = payments;
        _isDemo = isDemo;
        _selectedAlertTab = initialTab;
        _loading = false;
      });
    } catch (e) {
      debugPrint('ERROR in HomeDashboard _loadData: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  void _navigate(int index) {
    HapticHelper.light();
    widget.onNavigate?.call(index);
  }

  void _openPayments() {
    HapticHelper.light();
    widget.onOpenScreen?.call(const FarmerPaymentsScreen());
  }

  void _openWorkers() {
    HapticHelper.light();
    widget.onOpenScreen?.call(const WorkersScreen());
  }

  void _openQr() {
    HapticHelper.light();
    widget.onOpenScreen?.call(
      QRGeneratorScreen(
        operatorPhone: widget.operatorPhone,
        operatorName: widget.operatorName,
        profilePic: widget.profilePic,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_loading && _recentJobs.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: UIConstants.green),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      color: UIConstants.green,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(UIConstants.paddingMedium),
        children: [
          if (_error) _buildErrorBanner(isDark),
          _buildProfileCard(isDark),
          const SizedBox(height: 16),
          const WeatherWidget(),
          if (!_isDemo) ...[
            const SizedBox(height: 16),
            _buildSyncStatusCard(isDark),
          ],
          const SizedBox(height: 16),
          if (!_loading &&
              (_pendingJobs.isNotEmpty || _paymentDue.isNotEmpty)) ...[
            _buildAlertsSection(isDark),
            const SizedBox(height: 16),
          ],
          _buildFinancialSummary(isDark),
          const SizedBox(height: 16),
          _buildStatsSection(isDark),
          const SizedBox(height: 16),
          _buildQuickActions(isDark),
          const SizedBox(height: 16),
          _buildRecentJobs(isDark),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: UIConstants.red.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: UIConstants.red.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: UIConstants.red),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                tr(
                  'Could not refresh data',
                  'ڈیٹا ریفریش نہیں ہوا',
                  'Data refresh nahi hua',
                ),
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: UIConstants.fontSizeBody,
                ),
              ),
            ),
            TextButton(
              onPressed: _loadData,
              child: Text(tr('Retry', 'دوبارہ', 'Dobara')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileCard(bool isDark) {
    final completionRate = _jobs == 0 ? 0.0 : _completed / _jobs;
    final greeting = FormatHelper.greeting(languageNotifier.value);
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1F2937);
    final subColor = isDark ? Colors.grey[400] : const Color(0xFF6B7280);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(UIConstants.paddingLarge),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(UIConstants.borderRadiusLarge),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
            blurRadius: 10,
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
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: UIConstants.green, width: 2),
                ),
                child: CircleAvatar(
                  radius: 32,
                  backgroundColor: UIConstants.green.withValues(alpha: 0.1),
                  backgroundImage: widget.profilePic != null
                      ? FileImage(widget.profilePic!)
                      : null,
                  child: widget.profilePic == null
                      ? const Icon(
                          Icons.person,
                          size: 32,
                          color: UIConstants.green,
                        )
                      : null,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      greeting,
                      style: TextStyle(fontSize: 13, color: subColor),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.operatorName,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.phone, size: 13, color: subColor),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              FormatHelper.phone(widget.operatorPhone),
                              style: TextStyle(fontSize: 12, color: subColor),
                              overflow: TextOverflow.ellipsis,
                            ),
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
          Row(
            children: [
              Icon(Icons.calendar_today, size: 14, color: subColor),
              const SizedBox(width: 8),
              Text(
                FormatHelper.date(DateTime.now(), lang: languageNotifier.value),
                style: TextStyle(color: textColor, fontSize: 13),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: UIConstants.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  tr('Operator', 'آپریٹر', 'Operator'),
                  style: const TextStyle(
                    fontSize: 11,
                    color: UIConstants.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          if (_jobs > 0) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: completionRate,
                minHeight: 6,
                backgroundColor: isDark ? Colors.grey[800] : Colors.grey[200],
                valueColor: const AlwaysStoppedAnimation<Color>(
                  UIConstants.green,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSyncStatusCard(bool isDark) {
    return AnimatedBuilder(
      animation: dataSyncNotifier,
      builder: (context, _) {
        final isSyncing = dataSyncNotifier.isSyncing;
        final lastSync = dataSyncNotifier.lastSyncTime;

        String syncText = tr(
          'Not synced yet',
          'ابھی تک مطابقت پذیر نہیں',
          'Abhi tak sync nahi hua',
        );
        if (isSyncing) {
          syncText = tr(
            'Syncing data...',
            'ڈیٹا مطابقت پذیر ہو رہا ہے...',
            'Data sync ho raha hai...',
          );
        } else if (dataSyncNotifier.syncError != null) {
          syncText = dataSyncNotifier.syncError!;
        } else if (lastSync != null) {
          final diff = DateTime.now().difference(lastSync);
          if (diff.inMinutes < 1) {
            syncText = tr(
              'Synced just now',
              'ابھی مطابقت پذیر ہوا',
              'Abhi sync hua',
            );
          } else if (diff.inMinutes < 60) {
            syncText = tr(
              'Synced \${diff.inMinutes}m ago',
              '\${diff.inMinutes} منٹ پہلے مطابقت پذیر ہوا',
              '\${diff.inMinutes}m pehle sync hua',
            );
          } else if (diff.inHours < 24) {
            syncText = tr(
              'Synced \${diff.inHours}h ago',
              '\${diff.inHours} گھنٹے پہلے مطابقت پذیر ہوا',
              '\${diff.inHours}h pehle sync hua',
            );
          } else {
            syncText = tr(
              'Synced \${diff.inDays}d ago',
              '\${diff.inDays} دن پہلے مطابقت پذیر ہوا',
              '\${diff.inDays}d pehle sync hua',
            );
          }
        }

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(UIConstants.borderRadiusMedium),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              if (isSyncing)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: UIConstants.green,
                  ),
                )
              else if (dataSyncNotifier.syncError != null)
                Icon(
                  Icons.sync_problem_rounded,
                  color: Colors.orange[700],
                  size: 24,
                )
              else if (lastSync != null)
                const Icon(
                  Icons.cloud_done_outlined,
                  color: UIConstants.green,
                  size: 24,
                )
              else
                Icon(
                  Icons.cloud_queue_rounded,
                  color: isDark ? Colors.grey[500] : Colors.grey[400],
                  size: 24,
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  syncText,
                  style: TextStyle(
                    fontSize: UIConstants.fontSizeSmall,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                  ),
                ),
              ),
              if (!isSyncing)
                TextButton.icon(
                  onPressed: () {
                    HapticHelper.light();
                    dataSyncNotifier.manualSync();
                  },
                  icon: const Icon(Icons.sync, size: 18),
                  label: Text(tr('Sync', 'ہم آہنگ', 'Sync')),
                  style: TextButton.styleFrom(
                    foregroundColor: UIConstants.green,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAlertsSection(bool isDark) {
    final alertCount = _pendingJobs.length + _paymentDue.length;

    return _SectionCard(
      isDark: isDark,
      icon: Icons.notifications_active_rounded,
      iconColor: UIConstants.red,
      title: tr('Needs Attention', 'توجہ درکار', 'Tawajjo Darkar'),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: UIConstants.red,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          '$alertCount',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        HapticHelper.light();
                        setState(() => _selectedAlertTab = 0);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: _selectedAlertTab == 0
                              ? (isDark ? const Color(0xFF2A2A2A) : Colors.white)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: _selectedAlertTab == 0
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  )
                                ]
                              : [],
                        ),
                        child: Center(
                          child: Text(
                            '${tr('Pending Jobs', 'کام', 'Kaam')} (${_pendingJobs.length})',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _selectedAlertTab == 0
                                  ? (isDark ? Colors.white : Colors.black87)
                                  : Colors.grey[500],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        HapticHelper.light();
                        setState(() => _selectedAlertTab = 1);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: _selectedAlertTab == 1
                              ? (isDark ? const Color(0xFF2A2A2A) : Colors.white)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: _selectedAlertTab == 1
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  )
                                ]
                              : [],
                        ),
                        child: Center(
                          child: Text(
                            '${tr('Payment Due', 'ادائیگیاں', 'Payments')} (${_paymentDue.length})',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: _selectedAlertTab == 1
                                  ? (isDark ? Colors.white : Colors.black87)
                                  : Colors.grey[500],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          if (_selectedAlertTab == 0) ...[
            if (_pendingJobs.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Center(
                  child: Text(
                    tr('No pending jobs', 'کوئی زیر التواء کام نہیں', 'Koi pending kaam nahi'),
                    style: TextStyle(color: Colors.grey[500], fontSize: 13),
                  ),
                ),
              )
            else ...[
              ..._pendingJobs.take(3).map(
                    (job) => _ListRow(
                      isDark: isDark,
                      icon: Icons.access_time_rounded,
                      iconColor: UIConstants.primaryOrange,
                      title: '${job['crop']} · ${job['farmer']}',
                      subtitle: _pendingSubtitle(job['days'] as int),
                      subtitleColor: UIConstants.primaryOrange,
                      onTap: () => _navigate(2),
                    ),
                  ),
              if (_pendingJobs.length > 3) ...[
                const Divider(height: 1),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => _navigate(2),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(
                      '${tr('View All', 'تمام دیکھیں', 'View All')} (${_pendingJobs.length})',
                      style: const TextStyle(
                        color: UIConstants.green,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ] else ...[
            if (_paymentDue.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Center(
                  child: Text(
                    tr('No due payments', 'کوئی واجب الادا ادائیگی نہیں', 'Koi wajib ul ada payment nahi'),
                    style: TextStyle(color: Colors.grey[500], fontSize: 13),
                  ),
                ),
              )
            else ...[
              ..._paymentDue.take(3).map(
                    (payment) => _ListRow(
                      isDark: isDark,
                      icon: Icons.payments_rounded,
                      iconColor: UIConstants.red,
                      title: payment['name'] as String,
                      subtitle: tr(
                        'Due: Rs ${payment['dueFormatted']}',
                        'واجب الادا: Rs ${payment['dueFormatted']}',
                        'Wajib: Rs ${payment['dueFormatted']}',
                      ),
                      subtitleColor: UIConstants.red,
                      onTap: _openPayments,
                    ),
                  ),
              if (_paymentDue.length > 3) ...[
                const Divider(height: 1),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: _openPayments,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(
                      '${tr('View All', 'تمام دیکھیں', 'View All')} (${_paymentDue.length})',
                      style: const TextStyle(
                        color: UIConstants.green,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ],
        ],
      ),
    );
  }

  String _pendingSubtitle(int days) {
    if (days <= 0) {
      return tr('Started today', 'آج شروع', 'Aaj shuru');
    }
    if (days == 1) {
      return tr('1 day pending', '1 دن سے زیر التواء', '1 din se pending');
    }
    return tr(
      '$days days pending',
      '$days دن سے زیر التواء',
      '$days din se pending',
    );
  }

  Widget _buildFinancialSummary(bool isDark) {
    final profitColor = _profit >= 0 ? UIConstants.green : UIConstants.red;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(UIConstants.borderRadiusMedium),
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
          Text(
            tr('Financial Summary', 'مالی خلاصہ', 'Maali Khulasa'),
            style: TextStyle(
              fontSize: UIConstants.fontSizeTitle,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _FinancialChip(
                  isDark: isDark,
                  label: tr('Income', 'آمدن', 'Aamdani'),
                  value: FormatHelper.money(_income),
                  color: UIConstants.green,
                  onTap: () => _navigate(3),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _FinancialChip(
                  isDark: isDark,
                  label: tr('Expense', 'خرچہ', 'Kharcha'),
                  value: FormatHelper.money(_expense),
                  color: UIConstants.red,
                  onTap: () => _navigate(3),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _navigate(3),
              borderRadius: BorderRadius.circular(16),
              child: Ink(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: profitColor.withValues(alpha: isDark ? 0.18 : 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: profitColor.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _profit >= 0
                          ? Icons.trending_up_rounded
                          : Icons.trending_down_rounded,
                      color: profitColor,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr('Net Profit', 'خالص منافع', 'Khalis Munafa'),
                            style: TextStyle(
                              fontSize: UIConstants.fontSizeSmall,
                              color: Colors.grey[500],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Rs ${FormatHelper.money(_profit)}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: profitColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: Colors.grey[400]),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsSection(bool isDark) {
    return _SectionCard(
      isDark: isDark,
      icon: Icons.analytics_rounded,
      iconColor: UIConstants.green,
      title: tr('Overview', 'جائزہ', 'Jaiza'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    isDark: isDark,
                    icon: Icons.people_rounded,
                    color: UIConstants.blue,
                    value: '$_farmers',
                    label: tr('Farmers', 'کسان', 'Kisan'),
                    onTap: () => _navigate(1),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatTile(
                    isDark: isDark,
                    icon: Icons.engineering_rounded,
                    color: UIConstants.purple,
                    value: '$_workers',
                    label: tr('Workers', 'مزدور', 'Mazdoor'),
                    onTap: _openWorkers,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _StatTile(
                    isDark: isDark,
                    icon: Icons.agriculture_rounded,
                    color: UIConstants.green,
                    value: '$_jobs',
                    label: tr('Total Jobs', 'کل کام', 'Kul Kaam'),
                    onTap: () => _navigate(2),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatTile(
                    isDark: isDark,
                    icon: Icons.check_circle_rounded,
                    color: const Color(0xFF43A047),
                    value: '$_completed',
                    label: tr('Completed', 'مکمل', 'Mukammal'),
                    onTap: () => _navigate(2),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(bool isDark) {
    final actions = [
      (
        icon: Icons.add_circle_outline_rounded,
        color: UIConstants.green,
        label: tr('Add Job', 'کام شامل', 'Naya Kaam'),
        onTap: () => _navigate(2),
      ),
      (
        icon: Icons.person_add_alt_1_rounded,
        color: UIConstants.blue,
        label: tr('Farmers', 'کسان', 'Kisan'),
        onTap: () => _navigate(1),
      ),
      (
        icon: Icons.payments_rounded,
        color: const Color(0xFF9C27B0),
        label: tr('Payments', 'ادائیگیاں', 'Adaigiyan'),
        onTap: _openPayments,
      ),
      (
        icon: Icons.qr_code_rounded,
        color: const Color(0xFF0288D1),
        label: tr('QR Code', 'کیو آر', 'QR Code'),
        onTap: _openQr,
      ),
    ];

    return _SectionCard(
      isDark: isDark,
      icon: Icons.flash_on_rounded,
      iconColor: UIConstants.green,
      title: tr('Quick Actions', 'فوری اقدامات', 'Fori Iqdamat'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            for (var i = 0; i < actions.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: actions[i].onTap,
                    borderRadius: BorderRadius.circular(16),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 88),
                      child: Ink(
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF2A2A2A)
                              : actions[i].color.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: actions[i].color.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              actions[i].icon,
                              color: actions[i].color,
                              size: 28,
                            ),
                            const SizedBox(height: 8),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                actions[i].label,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: UIConstants.fontSizeCaption,
                                  color: isDark ? Colors.white : Colors.black87,
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRecentJobs(bool isDark) {
    return _SectionCard(
      isDark: isDark,
      icon: Icons.history_rounded,
      iconColor: UIConstants.green,
      title: tr('Recent Jobs', 'حالیہ کام', 'Haliya Kaam'),
      trailing: _recentJobs.isNotEmpty
          ? TextButton(
              onPressed: () => _navigate(2),
              child: Text(tr('See all', 'سب دیکھیں', 'Sab Dekhein')),
            )
          : null,
      child: _recentJobs.isEmpty
          ? Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 28),
              child: Column(
                children: [
                  Icon(
                    Icons.inbox_outlined,
                    size: 52,
                    color: Colors.grey.withValues(alpha: 0.4),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr(
                      'No jobs yet',
                      'ابھی کوئی کام نہیں',
                      'Abhi koi kaam nahi',
                    ),
                    style: TextStyle(
                      fontSize: UIConstants.fontSizeBody,
                      color: Colors.grey[500],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => _navigate(2),
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(
                      tr('Add Job', 'کام شامل کریں', 'Kaam add karein'),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                for (var i = 0; i < _recentJobs.length; i++) ...[
                  _ListRow(
                    isDark: isDark,
                    icon: Icons.agriculture_rounded,
                    iconColor: UIConstants.green,
                    title: _recentJobs[i]['crop'] as String,
                    subtitle:
                        '${_recentJobs[i]['farmer']} · ${FormatHelper.date(_recentJobs[i]['date'] as DateTime)}',
                    subtitleColor: Colors.grey[500]!,
                    onTap: () => _navigate(2),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color:
                            (_recentJobs[i]['isPositive'] as bool
                                    ? UIConstants.green
                                    : UIConstants.red)
                                .withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _recentJobs[i]['profitFormatted'] as String,
                        style: TextStyle(
                          color: (_recentJobs[i]['isPositive'] as bool
                              ? UIConstants.green
                              : UIConstants.red),
                          fontWeight: FontWeight.w600,
                          fontSize: UIConstants.fontSizeSmall,
                        ),
                      ),
                    ),
                  ),
                  if (i < _recentJobs.length - 1)
                    const Divider(height: 1, indent: 16),
                ],
              ],
            ),
    );
  }
}

class _FinancialChip extends StatelessWidget {
  final bool isDark;
  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;

  const _FinancialChip({
    required this.isDark,
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF2A2A2A)
                : color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.18)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: UIConstants.fontSizeSmall,
                  color: Colors.grey[500],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Rs $value',
                style: TextStyle(
                  fontSize: UIConstants.fontSizeHeading,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
