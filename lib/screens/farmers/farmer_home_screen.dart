import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'dart:async';
import '../../utils/language_manager.dart';
import '../../main.dart';
import '../../db/database.dart';
import '../../screens/login/role_selection_screen.dart';
import 'package:drift/drift.dart' show Value;
import 'dart:convert';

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

  // Sidebar titles in ALL THREE languages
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
    _fadeController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _fadeController, curve: Curves.easeIn));
    _fadeController.forward();
  }

  void _onLangChange() {
    if (mounted) setState(() => _selectedLang = languageNotifier.value);
  }

  @override
  void dispose() {
    languageNotifier.removeListener(_onLangChange);
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _selectedLang = prefs.getString('language') ?? 'en';
      _farmerPhone = prefs.getString('phone') ?? '';
      _farmerName = prefs.getString('name') ?? 'Farmer';
    });
  }

  String _t(String en, String ur, String roman) {
    if (_selectedLang == 'ur') return ur;
    if (_selectedLang == 'roman_ur') return roman;
    return en;
  }

  bool get isUrdu => _selectedLang == 'ur';

  String _getContentTitle() {
    final titles = _getNavTitles();
    return titles[_currentIndex];
  }

  // ✅ Back button: go to home screen, NOT exit app
  Future<bool> _onWillPop() async {
    if (_currentIndex != 0) {
      setState(() => _currentIndex = 0);
      return false;
    }

    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (context) =>
          AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            title: Text(_t('Exit App', 'ایپ بند کریں', 'App band karein')),
            content: Text(_t('Are you sure you want to exit?',
                'کیا آپ واقعی ایپ بند کرنا چاہتے ہیں؟',
                'Kya aap waqai app band karna chahte hain?')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(_t('Cancel', 'منسوخ', 'Cancel')),
              ),
              ElevatedButton(
                onPressed: () => SystemNavigator.pop(),
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red, foregroundColor: Colors.white),
                child: Text(_t('Exit', 'بند کریں', 'Band Karein')),
              ),
            ],
          ),
    );
    return shouldExit ?? false;
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) =>
          AlertDialog(
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            title: Text(_t('Logout', 'لاگ آؤٹ', 'Logout')),
            content: Text(
                _t('Are you sure?', 'کیا آپ یقین رکھتے ہیں؟', 'Sure hain?')),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false),
                  child: Text(_t('Cancel', 'منسوخ', 'Cancel'))),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red, foregroundColor: Colors.white),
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
        Navigator.pushAndRemoveUntil(context,
            MaterialPageRoute(builder: (_) => const RoleSelectionScreen()), (
                route) => false);
      }
    }
  }

  void _navigate(int index) {
    if (_currentIndex == index) return;
    setState(() => _currentIndex = index);
    _fadeController.reset();
    _fadeController.forward();
  }

  List<Widget> get _screens =>
      [
        _FarmerDashboard(selectedLang: _selectedLang,
            t: _t,
            isUrdu: isUrdu,
            farmerName: _farmerName,
            farmerPhone: _farmerPhone,
            onNavigate: _navigate),
        _FasalStatusScreen(selectedLang: _selectedLang,
            t: _t,
            isUrdu: isUrdu,
            farmerPhone: _farmerPhone,
            farmerName: _farmerName),
        _OperatorsScreen(selectedLang: _selectedLang,
            t: _t,
            isUrdu: isUrdu,
            farmerPhone: _farmerPhone),
        _MyDealsScreen(selectedLang: _selectedLang,
            t: _t,
            isUrdu: isUrdu,
            farmerPhone: _farmerPhone),
        _FarmerProfileScreen(selectedLang: _selectedLang,
            t: _t,
            isUrdu: isUrdu,
            farmerPhone: _farmerPhone,
            farmerName: _farmerName,
            onLogout: _logout,
            onNameUpdated: (name) => setState(() => _farmerName = name)),
      ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme
        .of(context)
        .brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);
    final navTitles = _getNavTitles();

    return Directionality(
      textDirection: TextDirection.ltr,
      child: WillPopScope(
        onWillPop: _onWillPop,
        child: Scaffold(
          appBar: AppBar(
            title: const Text(
                'HarvestMate 🌾', style: TextStyle(fontWeight: FontWeight.bold)),
            centerTitle: true,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(28),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_getContentTitle(),
                    style: TextStyle(fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.8),
                        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
              ),
            ),
          ),
          drawer: Drawer(
            backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            width: 260,
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        colors: [orange, orange.withValues(alpha: 0.8)],
                        begin: Alignment.topLeft, end: Alignment.bottomRight),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.agriculture_rounded, color: Colors.white,
                          size: 40),
                      const SizedBox(height: 10),
                      const Text('HarvestMate', style: TextStyle(fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                      Text(_t('Farm Management App', 'فارم مینجمنٹ ایپ',
                          'Farm Management App'),
                          style: TextStyle(fontSize: 12, color: Colors.white
                              .withValues(alpha: 0.8),
                              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: Colors.white
                            .withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.person_rounded, size: 14,
                                color: Colors.white),
                            const SizedBox(width: 6),
                            Text(_farmerName, style: const TextStyle(
                                fontSize: 12, color: Colors.white)),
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
                      final icons = [
                        Icons.home_outlined,
                        Icons.grass_outlined,
                        Icons.people_outline,
                        Icons.handshake_outlined,
                        Icons.person_outline
                      ];
                      final selIcons = [
                        Icons.home_rounded,
                        Icons.grass_rounded,
                        Icons.people_rounded,
                        Icons.handshake_rounded,
                        Icons.person_rounded
                      ];
                      final isSelected = _currentIndex == i;
                      return ListTile(
                        leading: Icon(isSelected ? selIcons[i] : icons[i],
                            color: isSelected ? orange : (isDark ? Colors
                                .grey[400] : Colors.grey[600]), size: 22),
                        title: Text(navTitles[i],
                            style: TextStyle(fontSize: 14,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                                color: isSelected ? orange : (isDark ? Colors
                                    .white : Colors.black),
                                fontFamily: isUrdu
                                    ? 'NotoNastaliqUrdu'
                                    : null)),
                        selected: isSelected,
                        selectedTileColor: orange.withValues(alpha: 0.1),
                        onTap: () {
                          Navigator.pop(context);
                          _navigate(i);
                        },
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      );
                    }),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('v1.0 | Riphah International University',
                      style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                      textAlign: TextAlign.center),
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
                  key: ValueKey(_currentIndex), child: _screens[_currentIndex]),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Farmer Dashboard ──────────────────────────────────────────────────────────
class _FarmerDashboard extends StatelessWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final String farmerName;
  final String farmerPhone;
  final Function(int) onNavigate;

  const _FarmerDashboard(
      {required this.selectedLang, required this.t, required this.isUrdu,
        required this.farmerName, required this.farmerPhone, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme
        .of(context)
        .brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);

    return RefreshIndicator(
      onRefresh: () async => Future.delayed(const Duration(milliseconds: 500)),
      color: orange,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark ? [
                    const Color(0xFF7B3F00),
                    const Color(0xFFF57C00)
                  ]
                      : [const Color(0xFFF57C00), const Color(0xFFFF9800)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(color: orange.withValues(alpha: 0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 8))
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(width: 48, height: 48,
                          decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              shape: BoxShape.circle),
                          child: const Icon(
                              Icons.person_rounded, color: Colors.white,
                              size: 28)),
                      const SizedBox(width: 12),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t('Welcome!', 'خوش آمدید!', 'Khush Amdeed!'),
                              style: TextStyle(fontSize: 13,
                                  color: Colors.white.withValues(alpha: 0.8),
                                  fontFamily: isUrdu
                                      ? 'NotoNastaliqUrdu'
                                      : null)),
                          Text(farmerName, style: const TextStyle(fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.white)),
                        ],
                      )),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(t('Share your crop & connect with operators',
                      'اپنی فصل شیئر کریں اور آپریٹرز سے رابطہ کریں',
                      'Apni fasal share karein aur operators se rabta karein'),
                      style: TextStyle(fontSize: 13,
                          color: Colors.white.withValues(alpha: 0.85),
                          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(t('Quick Actions', 'فوری اقدامات', 'Quick Actions'),
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.2,
              children: [
                _quickCard(context, icon: Icons.grass_rounded,
                    color: const Color(0xFF2E7D32),
                    title: t('My Crop', 'میری فصل', 'Meri Fasal'),
                    subtitle: t(
                        'Upload & edit', 'اپلوڈ اور ترمیم', 'Upload & edit'),
                    isDark: isDark,
                    isUrdu: isUrdu,
                    onTap: () => onNavigate(1)),
                _quickCard(context, icon: Icons.people_rounded,
                    color: const Color(0xFF1976D2),
                    title: t('Operators', 'آپریٹرز', 'Operators'),
                    subtitle: t('Find operators', 'آپریٹرز ڈھونڈیں',
                        'Operators dhundein'),
                    isDark: isDark,
                    isUrdu: isUrdu,
                    onTap: () => onNavigate(2)),
                _quickCard(context, icon: Icons.handshake_rounded,
                    color: const Color(0xFFF57C00),
                    title: t('My Deals', 'میرے سودے', 'Mere Saude'),
                    subtitle: t('View deals', 'سودے دیکھیں', 'Saude dekhein'),
                    isDark: isDark,
                    isUrdu: isUrdu,
                    onTap: () => onNavigate(3)),
                _quickCard(context, icon: Icons.person_rounded,
                    color: const Color(0xFF7B1FA2),
                    title: t('Profile', 'پروفائل', 'Profile'),
                    subtitle: t('My account', 'میرا اکاؤنٹ', 'Mera account'),
                    isDark: isDark,
                    isUrdu: isUrdu,
                    onTap: () => onNavigate(4)),
              ],
            ),
            const SizedBox(height: 24),
            Text(t('Tips 🌱', 'نکات 🌱', 'Tips 🌱'),
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
            const SizedBox(height: 12),
            _tipCard(t('🌾 Upload clear crop photos for better matching',
                '🌾 بہتر میچنگ کے لیے واضح تصاویر اپلوڈ کریں',
                '🌾 Behtar matching ke liye wazeh photos upload karein'), isDark,
                isUrdu),
            const SizedBox(height: 8),
            _tipCard(t('⭐ Rate operators after harvest for better service',
                '⭐ کٹائی کے بعد آپریٹر کو ریٹ کریں',
                '⭐ Katai ke baad operator ko rate karein'), isDark, isUrdu),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _quickCard(BuildContext context,
      {required IconData icon, required Color color,
        required String title, required String subtitle, required bool isDark,
        required bool isUrdu, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(color: color.withValues(alpha: 0.12),
                blurRadius: 12,
                offset: const Offset(0, 4))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: color, size: 22)),
            const SizedBox(height: 8),
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
            Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10, color: Colors.grey[500],
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
          ],
        ),
      ),
    );
  }

  Widget _tipCard(String tip, bool isDark, bool isUrdu) {
    return Container(
      width: double.infinity, padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: const Color(0xFF2E7D32).withValues(alpha: 0.2)),
      ),
      child: Text(tip, style: TextStyle(fontSize: 13,
          color: isDark ? Colors.grey[300] : Colors.grey[700],
          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null, height: 1.5)),
    );
  }
}
// ── FASAL STATUS SCREEN ── COMPLETE FIXED ──
class _FasalStatusScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final String farmerPhone;
  final String farmerName;

  const _FasalStatusScreen({required this.selectedLang, required this.t,
    required this.isUrdu, required this.farmerPhone, required this.farmerName});

  @override
  State<_FasalStatusScreen> createState() => _FasalStatusScreenState();
}

class _FasalStatusScreenState extends State<_FasalStatusScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  List<File> _cropImages = [];
  double _readyPercent = 50;
  String _cropType = '';
  bool _isCustom = false;
  final _customCtrl = TextEditingController();
  final _acresCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _isLoading = false;
  List<FasalInfoData> _myFasals = [];
  FasalInfoData? _editingFasal;

  FasalInfoData? _lastDeletedCrop;
  Timer? _undoTimer;

  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  File? _profilePic;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late AnimationController _listAnimationController;

  bool _isRefreshing = false;
  final GlobalKey<RefreshIndicatorState> _refreshIndicatorKey = GlobalKey<RefreshIndicatorState>();

  // Focus nodes
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _acresFocus = FocusNode();
  final FocusNode _locationFocus = FocusNode();
  final FocusNode _notesFocus = FocusNode();
  final FocusNode _addressFocus = FocusNode();

  List<String> _getCropsList() {
    if (widget.selectedLang == 'ur') {
      return ['گندم', 'چاول', 'کپاس', 'گنا', 'مکئی', 'سورج مکھی', 'دیگر'];
    } else if (widget.selectedLang == 'roman_ur') {
      return ['Gandum', 'Chawal', 'Kapas', 'Ganna', 'Makai', 'Suraj Mukhi', 'Other'];
    }
    return ['Wheat', 'Rice', 'Cotton', 'Sugarcane', 'Corn', 'Sunflower', 'Other'];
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cropType = _getCropsList()[0];
    _loadFasals();
    _loadPersonalInfo();
    _loadProfilePic();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _animationController.forward();

    _listAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _listAnimationController.forward();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadFasals();
    }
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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(widget.t('Name is required', 'نام ضروری ہے', 'Naam zaroori hai')),
        backgroundColor: Colors.red,
      ));
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('name', _nameCtrl.text.trim());
    await prefs.setString('address', _addressCtrl.text.trim());
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(widget.t('✅ Info saved!', '✅ معلومات محفوظ!', '✅ Info save!')),
        backgroundColor: Colors.green,
      ));
    }
  }

  Future<void> _pickProfilePic() async {
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_t('Select Source', 'ماخذ منتخب کریں', 'Source Choose Karein')),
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
          content: Text(widget.t('✅ Profile updated!', '✅ تصویر اپ ڈیٹ!', '✅ Photo updated!')),
          backgroundColor: Colors.green,
        ));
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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_t('Photo removed', 'تصویر ہٹا دی', 'Photo hata di')),
        backgroundColor: Colors.orange,
      ));
    }
  }

  Future<void> _loadFasals() async {
    if (mounted) {
      setState(() => _isRefreshing = true);
    }
    final data = await database.getFasalInfoByFarmer(widget.farmerPhone);
    if (mounted) {
      setState(() {
        _myFasals = data;
        _isRefreshing = false;
      });
    }
  }

  Future<void> _onRefresh() async {
    await _loadFasals();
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
      setState(() {
        _cropImages.addAll(pickedImages.map((img) => File(img.path)));
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${_cropImages.length}/5 ${_t('photos selected', 'تصاویر منتخب', 'photos selected')}'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 1),
      ));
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
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: Text(widget.t('Delete', 'حذف', 'Delete')),
          ),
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
              action: SnackBarAction(
                label: widget.t('UNDO', 'واپس', 'UNDO'),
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
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(widget.t('Error', 'خرابی', 'Error')), backgroundColor: Colors.red),
          );
        }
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.t('Crop restored!', 'فصل واپس آ گئی!', 'Fasal wapas aa gayi!')),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.t('Error', 'خرابی', 'Error')), backgroundColor: Colors.red),
        );
      }
    } finally {
      _lastDeletedCrop = null;
      _undoTimer?.cancel();
    }
  }

  void _showCropDetails(FasalInfoData fasal) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final displayCrop = _getDisplayCrop(fasal.cropType);
    final readyColor = _readyColor(fasal.readyPercent);

    List<String> photoPaths = [];
    if (fasal.photoPath != null && fasal.photoPath!.isNotEmpty) {
      try {
        photoPaths = List<String>.from(jsonDecode(fasal.photoPath!));
      } catch (e) {
        photoPaths = [fasal.photoPath!];
      }
    }

    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => Directionality(
          textDirection: TextDirection.ltr,
          child: Scaffold(
            appBar: AppBar(
              title: Text(displayCrop, style: TextStyle(fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
              centerTitle: true,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: FadeTransition(
                opacity: animation,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [primary, primary.withValues(alpha: 0.7)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 70, height: 70,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 8)],
                            ),
                            child: ClipOval(
                              child: _profilePic != null
                                  ? Image.file(_profilePic!, fit: BoxFit.cover)
                                  : Icon(Icons.person_rounded, size: 40, color: Colors.grey[400]),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(fasal.farmerName,
                                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                                Text(_phoneCtrl.text,
                                    style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.9))),
                                Container(
                                  margin: const EdgeInsets.only(top: 6),
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(widget.t('Farmer', 'کسان', 'Kisan'),
                                      style: TextStyle(fontSize: 10, color: Colors.white)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (photoPaths.isNotEmpty)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_t('Crop Photos', 'فصل کی تصاویر', 'Fasal Ki Tasaveer'),
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey[700])),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 120,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: photoPaths.length,
                              itemBuilder: (context, index) {
                                return Container(
                                  margin: const EdgeInsets.only(right: 12),
                                  width: 120,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4)],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: Image.file(
                                      File(photoPaths[index]),
                                      fit: BoxFit.cover,
                                      width: 120,
                                      height: 120,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10)],
                      ),
                      child: Column(
                        children: [
                          _detailRow(Icons.grass_rounded, _t('Crop Type', 'فصل کی قسم', 'Fasal Ki Qisam'), displayCrop, isDark),
                          const Divider(),
                          _detailRow(Icons.crop_square_rounded, _t('Acres', 'ایکڑ', 'Acre'), '${fasal.acres.toStringAsFixed(1)}', isDark),
                          _detailRow(Icons.location_on_rounded, _t('Location', 'مقام', 'Muqam'), fasal.location, isDark),
                          _detailRow(Icons.percent_rounded, _t('Ready %', 'تیاری %', 'Tayari %'), '${fasal.readyPercent.toInt()}%', isDark, readyColor),
                          if (fasal.notes.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _detailRow(Icons.note_rounded, _t('Notes', 'نوٹس', 'Notes'), fasal.notes, isDark),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10)],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_t('Harvest Readiness', 'کٹائی کی تیاری', 'Katai ki tayari'),
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 12),
                          Container(
                            height: 10,
                            decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(5)),
                            child: FractionallySizedBox(
                              widthFactor: (fasal.readyPercent / 100).clamp(0.0, 1.0),
                              child: Container(
                                decoration: BoxDecoration(color: readyColor, borderRadius: BorderRadius.circular(5)),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(_t('Not Ready', 'تیار نہیں', 'Tayyar Nahi'),
                                  style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                              Text('${fasal.readyPercent.toInt()}%',
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: readyColor)),
                              Text(_t('Ready', 'تیار', 'Ready'),
                                  style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeInOutCubic;
          var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          return SlideTransition(position: animation.drive(tween), child: child);
        },
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value, bool isDark, [Color? valueColor]) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(width: 30, child: Icon(icon, size: 16, color: Colors.grey[500])),
          const SizedBox(width: 12),
          SizedBox(width: 100,
              child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.grey[600]))),
          const SizedBox(width: 12),
          Expanded(
            child: Text(value,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                    color: valueColor ?? (isDark ? Colors.white : Colors.black))),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(widget.t('Save your name first', 'پہلے نام محفوظ کریں', 'Pehle naam save karein')),
        backgroundColor: Colors.red,
      ));
      return;
    }
    if (_acresCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(widget.t('Acres required', 'ایکڑ ضروری ہے', 'Acre zaroori hai')),
        backgroundColor: Colors.red,
      ));
      return;
    }
    if (_locationCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(widget.t('Location required', 'مقام ضروری ہے', 'Muqam zaroori hai')),
        backgroundColor: Colors.red,
      ));
      return;
    }

    setState(() => _isLoading = true);
    try {
      String cropVal = _isCustom ? _customCtrl.text.trim() : _getEnglishCrop(_cropType);
      String? photoPathsJson = _cropImages.isNotEmpty
          ? jsonEncode(_cropImages.map((f) => f.path).toList())
          : (_editingFasal?.photoPath ?? null);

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
          updatedAt: Value(DateTime.now()),
        ));
        setState(() => _editingFasal = null);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(widget.t('✅ Crop updated!', '✅ فصل اپ ڈیٹ!', '✅ Fasal update!')),
          backgroundColor: Colors.green,
        ));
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
        ));
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(widget.t('✅ Crop saved!', '✅ فصل محفوظ!', '✅ Fasal save!')),
          backgroundColor: Colors.green,
        ));
      }
      await _loadFasals();
      _cancelEdit();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Color _readyColor(double p) => p < 40 ? Colors.red : p < 70 ? Colors.orange : Colors.green;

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

  Widget _buildFieldWithIcon(TextEditingController ctrl, String label, IconData icon, Color color, bool isDark,
      {bool required = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (required)
          Row(
            children: [
              Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white70 : Colors.grey[700])),
              const Text(' *', style: TextStyle(color: Colors.red)),
            ],
          ),
        const SizedBox(height: 8),
        TextField(
          controller: ctrl,
          style: TextStyle(fontSize: 14, color: isDark ? Colors.white : Colors.black),
          decoration: InputDecoration(
            hintText: label,
            hintStyle: TextStyle(fontSize: 13, color: Colors.grey[500]),
            prefixIcon: Icon(icon, size: 18, color: color),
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
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);
    final cropsList = _getCropsList();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) {
          Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
        }
      },
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: Text(widget.t('My Crops', 'میری فصلیں', 'Meri Fasalein'),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600,
                    fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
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
          body: RefreshIndicator(
            key: _refreshIndicatorKey,
            onRefresh: _onRefresh,
            color: orange,
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Column(
                children: [
                  TabBar(
                    tabs: [
                      Tab(child: Text(widget.t('Add Crop', 'فصل شامل کریں', 'Fasal Shamil Karein'),
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500))),
                      Tab(child: Text(widget.t('My Crops', 'میری فصلیں', 'Meri Fasalein'),
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500))),
                    ],
                    indicatorColor: orange,
                    labelColor: orange,
                    unselectedLabelColor: Colors.grey,
                    labelStyle: TextStyle(fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null),
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        // Tab 1: Add/Edit Crop
                        SingleChildScrollView(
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
                                      Expanded(child: Text(
                                        widget.t('Editing mode - Save to update', 'ترمیم موڈ - محفوظ کریں', 'Edit mode - Save karein'),
                                        style: const TextStyle(color: Colors.blue, fontSize: 12),
                                      )),
                                      TextButton(
                                        onPressed: _cancelEdit,
                                        child: Text(widget.t('Cancel', 'منسوخ', 'Cancel'),
                                            style: const TextStyle(color: Colors.red, fontSize: 12)),
                                      ),
                                    ],
                                  ),
                                ),

                              // My Information Card
                              Container(
                                margin: const EdgeInsets.only(bottom: 20),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8)],
                                ),
                                child: Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(20),
                                      child: Center(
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
                                                    decoration: const BoxDecoration(
                                                      color: Colors.red,
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: const Icon(Icons.close_rounded, size: 12, color: Colors.white),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        children: [
                                          _buildFieldWithIcon(_nameCtrl, widget.t('Full Name', 'پورا نام', 'Pura Naam'),
                                              Icons.person_rounded, orange, isDark, required: true),
                                          const SizedBox(height: 12),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 12),
                                            child: Row(
                                              children: [
                                                Icon(Icons.phone_rounded, size: 18, color: Colors.grey[500]),
                                                const SizedBox(width: 12),
                                                Text(_phoneCtrl.text,
                                                    style: TextStyle(fontSize: 14, color: Colors.grey[600])),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          _buildFieldWithIcon(_addressCtrl, widget.t('Address', 'پتہ', 'Pata'),
                                              Icons.location_on_rounded, orange, isDark),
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
                                              child: Text(widget.t('Save Information', 'معلومات محفوظ کریں', 'Info Save')),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Crop Details Section
                              Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(color: orange.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                                      child: Icon(Icons.grass_rounded, color: orange, size: 22),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(widget.t('Crop Details', 'فصل کی تفصیلات', 'Fasal Ki Tafseelat'),
                                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold,
                                            color: isDark ? Colors.white : Colors.black)),
                                  ],
                                ),
                              ),

                              // Crop Photos
                              Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(widget.t('Crop Photos', 'فصل کی تصاویر', 'Fasal Ki Tasaveer'),
                                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                                            color: isDark ? Colors.white70 : Colors.grey[700])),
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
                                            Text(widget.t('Tap to add photos (Max 5)', 'تصاویر شامل کریں (زیادہ سے زیادہ 5)',
                                                'Tasaveer shamil karein (Max 5)'),
                                                style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                                            if (_cropImages.isNotEmpty)
                                              Padding(
                                                padding: const EdgeInsets.only(top: 8),
                                                child: Text('${_cropImages.length}/5 ${widget.t('selected', 'منتخب', 'selected')}',
                                                    style: TextStyle(color: orange, fontWeight: FontWeight.w500)),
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
                                          itemBuilder: (context, index) {
                                            return Stack(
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
                                                      decoration: BoxDecoration(
                                                        color: Colors.black.withValues(alpha: 0.6),
                                                        shape: BoxShape.circle,
                                                      ),
                                                      child: const Icon(Icons.close_rounded, size: 14, color: Colors.white),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),

                              // Crop Type
                              Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(widget.t('Crop Type', 'فصل کی قسم', 'Fasal Ki Qisam'),
                                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                                                color: isDark ? Colors.white70 : Colors.grey[700])),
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
                                        value: _cropType,
                                        isExpanded: true,
                                        decoration: const InputDecoration(
                                          border: InputBorder.none,
                                          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                        ),
                                        dropdownColor: isDark ? const Color(0xFF2A2A2A) : Colors.white,
                                        items: cropsList.map((c) => DropdownMenuItem(
                                            value: c,
                                            child: Text(c, style: TextStyle(fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null))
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
                                        child: Text(widget.t('Select from list', 'فہرست سے انتخاب کریں', 'List se intekhab karein'),
                                            style: TextStyle(color: orange)),
                                      ),
                                  ],
                                ),
                              ),

                              // Acres
                              Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(widget.t('Acres', 'ایکڑ', 'Acre'),
                                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                                                color: isDark ? Colors.white70 : Colors.grey[700])),
                                        const Text(' *', style: TextStyle(color: Colors.red)),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    TextField(
                                      controller: _acresCtrl,
                                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                      focusNode: _acresFocus,
                                      style: TextStyle(fontSize: 14, color: isDark ? Colors.white : Colors.black),
                                      decoration: InputDecoration(
                                        hintText: widget.t('Enter acres', 'ایکڑ درج کریں', 'Acre darj karein'),
                                        prefixIcon: Icon(Icons.crop_square_rounded, size: 18, color: orange),
                                        filled: true,
                                        fillColor: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Location
                              Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(widget.t('Location', 'مقام', 'Muqam'),
                                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                                                color: isDark ? Colors.white70 : Colors.grey[700])),
                                        const Text(' *', style: TextStyle(color: Colors.red)),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    TextField(
                                      controller: _locationCtrl,
                                      focusNode: _locationFocus,
                                      style: TextStyle(fontSize: 14, color: isDark ? Colors.white : Colors.black),
                                      decoration: InputDecoration(
                                        hintText: widget.t('Village / City', 'گاؤں / شہر', 'Gaon / Shehar'),
                                        prefixIcon: Icon(Icons.location_on_rounded, size: 18, color: orange),
                                        filled: true,
                                        fillColor: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Notes
                              Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(widget.t('Notes (Optional)', 'نوٹس (اختیاری)', 'Notes (Optional)'),
                                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                                            color: isDark ? Colors.white70 : Colors.grey[700])),
                                    const SizedBox(height: 8),
                                    TextField(
                                      controller: _notesCtrl,
                                      maxLines: 3,
                                      focusNode: _notesFocus,
                                      style: TextStyle(fontSize: 14, color: isDark ? Colors.white : Colors.black),
                                      decoration: InputDecoration(
                                        hintText: widget.t('Add any additional notes', 'اضافی نوٹس شامل کریں', 'Extra notes shamil karein'),
                                        prefixIcon: Icon(Icons.note_rounded, size: 18, color: orange),
                                        filled: true,
                                        fillColor: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Ready Percentage Slider
                              Container(
                                padding: const EdgeInsets.all(16),
                                margin: const EdgeInsets.only(bottom: 20),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: orange.withValues(alpha: 0.2)),
                                ),
                                child: Column(
                                  children: [
                                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(widget.t('Crop Ready %', 'فصل تیاری %', 'Fasal Tayyari %'),
                                            style: TextStyle(fontWeight: FontWeight.w600)),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: _readyColor(_readyPercent).withValues(alpha: 0.15),
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Text('${_readyPercent.toInt()}%',
                                              style: TextStyle(fontWeight: FontWeight.bold, color: _readyColor(_readyPercent))),
                                        ),
                                      ],
                                    ),
                                    Slider(
                                      value: _readyPercent, min: 0, max: 100, divisions: 10,
                                      activeColor: _readyColor(_readyPercent),
                                      inactiveColor: _readyColor(_readyPercent).withValues(alpha: 0.2),
                                      onChanged: (v) => setState(() => _readyPercent = v),
                                    ),
                                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(widget.t('Just Planted', 'ابھی لگائی', 'Abhi Lagai'),
                                            style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                                        Text(widget.t('Ready to Harvest', 'کٹائی کے لیے تیار', 'Katai Kay Liye Tayar'),
                                            style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                                      ],
                                    ),
                                  ],
                                ),
                              ),

                              // Save Button
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: double.infinity,
                                height: 52,
                                child: ElevatedButton.icon(
                                  onPressed: _isLoading ? null : _save,
                                  icon: _isLoading
                                      ? const SizedBox(width: 20, height: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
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

                        // Tab 2: My Crops List
                        _isRefreshing && _myFasals.isEmpty
                            ? const Center(child: CircularProgressIndicator())
                            : _myFasals.isEmpty
                            ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.grass_outlined, size: 64, color: Colors.grey.withValues(alpha: 0.4)),
                              const SizedBox(height: 16),
                              Text(widget.t('No crops yet', 'ابھی کوئی فصل نہیں', 'Abhi koi fasal nahi'),
                                  style: TextStyle(color: Colors.grey[500],
                                      fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                              const SizedBox(height: 8),
                              Text(widget.t('Tap + to add your first crop', '+ پر ٹیپ کریں اپنی پہلی فصل شامل کرنے کے لیے',
                                  '+ par tap karein apni pehli fasal shamil karne ke liye'),
                                  style: TextStyle(fontSize: 12, color: Colors.grey[400])),
                              const SizedBox(height: 20),
                              ElevatedButton.icon(
                                onPressed: () {
                                  DefaultTabController.of(context).animateTo(0);
                                },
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
                            : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _myFasals.length,
                          itemBuilder: (context, index) {
                            final f = _myFasals[index];
                            final displayCrop = _getDisplayCrop(f.cropType);
                            return TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: 1),
                              duration: Duration(milliseconds: 300 + (index * 50)),
                              curve: Curves.easeOut,
                              builder: (context, value, child) {
                                return Opacity(
                                  opacity: value,
                                  child: Transform.translate(
                                    offset: Offset(0, 20 * (1 - value)),
                                    child: child,
                                  ),
                                );
                              },
                              child: Dismissible(
                                key: Key(f.id.toString()),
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
                                      Text(widget.t('Delete', 'حذف', 'Delete'),
                                          style: const TextStyle(color: Colors.white, fontSize: 11)),
                                    ],
                                  ),
                                ),
                                confirmDismiss: (_) async {
                                  _deleteFasalWithUndo(f);
                                  return false;
                                },
                                child: GestureDetector(
                                  onTap: () => _showCropDetails(f),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    margin: const EdgeInsets.only(bottom: 12),
                                    decoration: BoxDecoration(
                                      color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8)],
                                      border: Border.all(color: orange.withValues(alpha: 0.2)),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 55, height: 55,
                                            decoration: BoxDecoration(
                                              color: orange.withValues(alpha: 0.1),
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: _getCropThumbnail(f),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(displayCrop,
                                                    style: TextStyle(fontWeight: FontWeight.bold,
                                                        fontSize: 15, color: isDark ? Colors.white : Colors.black,
                                                        fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                                                Text('${f.acres.toStringAsFixed(1)} ${_t('acres', 'ایکڑ', 'acres')}',
                                                    style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                                                Row(
                                                  children: [
                                                    Icon(Icons.location_on_rounded, size: 10, color: Colors.grey[500]),
                                                    const SizedBox(width: 4),
                                                    Expanded(
                                                      child: Text(f.location,
                                                          style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                                                          maxLines: 1,
                                                          overflow: TextOverflow.ellipsis),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                                color: _readyColor(f.readyPercent).withValues(alpha: 0.1),
                                                borderRadius: BorderRadius.circular(12)),
                                            child: Text('${f.readyPercent.toInt()}%',
                                                style: TextStyle(color: _readyColor(f.readyPercent),
                                                    fontWeight: FontWeight.bold, fontSize: 12)),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.edit_rounded, color: Colors.blue, size: 18),
                                            onPressed: () {
                                              _startEdit(f);
                                              DefaultTabController.of(context).animateTo(0);
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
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

  @override
  void dispose() {
    _animationController.dispose();
    _listAnimationController.dispose();
    _customCtrl.dispose();
    _acresCtrl.dispose();
    _locationCtrl.dispose();
    _notesCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _acresFocus.dispose();
    _locationFocus.dispose();
    _notesFocus.dispose();
    _nameFocus.dispose();
    _addressFocus.dispose();
    _undoTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

// OPERATORS SCREEN (Farmer Side) - COMPLETE FIXED
// Only shows operators who have received reviews from farmers
// ─────────────────────────────────────────────────────────────────────────────

class _OperatorsScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final String farmerPhone;

  const _OperatorsScreen({required this.selectedLang, required this.t,
    required this.isUrdu, required this.farmerPhone});

  @override
  State<_OperatorsScreen> createState() => _OperatorsScreenState();
}

class _OperatorsScreenState extends State<_OperatorsScreen> {
  List<Map<String, dynamic>> _operators = [];
  List<FasalInfoData> _allFasals = [];
  List<Deal> _allDeals = [];
  List<Review> _allReviews = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      _allDeals = await database.getAllDeals();
      _allFasals = await database.getAllFasalInfo();
      _allReviews = await database.getAllReviews();

      // ✅ ONLY operators who have received reviews from FARMERS
      final allOperatorPhones = _allReviews
          .where((r) => r.fromRole == 'farmer')
          .map((r) => r.toPhone)
          .toSet();

      final List<Map<String, dynamic>> ops = [];

      for (final phone in allOperatorPhones) {
        // Only reviews from farmers for this operator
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
      setState(() => _operators = ops);
    } catch (e) {
      debugPrint('Error loading operators: $e');
    } finally {
      setState(() => _isLoading = false);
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
    final fasal = _allFasals.firstWhere(
          (f) => f.farmerPhone == phone,
      orElse: () => FasalInfoData(
        id: 0, farmerPhone: '', farmerName: _t('Unknown', 'نامعلوم', 'Unknown'),
        cropType: '', acres: 0, readyPercent: 0, location: '',
        photoPath: null, notes: '', isAvailable: false,
        isDeleted: false,     // ✅ ADD THIS
        deletedAt: null,      // ✅ ADD THIS
        updatedAt: DateTime.now(),
      ),
    );
    return fasal.farmerName;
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
          id: 0, farmerPhone: '', farmerName: '', cropType: _t('Unknown', 'نامعلوم', 'Unknown'),
          acres: 0, readyPercent: 0, location: '',
          photoPath: null, notes: '', isAvailable: false,
          isDeleted: false,     // ✅ ADD THIS
          deletedAt: null,      // ✅ ADD THIS
          updatedAt: DateTime.now(),
        ),
      );
      return _getDisplayCrop(fasal.cropType);
    }
    return _t('General', 'عام', 'General');
  }

  Future<List<Map<String, dynamic>>> _enrichReviewsWithInfo(List<Review> reviews) async {
    List<Map<String, dynamic>> enriched = [];
    for (final rev in reviews) {
      final farmerName = _getFarmerNameByPhone(rev.fromPhone);
      final cropName = _getCropNameForDeal(rev.fromPhone, rev.toPhone);
      enriched.add({
        'review': rev,
        'farmerName': farmerName,
        'cropName': cropName,
      });
    }
    enriched.sort((a, b) => b['review'].createdAt.compareTo(a['review'].createdAt));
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

  void _showAllReviews(String operatorPhone, List<Map<String, dynamic>> enrichedReviews, String operatorName) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    double avgRating = 0;
    if (enrichedReviews.isNotEmpty) {
      double sum = 0;
      for (var r in enrichedReviews) {
        sum += (r['review'] as Review).rating;
      }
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
          textDirection: TextDirection.ltr,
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
                Container(padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(children: [
                    Text(_t('Operator Reviews', 'آپریٹر کے جائزے', 'Operator Ke Reviews'),
                        textDirection: TextDirection.ltr,
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black,
                            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                    const SizedBox(height: 6),
                    Text(operatorName, textDirection: TextDirection.ltr,
                        style: TextStyle(fontSize: 16, color: Colors.grey[600], fontWeight: FontWeight.w500)),
                    if (avgRating > 0)
                      Padding(padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          ...List.generate(avgRating.floor(), (i) => const Icon(Icons.star, size: 20, color: Color(0xFFF9A825))),
                          if (avgRating % 1 > 0) const Icon(Icons.star_half, size: 20, color: Color(0xFFF9A825)),
                          const SizedBox(width: 10),
                          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: Color(0xFFF9A825).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                            child: Text('${avgRating.toStringAsFixed(1)} (${enrichedReviews.length})',
                                textDirection: TextDirection.ltr,
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFFF9A825))),
                          ),
                        ]),
                      ),
                  ]),
                ),
                const Divider(thickness: 1, height: 20),
                Expanded(child: enrichedReviews.isEmpty
                    ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.star_outline, size: 60, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(_t('No reviews yet', 'ابھی کوئی جائزہ نہیں', 'Abhi koi review nahi'),
                      textDirection: TextDirection.ltr,
                      style: TextStyle(fontSize: 16, color: Colors.grey[500])),
                ]))
                    : ListView.builder(controller: sc, padding: const EdgeInsets.all(16), itemCount: enrichedReviews.length,
                    itemBuilder: (context, index) {
                      final item = enrichedReviews[index];
                      final rev = item['review'] as Review;
                      final farmerName = item['farmerName'] as String;
                      final cropName = item['cropName'] as String;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF8F9FA),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Container(width: 48, height: 48,
                                decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.12), shape: BoxShape.circle),
                                child: Icon(Icons.person_rounded, size: 24, color: Colors.green[700])),
                            const SizedBox(width: 12),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(farmerName, textDirection: TextDirection.ltr,
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold,
                                      color: isDark ? Colors.white : Colors.black,
                                      fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                              Text('+92 ${rev.fromPhone}', textDirection: TextDirection.ltr,
                                  style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                            ])),
                            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                                child: Text(_formatDate(rev.createdAt), textDirection: TextDirection.ltr,
                                    style: TextStyle(fontSize: 11, color: Colors.grey[500]))),
                          ]),
                          const SizedBox(height: 10),
                          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(16)),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Icon(Icons.grass_rounded, size: 14, color: Colors.green[600]),
                              const SizedBox(width: 6),
                              Text(cropName, textDirection: TextDirection.ltr,
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.green[700])),
                            ]),
                          ),
                          const SizedBox(height: 10),
                          Row(children: [
                            ...List.generate(rev.rating.toInt(), (i) => const Icon(Icons.star, size: 16, color: Color(0xFFF9A825))),
                            if (rev.rating % 1 > 0) const Icon(Icons.star_half, size: 16, color: Color(0xFFF9A825)),
                            const SizedBox(width: 10),
                            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(color: Color(0xFFF9A825).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                              child: Text(_getRatingText(rev.rating), textDirection: TextDirection.ltr,
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFF9A825))),
                            ),
                          ]),
                          if (rev.comment.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Container(padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: isDark ? Colors.grey[800] : Colors.white, borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: Colors.grey.withValues(alpha: 0.1))),
                              child: Row(children: [
                                Icon(Icons.format_quote_rounded, size: 16, color: Colors.grey[400]),
                                const SizedBox(width: 8),
                                Expanded(child: Text(rev.comment, textDirection: TextDirection.ltr,
                                    style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic,
                                        color: isDark ? Colors.grey[300] : Colors.grey[700],
                                        fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null))),
                              ]),
                            ),
                          ],
                        ]),
                      );
                    }),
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

    return Directionality(
      textDirection: TextDirection.ltr,
      child: RefreshIndicator(
        onRefresh: _load,
        color: orange,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _operators.isEmpty
            ? ListView(children: [
          const SizedBox(height: 100),
          Center(child: Column(children: [
            Icon(Icons.people_outline_rounded, size: 80, color: Colors.grey.withValues(alpha: 0.4)),
            const SizedBox(height: 16),
            Text(_t('No operators found', 'کوئی آپریٹر نہیں ملا', 'Koi operator nahi mila'),
                textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: 16, color: Colors.grey[500], fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null),
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(_t('Operators will appear here when farmers give them reviews',
                'آپریٹرز یہاں نظر آئیں گے جب کسان انہیں جائزے دیں گے',
                'Operators yahan nazar aayein ge jab kisan unhen reviews dein ge'),
                textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: 13, color: Colors.grey[400], fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null),
                textAlign: TextAlign.center),
          ])),
        ])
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
              child: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(width: 60, height: 60,
                      decoration: BoxDecoration(color: const Color(0xFF2E7D32).withValues(alpha: 0.12), shape: BoxShape.circle),
                      child: const Icon(Icons.agriculture_rounded, color: Color(0xFF2E7D32), size: 30)),
                  const SizedBox(width: 16),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(name, textDirection: TextDirection.ltr,
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black,
                            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                    Text('+92 $phone', textDirection: TextDirection.ltr,
                        style: TextStyle(fontSize: 13, color: Colors.grey[500])),
                    const SizedBox(height: 6),
                    GestureDetector(onTap: () => _showAllReviews(phone, allReviews, name),
                      child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: Color(0xFFF9A825).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          ...List.generate(rating.floor(), (i) => const Icon(Icons.star, size: 14, color: Color(0xFFF9A825))),
                          if (rating % 1 > 0) const Icon(Icons.star_half, size: 14, color: Color(0xFFF9A825)),
                          const SizedBox(width: 6),
                          Text('${rating.toStringAsFixed(1)} ($reviewCount)', textDirection: TextDirection.ltr,
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFF9A825))),
                          const SizedBox(width: 4),
                          Icon(Icons.chevron_right_rounded, size: 14, color: Color(0xFFF9A825)),
                        ]),
                      ),
                    ),
                  ])),
                ]),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 12),
                // Recent Reviews Preview - ONLY SHOWS IF REVIEWS EXIST
                if (allReviews.isNotEmpty) ...[
                  Text(_t('Recent Reviews', 'حالیہ جائزے', 'Haliya Reviews'),
                      textDirection: TextDirection.ltr,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white70 : Colors.grey[700])),
                  const SizedBox(height: 10),
                  ...allReviews.take(2).map((item) {
                    final rev = item['review'] as Review;
                    final farmerName = item['farmerName'] as String;
                    final cropName = item['cropName'] as String;
                    return Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF8F9FA), borderRadius: BorderRadius.circular(16)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Icon(Icons.person_rounded, size: 14, color: Colors.grey[500]),
                          const SizedBox(width: 6),
                          Expanded(child: Text('$farmerName • $cropName', textDirection: TextDirection.ltr,
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500,
                                  color: isDark ? Colors.white70 : Colors.grey[700]))),
                          Row(children: List.generate(rev.rating.toInt(), (i) => const Icon(Icons.star, size: 12, color: Color(0xFFF9A825)))),
                        ]),
                        if (rev.comment.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(rev.comment, textDirection: TextDirection.ltr,
                              style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                        ],
                      ]),
                    );
                  }),
                ],
                const SizedBox(height: 12),
                SizedBox(width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _showAllReviews(phone, allReviews, name),
                    icon: const Icon(Icons.list_alt_rounded, size: 18, color: Color(0xFF1976D2)),
                    label: Text('${_t('View All Reviews', 'تمام جائزے دیکھیں', 'Tamam Reviews Dekhein')} ($reviewCount)',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.blue[700])),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.blue[700],
                      side: BorderSide(color: Colors.blue[700]!),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
                // Info note about giving reviews
                Padding(padding: const EdgeInsets.only(top: 10),
                  child: Row(children: [
                    Icon(Icons.info_outline_rounded, size: 12, color: Colors.grey[500]),
                    const SizedBox(width: 6),
                    Expanded(child: Text(
                        _t('To give a review, go to My Deals → Accepted tab',
                            'ریویو دینے کے لیے میرے سودے → منظور شدہ ٹیب پر جائیں',
                            'Review dene ke liye Mere Saude → Accepted tab par jayein'),
                        textDirection: TextDirection.ltr,
                        style: TextStyle(fontSize: 10, color: Colors.grey[500]))),
                  ]),
                ),
              ])),
            );
          },
        ),
      ),
    );
  }
}
// ─────────────────────────────────────────────────────────────────────────────
// MY DEALS SCREEN (Farmer Side) - COMPLETE FINAL
// ─────────────────────────────────────────────────────────────────────────────

class _MyDealsScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final String farmerPhone;

  const _MyDealsScreen({required this.selectedLang, required this.t,
    required this.isUrdu, required this.farmerPhone});

  @override
  State<_MyDealsScreen> createState() => _MyDealsScreenState();
}

class _MyDealsScreenState extends State<_MyDealsScreen> {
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
      });
    } catch (e) {
      debugPrint('Error loading deals: $e');
    } finally {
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
    final fasal = _allFasals.firstWhere(
          (f) => f.farmerPhone == phone,
      orElse: () => FasalInfoData(
        id: 0, farmerPhone: '', farmerName: _t('Unknown', 'نامعلوم', 'Unknown'),
        cropType: '', acres: 0, readyPercent: 0, location: '',
        photoPath: null, notes: '', isAvailable: false,
        isDeleted: false,     // ✅ ADD THIS
        deletedAt: null,      // ✅ ADD THIS
        updatedAt: DateTime.now(),
      ),
    );
    return fasal.farmerName;
  }

  String _getCropNameForDeal(int fasalInfoId) {
    final fasal = _allFasals.firstWhere(
          (f) => f.id == fasalInfoId,
      orElse: () => FasalInfoData(
        id: 0, farmerPhone: '', farmerName: '', cropType: _t('Unknown', 'نامعلوم', 'Unknown'),
        acres: 0, readyPercent: 0, location: '', photoPath: null, notes: '',
        isAvailable: false,
        isDeleted: false,     // ✅ ADD THIS
        deletedAt: null,      // ✅ ADD THIS
        updatedAt: DateTime.now(),
      ),
    );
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

  Future<void> _deleteDeal(Deal deal) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(_t('Delete Deal', 'سودا حذف کریں', 'Deal Hatao')),
          content: Text(_t('Are you sure?', 'کیا آپ یقین رکھتے ہیں؟', 'Kya aap sure hain?')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_t('Cancel', 'منسوخ', 'Cancel'))),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              child: Text(_t('Delete', 'حذف کریں', 'Delete')),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      try {
        _lastDeletedDeal = deal;
        await database.deleteDeal(deal.id);
        await _load();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_t('Deal deleted', 'سودا حذف ہو گیا', 'Deal delete ho gaya')),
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
            if (mounted) _lastDeletedDeal = null;
          });
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(_t('Error deleting deal', 'خرابی', 'Error')), backgroundColor: Colors.red),
          );
        }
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_t('Deal restored!', 'سودا واپس آ گیا!', 'Deal wapas aa gaya!')),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_t('Error restoring deal', 'خرابی', 'Error')), backgroundColor: Colors.red),
        );
      }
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
          textDirection: TextDirection.ltr,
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
                    textDirection: TextDirection.ltr,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black,
                        fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                const Divider(thickness: 1, height: 20),
                Expanded(
                  child: myReviews.isEmpty
                      ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.star_outline, size: 60, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(_t('No reviews yet', 'ابھی کوئی جائزہ نہیں', 'Abhi koi review nahi'),
                            textDirection: TextDirection.ltr,
                            style: TextStyle(fontSize: 16, color: Colors.grey[500])),
                      ],
                    ),
                  )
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
                                  decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.12), shape: BoxShape.circle),
                                  child: const Icon(Icons.agriculture_rounded, size: 24, color: Colors.orange),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(_t('Operator', 'آپریٹر', 'Operator'),
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: isDark ? Colors.white : Colors.black,
                                          fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                                        ),
                                      ),
                                      Text('+92 ${rev.fromPhone}',
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(_getFullDateTime(rev.createdAt),
                                      textDirection: TextDirection.ltr,
                                      style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.green.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.grass_rounded, size: 14, color: Colors.green[600]),
                                  const SizedBox(width: 6),
                                  Text(cropName,
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.green[700]),
                                  ),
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
                                    textDirection: TextDirection.ltr,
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
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.format_quote_rounded, size: 16, color: Colors.grey[400]),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(rev.comment,
                                        textDirection: TextDirection.ltr,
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
          textDirection: TextDirection.ltr,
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
                    textDirection: TextDirection.ltr,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black,
                        fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null)),
                const SizedBox(height: 8),
                Text('+92 $operatorPhone', textDirection: TextDirection.ltr,
                    style: TextStyle(fontSize: 14, color: Colors.grey[500])),
                if (avgRating > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ...List.generate(avgRating.floor(), (i) => const Icon(Icons.star, size: 18, color: Color(0xFFF9A825))),
                        if (avgRating % 1 > 0) const Icon(Icons.star_half, size: 18, color: Color(0xFFF9A825)),
                        const SizedBox(width: 10),
                        Text('${avgRating.toStringAsFixed(1)} (${allReviews.length})',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                const Divider(thickness: 1, height: 20),
                Expanded(
                  child: allReviews.isEmpty
                      ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.star_outline, size: 60, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(_t('No reviews yet', 'ابھی کوئی جائزہ نہیں', 'Abhi koi review nahi'),
                            textDirection: TextDirection.ltr,
                            style: TextStyle(fontSize: 16, color: Colors.grey[500])),
                      ],
                    ),
                  )
                      : ListView.builder(
                    controller: sc,
                    padding: const EdgeInsets.all(16),
                    itemCount: allReviews.length,
                    itemBuilder: (context, index) {
                      final rev = allReviews[index];
                      final reviewerName = _getFarmerNameByPhone(rev.fromPhone);
                      final cropName = _getCropNameForDeal(
                        _deals.firstWhere(
                              (d) => d.operatorPhone == operatorPhone && d.farmerPhone == rev.fromPhone,
                          orElse: () => _deals.first,
                        ).fasalInfoId,
                      );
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
                                  decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.12), shape: BoxShape.circle),
                                  child: Icon(Icons.person_rounded, size: 24, color: Colors.green[700]),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(reviewerName,
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: isDark ? Colors.white : Colors.black,
                                          fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                                        ),
                                      ),
                                      Text('+92 ${rev.fromPhone}',
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(_getFullDateTime(rev.createdAt),
                                      textDirection: TextDirection.ltr,
                                      style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.green.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.grass_rounded, size: 14, color: Colors.green[600]),
                                  const SizedBox(width: 6),
                                  Text(cropName,
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.green[700]),
                                  ),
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
                                    textDirection: TextDirection.ltr,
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
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.format_quote_rounded, size: 16, color: Colors.grey[400]),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(rev.comment,
                                        textDirection: TextDirection.ltr,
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
          String ratingText = _getRatingText(rating);
          return Directionality(
            textDirection: TextDirection.ltr,
            child: AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              contentPadding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
              title: Text(
                isEditing ? _t('Edit Review', 'جائزہ ترمیم کریں', 'Review Tarmeem Karein') : _t('Give Review', 'جائزہ دیں', 'Review Dein'),
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                    fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.grass_rounded, size: 14, color: Colors.green[600]),
                          const SizedBox(width: 6),
                          Text(cropName, textDirection: TextDirection.ltr,
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.green[700])),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text('+92 ${deal.operatorPhone}', textDirection: TextDirection.ltr,
                        style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                    const SizedBox(height: 16),
                    Text(_t('Rating', 'ریٹنگ', 'Rating'), textDirection: TextDirection.ltr,
                        style: const TextStyle(fontSize: 13)),
                    const SizedBox(height: 6),
                    Wrap(
                      alignment: WrapAlignment.center,
                      children: List.generate(5, (i) => IconButton(
                        icon: Icon(i < rating ? Icons.star : Icons.star_border, color: Colors.amber, size: 28),
                        onPressed: () => setS(() { rating = i + 1.0; ratingText = _getRatingText(rating); }),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                      )),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(color: Colors.amber.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                      child: Text(ratingText, textDirection: TextDirection.ltr,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.amber[800])),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: TextEditingController(text: comment),
                      onChanged: (value) => comment = value,
                      maxLines: 2,
                      textDirection: TextDirection.ltr,
                      decoration: InputDecoration(
                        hintText: _t('Write your review...', 'اپنا جائزہ لکھیں...', 'Apna review likhein...'),
                        hintTextDirection: TextDirection.ltr,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        filled: true,
                        fillColor: isDark ? Colors.grey[800] : Colors.grey[100],
                      ),
                      style: TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(_t('Cancel', 'منسوخ', 'Cancel'), textDirection: TextDirection.ltr),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: rating == 0 ? null : () async {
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
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(isEditing
                                        ? _t('Review updated!', 'جائزہ اپ ڈیٹ!', 'Review updated!')
                                        : _t('Review submitted!', 'جائزہ جمع!', 'Review submitted!'),
                                        textDirection: TextDirection.ltr),
                                    backgroundColor: isEditing ? Colors.blue : Colors.green,
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isEditing ? Colors.blue : Colors.green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: Text(isEditing ? _t('Update', 'اپڈیٹ', 'Update') : _t('Submit', 'جمع', 'Submit'),
                                textDirection: TextDirection.ltr),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(status == 'accepted'
          ? _t('✅ Deal accepted!', '✅ سودا قبول!', '✅ Deal qabool!')
          : _t('❌ Deal rejected', '❌ سودا مسترد', '❌ Deal reject')),
      backgroundColor: status == 'accepted' ? Colors.green : Colors.red,
      duration: const Duration(seconds: 2),
    ));
  }

  List<Deal> get _filtered => _deals.where((d) => d.status == _tab).toList();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);
    final filteredDeals = _filtered;
    final operatorReviewsCount = _getReviewsFromOperatorsToFarmer().length;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        children: [
          // ✅ FIXED TABS - Clean and properly visible
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _tab = 'pending'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: _tab == 'pending' ? orange.withValues(alpha: 0.15) : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _tab == 'pending' ? orange : Colors.grey.withValues(alpha: 0.3),
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        _t('Pending', 'زیر التواء', 'Pending'),
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _tab == 'pending' ? orange : Colors.grey[600],
                          fontWeight: _tab == 'pending' ? FontWeight.w600 : FontWeight.w500,
                          fontSize: 13,
                          fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _tab = 'accepted'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: _tab == 'accepted' ? orange.withValues(alpha: 0.15) : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _tab == 'accepted' ? orange : Colors.grey.withValues(alpha: 0.3),
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        _t('Accepted', 'منظور', 'Accepted'),
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _tab == 'accepted' ? orange : Colors.grey[600],
                          fontWeight: _tab == 'accepted' ? FontWeight.w600 : FontWeight.w500,
                          fontSize: 13,
                          fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _tab = 'rejected'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: _tab == 'rejected' ? orange.withValues(alpha: 0.15) : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _tab == 'rejected' ? orange : Colors.grey.withValues(alpha: 0.3),
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        _t('Rejected', 'مسترد', 'Rejected'),
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _tab == 'rejected' ? orange : Colors.grey[600],
                          fontWeight: _tab == 'rejected' ? FontWeight.w600 : FontWeight.w500,
                          fontSize: 13,
                          fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: _showOperatorReviewsForFarmer,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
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
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w500),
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
                      _tab == 'pending' ? Icons.hourglass_empty_rounded
                          : _tab == 'accepted' ? Icons.check_circle_outline_rounded
                          : Icons.cancel_outlined,
                      size: 60,
                      color: Colors.grey.withValues(alpha: 0.4),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _tab == 'pending'
                          ? _t('No pending deals', 'کوئی زیر التواء سودا نہیں', 'Koi pending deal nahi')
                          : _tab == 'accepted'
                          ? _t('No accepted deals', 'کوئی منظور شدہ سودا نہیں', 'Koi accepted deal nahi')
                          : _t('No rejected deals', 'کوئی مسترد شدہ سودا نہیں', 'Koi rejected deal nahi'),
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[500],
                        fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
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

                  return Dismissible(
                    key: Key(deal.id.toString()),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.delete_rounded, color: Colors.white, size: 24),
                          const SizedBox(height: 4),
                          Text(
                            _t('Delete', 'حذف', 'Delete'),
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(color: Colors.white, fontSize: 11),
                          ),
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
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                        border: Border.all(color: statusColor.withValues(alpha: 0.25), width: 1.5),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header Row
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    deal.status == 'accepted'
                                        ? Icons.check_circle_rounded
                                        : deal.status == 'rejected'
                                        ? Icons.cancel_rounded
                                        : Icons.pending_rounded,
                                    color: statusColor,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        cropName,
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                          color: isDark ? Colors.white : Colors.black,
                                        ),
                                      ),
                                      Text(
                                        '+92 ${deal.operatorPhone}',
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                      ),
                                      const SizedBox(height: 3),
                                      Row(
                                        children: [
                                          Icon(Icons.access_time_rounded, size: 10, color: Colors.grey[500]),
                                          const SizedBox(width: 4),
                                          Text(
                                            _formatDateTime(deal.createdAt),
                                            textDirection: TextDirection.ltr,
                                            style: TextStyle(fontSize: 9, color: Colors.grey[500]),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: statusColor),
                                  ),
                                ),
                              ],
                            ),

                            // Rating Preview for Accepted
                            if (deal.status == 'accepted' && allReviews.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Row(
                                  children: [
                                    ...List.generate(
                                      5,
                                          (i) => Icon(
                                        i < (allReviews.fold(0.0, (s, r) => s + r.rating) / allReviews.length).floor()
                                            ? Icons.star
                                            : Icons.star_border,
                                        size: 11,
                                        color: const Color(0xFFF9A825),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '(${allReviews.length})',
                                      textDirection: TextDirection.ltr,
                                      style: TextStyle(fontSize: 9, color: Colors.grey[500]),
                                    ),
                                  ],
                                ),
                              ),

                            // PENDING: Accept/Reject Buttons
                            if (deal.status == 'pending') ...[
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () => _update(deal.id, 'rejected'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.red,
                                        side: const BorderSide(color: Colors.red, width: 1.5),
                                        padding: const EdgeInsets.symmetric(vertical: 10),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      ),
                                      child: Text(
                                        _t('Reject', 'مسترد', 'Reject'),
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => _update(deal.id, 'accepted'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(vertical: 10),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      ),
                                      child: Text(
                                        _t('Accept', 'قبول', 'Accept'),
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],

                            // ACCEPTED: View Reviews + Give/Edit Review Buttons
                            if (deal.status == 'accepted') ...[
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => _viewAllOperatorReviews(deal.operatorPhone),
                                      icon: Icon(Icons.list_alt_rounded, size: 15, color: Colors.blue[600]),
                                      label: Text(
                                        '${_t('View All', 'سب دیکھیں', 'Sab Dekhein')} (${allReviews.length})',
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.blue[600]),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        side: BorderSide(color: Colors.blue[600]!),
                                        padding: const EdgeInsets.symmetric(vertical: 10),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: hasReviewed
                                        ? OutlinedButton.icon(
                                      onPressed: () => _showGiveReviewDialog(deal),
                                      icon: Icon(Icons.edit_rounded, size: 15, color: Colors.amber[700]),
                                      label: Text(
                                        _t('Edit', 'ترمیم', 'Edit'),
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.amber[700]),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        side: BorderSide(color: Colors.amber[700]!),
                                        padding: const EdgeInsets.symmetric(vertical: 10),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      ),
                                    )
                                        : ElevatedButton.icon(
                                      onPressed: () => _showGiveReviewDialog(deal),
                                      icon: const Icon(Icons.star_rate_rounded, size: 15),
                                      label: Text(
                                        _t('Give Review', 'جائزہ دیں', 'Review Dein'),
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.amber,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(vertical: 10),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              // Farmer's own review preview - Clean design
                              if (hasReviewed && farmerReview != null && farmerReview.comment.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        farmerReview.comment,
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(fontSize: 12, color: isDark ? Colors.white : Colors.black87),                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.end,
                                        children: [
                                          Icon(Icons.access_time_rounded, size: 10, color: Colors.grey[500]),
                                          const SizedBox(width: 4),
                                          Text(
                                            _getFullDateTime(farmerReview.createdAt),
                                            textDirection: TextDirection.ltr,
                                            style: TextStyle(fontSize: 9, color: Colors.grey[500]),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],

                            // REJECTED: Info message
                            if (deal.status == 'rejected') ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.red.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.info_outline_rounded, size: 14, color: Colors.red.shade400),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _t('This deal was rejected', 'یہ سودا مسترد کر دیا گیا تھا', 'Yeh deal reject kar di gayi thi'),
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(fontSize: 11, color: Colors.red.shade700),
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
    );
  }
}
// ── Farmer Profile Screen ─────────────────────────────────────────────────────
class _FarmerProfileScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final String farmerPhone;
  final String farmerName;
  final VoidCallback onLogout;
  final Function(String) onNameUpdated;

  const _FarmerProfileScreen({required this.selectedLang, required this.t,
    required this.isUrdu, required this.farmerPhone, required this.farmerName,
    required this.onLogout, required this.onNameUpdated});

  @override
  State<_FarmerProfileScreen> createState() => _FarmerProfileScreenState();
}

class _FarmerProfileScreenState extends State<_FarmerProfileScreen> {
  String _selectedLang = 'en';
  String _name = '';
  String _cnic = '';
  String _address = '';
  File? _profilePic;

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

  // ✅ Pick profile picture
  Future<void> _pickProfilePic() async {
    final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery, imageQuality: 70);
    if (picked != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('profile_pic', picked.path);
      setState(() => _profilePic = File(picked.path));
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_t(
            '✅ Profile photo updated!', '✅ تصویر اپ ڈیٹ!', '✅ Photo update!')),
        backgroundColor: Colors.green,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme
        .of(context)
        .brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);

    return RefreshIndicator(
      onRefresh: _loadData,
      color: orange,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // ✅ Profile card with photo
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark ? [
                    const Color(0xFF7B3F00),
                    const Color(0xFFF57C00)
                  ]
                      : [const Color(0xFFF57C00), const Color(0xFFFF9800)],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(color: orange.withValues(alpha: 0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 5))
                ],
              ),
              child: Row(
                children: [
                  // ✅ Tappable profile photo
                  GestureDetector(
                    onTap: _pickProfilePic,
                    child: Stack(
                      children: [
                        Container(
                          width: 70, height: 70,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: _profilePic != null
                              ? ClipOval(child: Image.file(
                              _profilePic!, fit: BoxFit.cover))
                              : const Icon(Icons.person_rounded, color: Colors
                              .white, size: 38),
                        ),
                        Positioned(
                          bottom: 0, right: 0,
                          child: Container(
                            width: 22, height: 22,
                            decoration: BoxDecoration(
                                color: Colors.white, shape: BoxShape.circle,
                                border: Border.all(color: orange, width: 1.5)),
                            child: Icon(Icons.camera_alt_rounded, size: 12,
                                color: orange),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_name, style: const TextStyle(fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white)),
                        Text('+92 ${widget.farmerPhone}',
                            style: TextStyle(fontSize: 13, color: Colors.white
                                .withValues(alpha: 0.85))),
                        if (_cnic.isNotEmpty)
                          Text('CNIC: $_cnic', style: TextStyle(fontSize: 11,
                              color: Colors.white.withValues(alpha: 0.8))),
                        if (_address.isNotEmpty)
                          Text(_address, style: TextStyle(fontSize: 11,
                              color: Colors.white.withValues(alpha: 0.8)),
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: Colors.white
                              .withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(10)),
                          child: Text(_t('Farmer', 'کسان', 'Kisan'),
                              style: const TextStyle(
                                  fontSize: 11, color: Colors.white)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),
            // Photo hint
            Text(_t('Tap photo to change profile picture',
                'تصویر تبدیل کرنے کے لیے دبائیں',
                'Photo change karne ke liye dabao'),
                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                textAlign: TextAlign.center),

            const SizedBox(height: 24),

            // Language
            _section(_t('Language', 'زبان', 'Zabaan'), isDark),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: _card(isDark),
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
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: _card(isDark),
                    child: Row(children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                            color: orange.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10)),
                        child: Icon(dark ? Icons.wb_sunny_rounded : Icons
                            .nightlight_rounded, color: orange),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(
                        dark ? _t('Switch to Light', 'روشن تھیم', 'Light Theme')
                            : _t('Switch to Dark', 'تاریک تھیم', 'Dark Theme'),
                        style: TextStyle(fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white : Colors.black,
                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                      )),
                      Icon(Icons.arrow_forward_ios_rounded, size: 14,
                          color: Colors.grey[400]),
                    ]),
                  ),
                );
              },
            ),

            const SizedBox(height: 20),

            // About
            _section(_t('About', 'معلومات', 'About'), isDark),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: _card(isDark),
              child: Column(children: [
                _infoRow(Icons.agriculture_rounded, 'HarvestMate v1.0', isDark,
                    orange),
                const Divider(height: 20),
                _infoRow(Icons.school_rounded,
                    'Riphah International University Sahiwal', isDark, orange),
                const Divider(height: 20),
                _infoRow(Icons.people_rounded, 'Fatima Saleem & Maham Arshad',
                    isDark, orange),
              ]),
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity, height: 52,
              child: ElevatedButton.icon(
                onPressed: widget.onLogout,
                icon: const Icon(Icons.logout_rounded),
                label: Text(_t('Logout', 'لاگ آؤٹ', 'Logout'),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red, foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14))),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, bool isDark) =>
      Align(
        alignment: Alignment.centerLeft,
        child: Text(
            title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold,
            color: isDark ? Colors.white70 : Colors.grey[700],
            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
      );

  BoxDecoration _card(bool isDark) =>
      BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)
        ],
      );

  Widget _langChip(String label, String lang, Color primary, bool isDark) {
    final isSelected = _selectedLang == lang;
    return GestureDetector(
      onTap: () => _changeLang(lang),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? primary.withValues(alpha: 0.15) : Colors
              .transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: isSelected ? primary : Colors.grey.withValues(alpha: 0.3),
              width: 1.5),
        ),
        child: Text(label, textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                color: isSelected ? primary : (isDark
                    ? Colors.grey[400]
                    : Colors.grey[700]))),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text, bool isDark, Color color) =>
      Row(
        children: [
          Container(padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, color: color, size: 18)),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: TextStyle(fontSize: 12,
              color: isDark ? Colors.white70 : Colors.grey[700]))),
        ],
      );
}