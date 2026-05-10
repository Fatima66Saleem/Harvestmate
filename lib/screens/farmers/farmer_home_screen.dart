import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import '../../utils/language_manager.dart';
import '../../main.dart';
import '../../db/database.dart';
import '../../screens/login/role_selection_screen.dart';
import 'package:drift/drift.dart' show Value;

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

  // ✅ FIX: Nav titles ALWAYS English
  final List<String> _navTitles = [
    'Home', 'My Crop', 'Operators', 'Deals', 'Profile'
  ];

  final List<String> _titlesUr = [
    'ہوم', 'میری فصل', 'آپریٹرز', 'سودے', 'پروفائل'
  ];
  final List<String> _titlesRoman = [
    'Ghar', 'Meri Fasal', 'Operators', 'Deals', 'Profile'
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
    languageNotifier.addListener(_onLangChange);
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeIn),
    );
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
    if (_selectedLang == 'ur') return _titlesUr[_currentIndex];
    if (_selectedLang == 'roman_ur') return _titlesRoman[_currentIndex];
    return _navTitles[_currentIndex];
  }

  Future<bool> _onWillPop() async {
    if (_currentIndex != 0) {
      setState(() => _currentIndex = 0);
      return false;
    }
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text(_t(
            'Exit App', 'ایپ بند کریں', 'App band karein')),
        content: Text(_t(
            'Are you sure you want to exit?',
            'کیا آپ واقعی ایپ بند کرنا چاہتے ہیں؟',
            'Kya aap waqai app band karna chahte hain?')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(_t('Cancel', 'منسوخ', 'Cancel'))),
          ElevatedButton(
              onPressed: () => SystemNavigator.pop(),
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white),
              child:
              Text(_t('Exit', 'بند کریں', 'Band Karein'))),
        ],
      ),
    );
    return shouldExit ?? false;
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title:
        Text(_t('Logout', 'لاگ آؤٹ', 'Logout')),
        content: Text(_t(
            'Are you sure you want to logout?',
            'کیا آپ لاگ آؤٹ کرنا چاہتے ہیں؟',
            'Kya aap logout karna chahte hain?')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(_t('Cancel', 'منسوخ', 'Cancel'))),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white),
              child: Text(_t('Logout', 'لاگ آؤٹ', 'Logout'))),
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
          MaterialPageRoute(
              builder: (_) => const RoleSelectionScreen()),
              (route) => false,
        );
      }
    }
  }

  // ✅ FIX: Navigate without closing drawer issue
  void _navigate(int index) {
    if (_currentIndex == index) return;
    setState(() => _currentIndex = index);
    _fadeController.reset();
    _fadeController.forward();
  }

  List<Widget> get _screens => [
    _FarmerDashboard(
      selectedLang: _selectedLang,
      t: _t,
      isUrdu: isUrdu,
      farmerName: _farmerName,
      farmerPhone: _farmerPhone,
      // ✅ FIX: Direct navigate without drawer
      onNavigate: _navigate,
    ),
    _FasalStatusScreen(
      selectedLang: _selectedLang,
      t: _t,
      isUrdu: isUrdu,
      farmerPhone: _farmerPhone,
      farmerName: _farmerName,
    ),
    _OperatorsScreen(
      selectedLang: _selectedLang,
      t: _t,
      isUrdu: isUrdu,
      farmerPhone: _farmerPhone,
    ),
    _MyDealsScreen(
      selectedLang: _selectedLang,
      t: _t,
      isUrdu: isUrdu,
      farmerPhone: _farmerPhone,
    ),
    _FarmerProfileScreen(
      selectedLang: _selectedLang,
      t: _t,
      isUrdu: isUrdu,
      farmerPhone: _farmerPhone,
      farmerName: _farmerName,
      onLogout: _logout,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);

    // ✅ FIX: Force LTR layout always
    return Directionality(
      textDirection: TextDirection.ltr,
      child: WillPopScope(
        onWillPop: _onWillPop,
        child: Scaffold(
          appBar: AppBar(
            title: const Text(
              'HarvestMate 🌾',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            centerTitle: true,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(28),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  _getContentTitle(),
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.8),
                    fontFamily:
                    isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                ),
              ),
            ),
          ),
          drawer: Drawer(
            backgroundColor:
            isDark ? const Color(0xFF1E1E1E) : Colors.white,
            width: 260,
            child: Column(
              children: [
                // Header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(
                      20, 50, 20, 20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [orange, orange.withValues(alpha: 0.8)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.agriculture_rounded,
                          color: Colors.white, size: 40),
                      const SizedBox(height: 10),
                      const Text('HarvestMate',
                          style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.white)),
                      Text(
                        _t('Farm Management App',
                            'فارم مینجمنٹ ایپ',
                            'Farm Management App'),
                        style: TextStyle(
                            fontSize: 12,
                            color: Colors.white
                                .withValues(alpha: 0.8)),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color:
                          Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.person_rounded,
                                size: 14, color: Colors.white),
                            const SizedBox(width: 6),
                            Text(_farmerName,
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // Nav items — ALWAYS ENGLISH
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8),
                    children: List.generate(5, (i) {
                      final icons = [
                        Icons.home_outlined,
                        Icons.grass_outlined,
                        Icons.people_outline,
                        Icons.handshake_outlined,
                        Icons.person_outline,
                      ];
                      final selectedIcons = [
                        Icons.home_rounded,
                        Icons.grass_rounded,
                        Icons.people_rounded,
                        Icons.handshake_rounded,
                        Icons.person_rounded,
                      ];
                      final isSelected = _currentIndex == i;
                      return ListTile(
                        leading: Icon(
                          isSelected
                              ? selectedIcons[i]
                              : icons[i],
                          color: isSelected
                              ? orange
                              : (isDark
                              ? Colors.grey[400]
                              : Colors.grey[600]),
                          size: 22,
                        ),
                        // ✅ Always English in nav
                        title: Text(
                          _navTitles[i],
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: isSelected
                                ? orange
                                : (isDark
                                ? Colors.white
                                : Colors.black),
                          ),
                        ),
                        selected: isSelected,
                        selectedTileColor:
                        orange.withValues(alpha: 0.1),
                        onTap: () {
                          Navigator.pop(context); // close drawer
                          _navigate(i);
                        },
                        shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(10)),
                      );
                    }),
                  ),
                ),
                // Footer
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'v1.0 | Riphah International University',
                    style: TextStyle(
                        fontSize: 10, color: Colors.grey[500]),
                    textAlign: TextAlign.center,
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

// ── Farmer Dashboard ──────────────────────────────────────────────────────────
class _FarmerDashboard extends StatelessWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final String farmerName;
  final String farmerPhone;
  final Function(int) onNavigate;

  const _FarmerDashboard({
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.farmerName,
    required this.farmerPhone,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);

    return RefreshIndicator(
      onRefresh: () async =>
          Future.delayed(const Duration(milliseconds: 500)),
      color: orange,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? [
                    const Color(0xFF7B3F00),
                    const Color(0xFFF57C00)
                  ]
                      : [
                    const Color(0xFFF57C00),
                    const Color(0xFFFF9800)
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: orange.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color:
                          Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.person_rounded,
                            color: Colors.white, size: 28),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(
                              t('Welcome!', 'خوش آمدید!',
                                  'Khush Amdeed!'),
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.white
                                    .withValues(alpha: 0.8),
                                fontFamily: isUrdu
                                    ? 'NotoNastaliqUrdu'
                                    : null,
                              ),
                            ),
                            Text(
                              farmerName,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    t(
                      'Share your crop & connect with operators',
                      'اپنی فصل شیئر کریں اور آپریٹرز سے رابطہ کریں',
                      'Apni fasal share karein aur operators se rabta karein',
                    ),
                    style: TextStyle(
                      fontSize: 13,
                      color:
                      Colors.white.withValues(alpha: 0.85),
                      fontFamily:
                      isUrdu ? 'NotoNastaliqUrdu' : null,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            Text(
              t('Quick Actions', 'فوری اقدامات',
                  'Quick Actions'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isDark
                    ? Colors.white
                    : const Color(0xFF1A1A1A),
                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
              ),
            ),
            const SizedBox(height: 12),

            // ✅ FIX: Use direct onNavigate without drawer
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.2,
              children: [
                _quickCard(context,
                    icon: Icons.grass_rounded,
                    color: const Color(0xFF2E7D32),
                    title: t('My Crop', 'میری فصل',
                        'Meri Fasal'),
                    subtitle: t('Upload status',
                        'حالت اپلوڈ کریں',
                        'Status upload karein'),
                    isDark: isDark,
                    isUrdu: isUrdu,
                    onTap: () => onNavigate(1)),
                _quickCard(context,
                    icon: Icons.people_rounded,
                    color: const Color(0xFF1976D2),
                    title: t('Operators', 'آپریٹرز',
                        'Operators'),
                    subtitle: t('Find operators',
                        'آپریٹرز ڈھونڈیں',
                        'Operators dhundein'),
                    isDark: isDark,
                    isUrdu: isUrdu,
                    onTap: () => onNavigate(2)),
                _quickCard(context,
                    icon: Icons.handshake_rounded,
                    color: const Color(0xFFF57C00),
                    title: t('My Deals', 'میرے سودے',
                        'Mere Saude'),
                    subtitle: t('View deals',
                        'سودے دیکھیں', 'Saude dekhein'),
                    isDark: isDark,
                    isUrdu: isUrdu,
                    onTap: () => onNavigate(3)),
                _quickCard(context,
                    icon: Icons.person_rounded,
                    color: const Color(0xFF7B1FA2),
                    title: t(
                        'Profile', 'پروفائل', 'Profile'),
                    subtitle: t('My account', 'میرا اکاؤنٹ',
                        'Mera account'),
                    isDark: isDark,
                    isUrdu: isUrdu,
                    onTap: () => onNavigate(4)),
              ],
            ),

            const SizedBox(height: 24),

            Text(
              t('Tips 🌱', 'نکات 🌱', 'Tips 🌱'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isDark
                    ? Colors.white
                    : const Color(0xFF1A1A1A),
                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
              ),
            ),
            const SizedBox(height: 12),
            _tipCard(
              t(
                  '🌾 Upload clear crop photos for better matching',
                  '🌾 بہتر میچنگ کے لیے واضح تصاویر اپلوڈ کریں',
                  '🌾 Behtar matching ke liye wazeh photos upload karein'),
              isDark,
              isUrdu,
            ),
            const SizedBox(height: 8),
            _tipCard(
              t(
                  '⭐ Rate operators after harvest for better service',
                  '⭐ کٹائی کے بعد آپریٹر کو ریٹ کریں',
                  '⭐ Katai ke baad operator ko rate karein'),
              isDark,
              isUrdu,
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _quickCard(
      BuildContext context, {
        required IconData icon,
        required Color color,
        required String title,
        required String subtitle,
        required bool isDark,
        required bool isUrdu,
        required VoidCallback onTap,
      }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
                color: color.withValues(alpha: 0.12),
                blurRadius: 12,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 8),
            Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: isDark
                        ? Colors.white
                        : const Color(0xFF1A1A1A),
                    fontFamily:
                    isUrdu ? 'NotoNastaliqUrdu' : null)),
            Text(subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey[500],
                    fontFamily:
                    isUrdu ? 'NotoNastaliqUrdu' : null)),
          ],
        ),
      ),
    );
  }

  Widget _tipCard(String tip, bool isDark, bool isUrdu) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: const Color(0xFF2E7D32)
                .withValues(alpha: 0.2)),
      ),
      child: Text(tip,
          style: TextStyle(
              fontSize: 13,
              color:
              isDark ? Colors.grey[300] : Colors.grey[700],
              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
              height: 1.5)),
    );
  }
}

// ── Fasal Status Screen ───────────────────────────────────────────────────────
class _FasalStatusScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final String farmerPhone;
  final String farmerName;

  const _FasalStatusScreen({
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.farmerPhone,
    required this.farmerName,
  });

  @override
  State<_FasalStatusScreen> createState() =>
      _FasalStatusScreenState();
}

class _FasalStatusScreenState
    extends State<_FasalStatusScreen> {
  File? _image;
  double _readyPercent = 50;
  String _cropType = 'Wheat';
  bool _isCustom = false;
  final _customCtrl = TextEditingController();
  final _acresCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _isLoading = false;
  List<FasalInfoData> _myFasals = [];
  String _selectedLang = 'en';  // ✅ YEH LINE ADD KARO

  // ✅ Farmer personal info controllers
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _cnicCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  // Crop names in English and Urdu
  final List<String> _crops = [
    'Wheat', 'Rice', 'Cotton',
    'Sugarcane', 'Corn', 'Sunflower', 'Other'
  ];

// Urdu crop names
  final List<String> _cropsUr = [
    'گندم', 'چاول', 'کپاس',
    'گنا', 'مکئی', 'سورج مکھی', 'دیگر'
  ];

// Roman Urdu crop names (if needed)
  final List<String> _cropsRoman = [
    'Gandum', 'Chawal', 'Kapas',
    'Ganna', 'Makai', 'Suraj Mukhi', 'Deegar'
  ];

  String _getCropName(String enCrop) {
    if (widget.isUrdu) {
      int index = _crops.indexOf(enCrop);
      return index != -1 ? _cropsUr[index] : enCrop;
    }
    if (_selectedLang == 'roman_ur') {
      int index = _crops.indexOf(enCrop);
      return index != -1 ? _cropsRoman[index] : enCrop;
    }
    return enCrop;
  }

  @override
  void initState() {
    super.initState();
    _loadFasals();
    _loadPersonalInfo();
  }

  Future<void> _loadPersonalInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _nameCtrl.text = prefs.getString('name') ?? '';
      _phoneCtrl.text = prefs.getString('phone') ?? '';
      _cnicCtrl.text = prefs.getString('cnic') ?? '';
      _addressCtrl.text = prefs.getString('address') ?? '';
    });
  }

  Future<void> _savePersonalInfo() async {
    if (_nameCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(widget.t('Enter your name',
            'نام درج کریں', 'Naam darj karein')),
        backgroundColor: Colors.red,
      ));
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('name', _nameCtrl.text);
    await prefs.setString('cnic', _cnicCtrl.text);
    await prefs.setString('address', _addressCtrl.text);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(widget.t('✅ Info saved!',
          '✅ معلومات محفوظ!', '✅ Info save!')),
      backgroundColor: Colors.green,
    ));
  }

  Future<void> _loadFasals() async {
    final data = await database
        .getFasalInfoByFarmer(widget.farmerPhone);
    setState(() => _myFasals = data);
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await ImagePicker()
        .pickImage(source: source, imageQuality: 70);
    if (picked != null) {
      setState(() => _image = File(picked.path));
    }
  }

  Future<void> _save() async {
    if (_acresCtrl.text.isEmpty ||
        _locationCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(widget.t('Fill required fields',
            'ضروری خانے بھریں', 'Zaroori fields bharein')),
        backgroundColor: Colors.red,
      ));
      return;
    }

    // ✅ Auto save name from personal info
    final prefs = await SharedPreferences.getInstance();
    final name =
    _nameCtrl.text.isNotEmpty ? _nameCtrl.text : 'Farmer';
    await prefs.setString('name', name);

    setState(() => _isLoading = true);
    try {
      await database.insertFasalInfo(FasalInfoCompanion(
        farmerPhone: Value(widget.farmerPhone),
        farmerName: Value(name),
        cropType:
        Value(_isCustom ? _customCtrl.text : _cropType),
        acres: Value(
            double.tryParse(_acresCtrl.text) ?? 0),
        readyPercent: Value(_readyPercent),
        location: Value(_locationCtrl.text),
        photoPath: Value(_image?.path),
        notes: Value(_notesCtrl.text),
        isAvailable: const Value(true),
      ));
      await _loadFasals();
      _acresCtrl.clear();
      _locationCtrl.clear();
      _notesCtrl.clear();
      setState(() {
        _image = null;
        _readyPercent = 50;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(widget.t('✅ Crop saved!',
            '✅ فصل محفوظ!', '✅ Fasal save!')),
        backgroundColor: Colors.green,
      ));
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteFasal(FasalInfoData fasal) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text(
            widget.t('Delete?', 'حذف کریں؟', 'Delete?')),
        content: Text(widget.t('Remove this crop entry?',
            'یہ فصل ہٹائیں؟', 'Yeh fasal hatayein?')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                  widget.t('Cancel', 'منسوخ', 'Cancel'))),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white),
            child: Text(
                widget.t('Delete', 'حذف', 'Delete')),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await database.deleteFasalInfo(fasal.id);
      await _loadFasals();
    }
  }

  Color _readyColor(double p) => p < 40
      ? Colors.red
      : p < 70
      ? Colors.orange
      : Colors.green;

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          TabBar(
            tabs: [
              Tab(
                  text: widget.t(
                      'Upload', 'اپلوڈ', 'Upload')),
              Tab(
                  text: widget.t('My Crops',
                      'میری فصلیں', 'Fasalein')),
            ],
            indicatorColor: orange,
            labelColor: orange,
            unselectedLabelColor: Colors.grey,
          ),
          Expanded(
            child: TabBarView(
              children: [
                // Tab 1: Upload + Personal Info
                RefreshIndicator(
                  onRefresh: _loadFasals,
                  color: orange,
                  child: SingleChildScrollView(
                    physics:
                    const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        // ✅ Personal Info Section FIRST
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF2A2A2A)
                                : const Color(0xFFF0F8FF),
                            borderRadius:
                            BorderRadius.circular(16),
                            border: Border.all(
                                color: orange
                                    .withValues(alpha: 0.2)),
                          ),
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.person_pin_rounded,
                                      color: orange, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    widget.t(
                                        'My Information',
                                        'میری معلومات',
                                        'Meri Maloomat'),
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight:
                                        FontWeight.bold,
                                        color: orange,
                                        fontFamily: widget
                                            .isUrdu
                                            ? 'NotoNastaliqUrdu'
                                            : null),
                                  ),
                                  const Spacer(),
                                  Text(
                                    widget.t(
                                        '(shown to operator)',
                                        '(آپریٹر کو دکھے گی)',
                                        '(operator ko dikhe gi)'),
                                    style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.grey[500],
                                        fontFamily: widget
                                            .isUrdu
                                            ? 'NotoNastaliqUrdu'
                                            : null),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              _fieldWidget(
                                  _nameCtrl,
                                  widget.t('Full Name *',
                                      'پورا نام *',
                                      'Pura Naam *'),
                                  Icons.person_rounded,
                                  orange,
                                  isDark),
                              const SizedBox(height: 10),
                              TextField(
                                controller: _phoneCtrl,
                                readOnly: true,
                                decoration: InputDecoration(
                                  labelText: widget.t(
                                      'Phone',
                                      'فون',
                                      'Phone'),
                                  prefixIcon: Icon(
                                      Icons.phone_rounded,
                                      color: orange),
                                  prefixText: '+92 ',
                                  filled: true,
                                  fillColor: isDark
                                      ? const Color(0xFF1E1E1E)
                                      : Colors.white,
                                  border: OutlineInputBorder(
                                      borderRadius:
                                      BorderRadius.circular(
                                          10),
                                      borderSide:
                                      BorderSide.none),
                                ),
                              ),
                              const SizedBox(height: 10),
                              _fieldWidget(
                                  _cnicCtrl,
                                  widget.t('CNIC',
                                      'شناختی کارڈ', 'CNIC'),
                                  Icons.credit_card_rounded,
                                  orange,
                                  isDark),
                              const SizedBox(height: 10),
                              _fieldWidget(
                                  _addressCtrl,
                                  widget.t('Address/Village',
                                      'پتہ/گاؤں',
                                      'Pata/Gaon'),
                                  Icons.location_on_rounded,
                                  orange,
                                  isDark),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed:
                                  _savePersonalInfo,
                                  icon: const Icon(
                                      Icons.save_rounded,
                                      size: 18),
                                  label: Text(widget.t(
                                      'Save My Info',
                                      'میری معلومات محفوظ کریں',
                                      'Meri Info Save')),
                                  style:
                                  ElevatedButton.styleFrom(
                                    backgroundColor:
                                    Colors.green,
                                    foregroundColor:
                                    Colors.white,
                                    shape:
                                    RoundedRectangleBorder(
                                        borderRadius:
                                        BorderRadius
                                            .circular(
                                            10)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),
                        const Divider(),
                        const SizedBox(height: 8),

                        Text(
                          widget.t('Crop Details',
                              'فصل کی تفصیل',
                              'Fasal ki Tafseel'),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? Colors.white
                                : Colors.black,
                            fontFamily: widget.isUrdu
                                ? 'NotoNastaliqUrdu'
                                : null,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Photo
                        GestureDetector(
                          onTap: () => _pickImage(
                              ImageSource.gallery),
                          child: Container(
                            width: double.infinity,
                            height: 150,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF2A2A2A)
                                  : const Color(0xFFF5F5F5),
                              borderRadius:
                              BorderRadius.circular(16),
                              border: Border.all(
                                  color: orange.withValues(
                                      alpha: 0.3),
                                  width: 2),
                            ),
                            child: _image != null
                                ? ClipRRect(
                                borderRadius:
                                BorderRadius.circular(
                                    14),
                                child: Image.file(_image!,
                                    fit: BoxFit.cover))
                                : Column(
                              mainAxisAlignment:
                              MainAxisAlignment
                                  .center,
                              children: [
                                Icon(
                                    Icons
                                        .add_photo_alternate_rounded,
                                    size: 40,
                                    color: orange
                                        .withValues(
                                        alpha: 0.6)),
                                const SizedBox(height: 8),
                                Text(
                                    widget.t(
                                        'Add crop photo',
                                        'فصل کی تصویر',
                                        'Fasal ki photo'),
                                    style: TextStyle(
                                        color: Colors
                                            .grey[500],
                                        fontSize: 13)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _pickImage(
                                    ImageSource.camera),
                                icon: const Icon(
                                    Icons.camera_alt_rounded,
                                    size: 18),
                                label: Text(widget.t(
                                    'Camera',
                                    'کیمرہ',
                                    'Camera')),
                                style: OutlinedButton.styleFrom(
                                    foregroundColor: orange,
                                    side: BorderSide(
                                        color: orange)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _pickImage(
                                    ImageSource.gallery),
                                icon: const Icon(
                                    Icons.photo_library_rounded,
                                    size: 18),
                                label: Text(widget.t(
                                    'Gallery',
                                    'گیلری',
                                    'Gallery')),
                                style: OutlinedButton.styleFrom(
                                    foregroundColor: orange,
                                    side: BorderSide(
                                        color: orange)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Crop type
                        Text(
                            widget.t('Crop Type',
                                'فصل کی قسم',
                                'Fasal Ki Qisam'),
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? Colors.white70
                                    : Colors.grey[700])),
                        const SizedBox(height: 8),
                        if (!_isCustom)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF2A2A2A)
                                  : const Color(0xFFF5F5F5),
                              borderRadius:
                              BorderRadius.circular(12),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _cropType,
                                isExpanded: true,
                                dropdownColor: isDark
                                    ? const Color(0xFF2A2A2A)
                                    : Colors.white,
                                items: _crops.asMap().entries.map((entry) {
                                  String displayName = entry.value;
                                  if (widget.isUrdu) {
                                    displayName = _cropsUr[entry.key];
                                  } else if (_selectedLang == 'roman_ur') {
                                    displayName = _cropsRoman[entry.key];
                                  }
                                  return DropdownMenuItem(value: entry.value, child: Text(displayName));
                                }).toList(),
                                onChanged: (v) =>
                                    setState(() {
                                      _cropType = v!;
                                      if (v == 'Other')
                                        _isCustom = true;
                                    }),
                              ),
                            ),
                          ),
                        if (_isCustom) ...[
                          TextField(
                            controller: _customCtrl,
                            decoration: InputDecoration(
                              hintText: widget.t(
                                  'Enter crop name',
                                  'فصل کا نام',
                                  'Fasal ka naam'),
                              filled: true,
                              fillColor: isDark
                                  ? const Color(0xFF2A2A2A)
                                  : const Color(0xFFF5F5F5),
                              border: OutlineInputBorder(
                                  borderRadius:
                                  BorderRadius.circular(12),
                                  borderSide:
                                  BorderSide.none),
                            ),
                          ),
                          TextButton(
                            onPressed: () => setState(() {
                              _isCustom = false;
                              _cropType = 'Wheat';
                            }),
                            child: Text(
                                widget.t(
                                    'Back to list',
                                    'فہرست پر واپس',
                                    'List par wapas'),
                                style: TextStyle(
                                    color: orange)),
                          ),
                        ],
                        const SizedBox(height: 12),

                        _fieldWidget(
                            _acresCtrl,
                            widget.t('Total Acres *',
                                'کل ایکڑ *', 'Kul Acre *'),
                            Icons.crop_square_rounded,
                            orange,
                            isDark,
                            keyboard: TextInputType.number),
                        const SizedBox(height: 12),
                        _fieldWidget(
                            _locationCtrl,
                            widget.t('Village/City *',
                                'گاؤں/شہر *',
                                'Gaon/Shehar *'),
                            Icons.location_on_rounded,
                            orange,
                            isDark),
                        const SizedBox(height: 12),
                        _fieldWidget(
                            _notesCtrl,
                            widget.t('Notes',
                                'نوٹ', 'Note'),
                            Icons.note_rounded,
                            orange,
                            isDark),
                        const SizedBox(height: 16),

                        // Ready %
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF1E1E1E)
                                : Colors.white,
                            borderRadius:
                            BorderRadius.circular(14),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                MainAxisAlignment
                                    .spaceBetween,
                                children: [
                                  Text(
                                      widget.t(
                                          'Crop Ready %',
                                          'فصل تیاری %',
                                          'Fasal Tayyari %'),
                                      style: TextStyle(
                                          fontWeight:
                                          FontWeight.w600,
                                          color: isDark
                                              ? Colors.white
                                              : Colors.black)),
                                  Container(
                                    padding: const EdgeInsets
                                        .symmetric(
                                        horizontal: 10,
                                        vertical: 4),
                                    decoration: BoxDecoration(
                                      color: _readyColor(
                                          _readyPercent)
                                          .withValues(
                                          alpha: 0.15),
                                      borderRadius:
                                      BorderRadius.circular(
                                          20),
                                    ),
                                    child: Text(
                                        '${_readyPercent.toInt()}%',
                                        style: TextStyle(
                                            fontWeight:
                                            FontWeight.bold,
                                            color: _readyColor(
                                                _readyPercent),
                                            fontSize: 15)),
                                  ),
                                ],
                              ),
                              Slider(
                                value: _readyPercent,
                                min: 0,
                                max: 100,
                                divisions: 10,
                                activeColor:
                                _readyColor(_readyPercent),
                                inactiveColor:
                                _readyColor(_readyPercent)
                                    .withValues(alpha: 0.2),
                                onChanged: (v) => setState(
                                        () => _readyPercent = v),
                              ),
                              Row(
                                mainAxisAlignment:
                                MainAxisAlignment
                                    .spaceBetween,
                                children: [
                                  Text(
                                      widget.t(
                                          'Not Ready',
                                          'تیار نہیں',
                                          'Tayyar Nahi'),
                                      style: TextStyle(
                                          fontSize: 11,
                                          color:
                                          Colors.grey[500])),
                                  Text(
                                      widget.t(
                                          'Fully Ready',
                                          'مکمل تیار',
                                          'Mukammal Tayyar'),
                                      style: TextStyle(
                                          fontSize: 11,
                                          color:
                                          Colors.grey[500])),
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
                            onPressed:
                            _isLoading ? null : _save,
                            icon: _isLoading
                                ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white))
                                : const Icon(
                                Icons.save_rounded),
                            label: Text(widget.t(
                                'Save Crop Status',
                                'فصل کی حالت محفوظ کریں',
                                'Fasal Status Save')),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: orange,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(
                                      14)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),

                // Tab 2: My Crops List
                RefreshIndicator(
                  onRefresh: _loadFasals,
                  color: orange,
                  child: _myFasals.isEmpty
                      ? ListView(
                    children: [
                      const SizedBox(height: 100),
                      Center(
                        child: Column(
                          children: [
                            Icon(Icons.grass_outlined,
                                size: 64,
                                color: Colors.grey
                                    .withValues(
                                    alpha: 0.4)),
                            const SizedBox(height: 12),
                            Text(
                                widget.t(
                                    'No crops yet',
                                    'ابھی کوئی فصل نہیں',
                                    'Abhi koi fasal nahi'),
                                style: TextStyle(
                                    color:
                                    Colors.grey[500])),
                          ],
                        ),
                      ),
                    ],
                  )
                      : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _myFasals.length,
                    itemBuilder: (context, index) {
                      final f = _myFasals[index];
                      return Dismissible(
                        key: Key(f.id.toString()),
                        direction:
                        DismissDirection.endToStart,
                        background: Container(
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius:
                            BorderRadius.circular(16),
                          ),
                          alignment:
                          Alignment.centerRight,
                          padding: const EdgeInsets.only(
                              right: 20),
                          child: const Icon(
                              Icons.delete_rounded,
                              color: Colors.white),
                        ),
                        confirmDismiss: (_) async {
                          await _deleteFasal(f);
                          return false;
                        },
                        child: Container(
                          margin: const EdgeInsets.only(
                              bottom: 12),
                          padding:
                          const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF1E1E1E)
                                : Colors.white,
                            borderRadius:
                            BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.black
                                      .withValues(
                                      alpha: 0.05),
                                  blurRadius: 8)
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 56,
                                    height: 56,
                                    decoration:
                                    BoxDecoration(
                                      color: orange
                                          .withValues(
                                          alpha: 0.1),
                                      borderRadius:
                                      BorderRadius
                                          .circular(
                                          12),
                                    ),
                                    child: f.photoPath !=
                                        null &&
                                        File(f
                                            .photoPath!)
                                            .existsSync()
                                        ? ClipRRect(
                                        borderRadius:
                                        BorderRadius
                                            .circular(
                                            12),
                                        child:
                                        Image.file(
                                            File(f
                                                .photoPath!),
                                            fit: BoxFit
                                                .cover))
                                        : Icon(
                                        Icons
                                            .grass_rounded,
                                        color: orange,
                                        size: 28),
                                  ),
                                  const SizedBox(
                                      width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment
                                          .start,
                                      children: [
                                        Text(
                                            widget.isUrdu ? (_cropsUr.contains(f.cropType) ? _cropsUr[_crops.indexOf(f.cropType)] : f.cropType) : f.cropType,
                                            style: TextStyle(
                                                fontWeight:
                                                FontWeight
                                                    .bold,
                                                color: isDark
                                                    ? Colors
                                                    .white
                                                    : Colors
                                                    .black)),
                                        Text(
                                            '${f.acres.toStringAsFixed(1)} acres • ${f.location}',
                                            style: TextStyle(
                                                fontSize: 12,
                                                color: Colors
                                                    .grey[500])),
                                        if (f.notes
                                            .isNotEmpty)
                                          Text(
                                              f.notes,
                                              style: TextStyle(
                                                  fontSize:
                                                  11,
                                                  color: Colors
                                                      .grey[400]),
                                              maxLines: 1,
                                              overflow:
                                              TextOverflow
                                                  .ellipsis),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets
                                        .symmetric(
                                        horizontal: 8,
                                        vertical: 4),
                                    decoration:
                                    BoxDecoration(
                                      color: _readyColor(f
                                          .readyPercent)
                                          .withValues(
                                          alpha: 0.1),
                                      borderRadius:
                                      BorderRadius
                                          .circular(10),
                                    ),
                                    child: Text(
                                        '${f.readyPercent.toInt()}%',
                                        style: TextStyle(
                                            color: _readyColor(
                                                f.readyPercent),
                                            fontWeight:
                                            FontWeight
                                                .bold)),
                                  ),
                                ],
                              ),
                              // ✅ Show farmer info below
                              const SizedBox(height: 10),
                              const Divider(height: 1),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(Icons.person_rounded,
                                      size: 14,
                                      color:
                                      Colors.grey[500]),
                                  const SizedBox(width: 4),
                                  Text(f.farmerName,
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors
                                              .grey[500])),
                                  const SizedBox(width: 12),
                                  Icon(Icons.phone_rounded,
                                      size: 14,
                                      color:
                                      Colors.grey[500]),
                                  const SizedBox(width: 4),
                                  Text(
                                      '+92 ${f.farmerPhone}',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors
                                              .grey[500])),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _fieldWidget(
      TextEditingController ctrl,
      String label,
      IconData icon,
      Color color,
      bool isDark,
      {TextInputType keyboard = TextInputType.text}) {
    return TextField(
      controller: ctrl,
      keyboardType: keyboard,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: color),
        filled: true,
        fillColor: isDark
            ? const Color(0xFF1E1E1E)
            : Colors.white,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: color, width: 2)),
      ),
    );
  }

  @override
  void dispose() {
    _customCtrl.dispose();
    _acresCtrl.dispose();
    _locationCtrl.dispose();
    _notesCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _cnicCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }
}
// ── Operators Screen ──────────────────────────────────────────────────────────
class _OperatorsScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final String farmerPhone;

  const _OperatorsScreen({
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.farmerPhone,
  });

  @override
  State<_OperatorsScreen> createState() =>
      _OperatorsScreenState();
}

class _OperatorsScreenState extends State<_OperatorsScreen> {
  List<Map<String, dynamic>> _operators = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadOperators();
  }

  Future<void> _loadOperators() async {
    setState(() => _isLoading = true);
    try {
      // ✅ Sirf wohi operators jinke saath DEAL ACCEPTED hai
      final acceptedDeals =
      await database.getAcceptedDealsByFarmer(
          widget.farmerPhone);
      final Set<String> phones =
      acceptedDeals.map((d) => d.operatorPhone).toSet();
      final List<Map<String, dynamic>> ops = [];
      for (final phone in phones) {
        final reviews =
        await database.getReviewsFor(phone);
        double avg = 0;
        if (reviews.isNotEmpty) {
          avg = reviews.fold(0.0, (s, r) => s + r.rating) /
              reviews.length;
        }
        // ✅ Check if farmer has already reviewed this operator
        final allReviews = await database.getAllReviews();
        final hasReviewed = allReviews.any((r) =>
        r.fromPhone == widget.farmerPhone &&
            r.toPhone == phone);
        ops.add({
          'phone': phone,
          'rating': avg,
          'reviewCount': reviews.length,
          'hasReviewed': hasReviewed,
        });
      }
      setState(() => _operators = ops);
    } catch (e) {
      debugPrint('Error: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ✅ REVIEW DENE KA FUNCTION
  void _showReviewDialog(String operatorPhone) {
    double rating = 5.0;
    final commentCtrl = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,  // ✅ Already true - good
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (context, setS) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom, // ✅ This handles keyboard
          ),
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(  // ✅ Add this for scrolling
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.t('Rate Operator', 'آپریٹر کو ریٹ کریں', 'Operator ko Rate Karein'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black,
                      fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      5,
                          (i) => GestureDetector(
                        onTap: () => setS(() => rating = i + 1.0),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Icon(
                            i < rating ? Icons.star_rounded : Icons.star_outline_rounded,
                            size: 48,
                            color: i < rating ? const Color(0xFFF9A825) : Colors.grey[400],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: commentCtrl,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: widget.t('Write your review...', 'اپنا جائزہ لکھیں...', 'Apna review likhein...'),
                      filled: true,
                      fillColor: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onTap: () {
                      // Scroll to make sure text field is visible
                      Future.delayed(const Duration(milliseconds: 300), () {
                        // Optional: scroll to bottom
                      });
                    },
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () async {
                        Navigator.pop(context);
                        await database.insertReview(
                          ReviewsCompanion(
                            fromPhone: Value(widget.farmerPhone),
                            toPhone: Value(operatorPhone),
                            fromRole: const Value('farmer'),
                            rating: Value(rating),
                            comment: Value(commentCtrl.text),
                          ),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(widget.t('✅ Review submitted!', '✅ جائزہ جمع!', '✅ Review submit!')),
                            backgroundColor: Colors.green,
                          ),
                        );
                        _loadOperators();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: orange,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(widget.t('Submit Review', 'جائزہ جمع کریں', 'Review Submit Karein')),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ✅ OPERATOR KE REVIEWS DEKHNE KA FUNCTION
  void _showOperatorReviews(String operatorPhone) async {
    final allReviews = await database.getAllReviews();
    final operatorReviews = allReviews.where((r) =>
    r.fromPhone == operatorPhone && r.fromRole == 'operator').toList();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        minChildSize: 0.3,
        maxChildSize: 0.8,
        builder: (_, controller) => Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Center(child: Container(
                width: 40, height: 4, margin: const EdgeInsets.only(top: 12),
                decoration: BoxDecoration(color: Colors.grey[400], borderRadius: BorderRadius.circular(2)),
              )),
              const SizedBox(height: 16),
              Text(
                widget.t('Operator Reviews', 'آپریٹر کے جائزے', 'Operator ke Reviews'),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black),
              ),
              const SizedBox(height: 8),
              Text(
                '${operatorReviews.length} ${widget.t('reviews', 'جائزے', 'reviews')}',
                style: TextStyle(fontSize: 13, color: Colors.grey[500]),
              ),
              const Divider(),
              Expanded(
                child: operatorReviews.isEmpty
                    ? Center(
                  child: Text(
                    widget.t('No reviews yet', 'کوئی جائزہ نہیں', 'Koi review nahi'),
                    style: TextStyle(color: Colors.grey[500]),
                  ),
                )
                    : ListView.builder(
                  controller: controller,
                  padding: const EdgeInsets.all(16),
                  itemCount: operatorReviews.length,
                  itemBuilder: (_, i) {
                    final r = operatorReviews[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF2A2A2A) : Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ...List.generate(r.rating.toInt(), (i) => const Icon(Icons.star, size: 14, color: Color(0xFFF9A825))),
                              ...List.generate(5 - r.rating.toInt(), (i) => const Icon(Icons.star_border, size: 14, color: Colors.grey)),
                              const SizedBox(width: 8),
                              Text(
                                '${r.createdAt.day}/${r.createdAt.month}/${r.createdAt.year}',
                                style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (r.comment.isNotEmpty)
                            Text(
                              r.comment,
                              style: TextStyle(fontSize: 13, color: isDark ? Colors.white70 : Colors.grey[700]),
                            ),
                        ],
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

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);

    return RefreshIndicator(
      onRefresh: _loadOperators,
      color: orange,
      child: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _operators.isEmpty
          ? ListView(children: [
        const SizedBox(height: 100),
        Center(
          child: Column(
            children: [
              Icon(Icons.people_outline_rounded,
                  size: 64,
                  color: Colors.grey
                      .withValues(alpha: 0.4)),
              const SizedBox(height: 12),
              Text(
                widget.t(
                    'No accepted deals yet',
                    'ابھی کوئی قبول شدہ سودا نہیں',
                    'Abhi koi qabool shuda deal nahi'),
                style: TextStyle(
                    color: Colors.grey[500]),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                widget.t(
                    'Accept a deal to see operators here',
                    'آپریٹرز دیکھنے کے لیے سودا قبول کریں',
                    'Operators dekhne ke liye deal qabool karein'),
                style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[400]),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ])
          : ListView.builder(
        physics:
        const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: _operators.length,
        itemBuilder: (context, index) {
          final op = _operators[index];
          final phone = op['phone'] as String;
          final rating = op['rating'] as double;
          final reviewCount =
          op['reviewCount'] as int;
          final hasReviewed =
          op['hasReviewed'] as bool;

          return TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: Duration(
                milliseconds: 300 + index * 80),
            builder: (_, v, child) => Opacity(
                opacity: v,
                child: Transform.translate(
                    offset: Offset(0, 20 * (1 - v)),
                    child: child)),
            child: Container(
              margin:
              const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1E1E1E)
                    : Colors.white,
                borderRadius:
                BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black
                          .withValues(alpha: 0.06),
                      blurRadius: 12,
                      offset: const Offset(0, 4))
                ],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: const Color(
                              0xFF2E7D32)
                              .withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                            Icons.agriculture_rounded,
                            color: Color(0xFF2E7D32),
                            size: 26),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment
                              .start,
                          children: [
                            Text(
                                widget.t(
                                    'Operator',
                                    'آپریٹر',
                                    'Operator'),
                                style: TextStyle(
                                    fontSize: 15,
                                    fontWeight:
                                    FontWeight.bold,
                                    color: isDark
                                        ? Colors.white
                                        : Colors.black,
                                    fontFamily: widget
                                        .isUrdu
                                        ? 'NotoNastaliqUrdu'
                                        : null)),
                            Text('+92 $phone',
                                style: TextStyle(
                                    fontSize: 13,
                                    color: Colors
                                        .grey[500])),
                            // ✅ Rating + View Reviews Button
                            Row(
                              children: [
                                const Icon(
                                    Icons.star_rounded,
                                    size: 14,
                                    color: Color(
                                        0xFFF9A825)),
                                const SizedBox(
                                    width: 4),
                                Text(
                                    '${rating.toStringAsFixed(1)} ($reviewCount)',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: Colors
                                            .grey[500])),
                                const SizedBox(width: 12),
                                GestureDetector(
                                  onTap: () => _showOperatorReviews(phone),
                                  child: Text(
                                    widget.t('View Reviews', 'جائزے دیکھیں', 'Reviews Dekhein'),
                                    style: TextStyle(fontSize: 12, color: orange),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // ✅ Already Reviewed Badge
                      if (hasReviewed)
                        Container(
                          padding: const EdgeInsets
                              .symmetric(
                              horizontal: 8,
                              vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green
                                .withValues(alpha: 0.1),
                            borderRadius:
                            BorderRadius.circular(
                                8),
                          ),
                          child: Text(
                            widget.t('Reviewed',
                                'جائزہ دیا', 'Reviewed'),
                            style: const TextStyle(
                                fontSize: 11,
                                color: Colors.green,
                                fontWeight:
                                FontWeight.w600),
                          ),
                        ),
                    ],
                  ),
                  // ✅ GIVE REVIEW BUTTON (always show, but disable if reviewed)
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: hasReviewed
                          ? null  // ✅ Disable if already reviewed
                          : () => _showReviewDialog(phone),
                      icon: Icon(
                        Icons.star_outline_rounded,
                        size: 16,
                        color: hasReviewed
                            ? Colors.grey
                            : const Color(0xFFF9A825),
                      ),
                      label: Text(
                        hasReviewed
                            ? widget.t('Already Reviewed', 'پہلے ہی جائزہ دیا', 'Pehle hi review diya')
                            : widget.t('Give Review', 'جائزہ دیں', 'Review Dein'),
                        style: TextStyle(
                          fontFamily: widget.isUrdu
                              ? 'NotoNastaliqUrdu'
                              : null,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: hasReviewed
                            ? Colors.grey
                            : const Color(0xFFF9A825),
                        side: BorderSide(
                          color: hasReviewed
                              ? Colors.grey
                              : const Color(0xFFF9A825),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
// ── My Deals Screen ───────────────────────────────────────────────────────────
class _MyDealsScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final String farmerPhone;

  const _MyDealsScreen({
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.farmerPhone,
  });

  @override
  State<_MyDealsScreen> createState() => _MyDealsScreenState();
}

class _MyDealsScreenState extends State<_MyDealsScreen> {
  List<Deal> _deals = [];
  bool _isLoading = true;
  String _tab = 'pending';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final data = await database
          .getDealsByFarmer(widget.farmerPhone);
      setState(() => _deals = data);
    } finally {
      setState(() => _isLoading = false);
    }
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
          ? widget.t('✅ Deal accepted!', '✅ سودا قبول!',
          '✅ Deal qabool!')
          : widget.t('❌ Deal rejected', '❌ سودا مسترد',
          '❌ Deal reject')),
      backgroundColor:
      status == 'accepted' ? Colors.green : Colors.red,
    ));
  }

  List<Deal> get _filtered =>
      _deals.where((d) => d.status == _tab).toList();

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _tabBtn(
                  'pending',
                  widget.t(
                      'Pending', 'زیر التواء', 'Pending'),
                  orange,
                  isDark),
              const SizedBox(width: 8),
              _tabBtn(
                  'accepted',
                  widget.t('Accepted', 'منظور', 'Accepted'),
                  orange,
                  isDark),
              const SizedBox(width: 8),
              _tabBtn(
                  'rejected',
                  widget.t('Rejected', 'مسترد', 'Rejected'),
                  orange,
                  isDark),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            color: orange,
            child: _isLoading
                ? const Center(
                child: CircularProgressIndicator())
                : _filtered.isEmpty
                ? ListView(children: [
              const SizedBox(height: 100),
              Center(
                child: Column(
                  children: [
                    Icon(
                        Icons.handshake_outlined,
                        size: 64,
                        color: Colors.grey
                            .withValues(alpha: 0.4)),
                    const SizedBox(height: 12),
                    Text(
                        widget.t(
                            'No $_tab deals',
                            'کوئی سودا نہیں',
                            'Koi deal nahi'),
                        style: TextStyle(
                            color: Colors.grey[500])),
                  ],
                ),
              ),
            ])
                : ListView.builder(
              physics:
              const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: _filtered.length,
              itemBuilder: (context, index) {
                final deal = _filtered[index];
                final statusColor =
                deal.status == 'accepted'
                    ? Colors.green
                    : deal.status == 'rejected'
                    ? Colors.red
                    : Colors.orange;

                return Container(
                  margin: const EdgeInsets.only(
                      bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF1E1E1E)
                        : Colors.white,
                    borderRadius:
                    BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black
                              .withValues(alpha: 0.05),
                          blurRadius: 8)
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding:
                            const EdgeInsets.all(
                                8),
                            decoration: BoxDecoration(
                              color: orange.withValues(
                                  alpha: 0.1),
                              borderRadius:
                              BorderRadius.circular(
                                  10),
                            ),
                            child: Icon(
                                Icons
                                    .handshake_rounded,
                                color: orange,
                                size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                              children: [
                                Text(
                                  '+92 ${deal.operatorPhone}',
                                  style: TextStyle(
                                      fontWeight:
                                      FontWeight
                                          .bold,
                                      color: isDark
                                          ? Colors.white
                                          : Colors
                                          .black),
                                ),
                                if (deal
                                    .notes.isNotEmpty)
                                  Text(
                                    deal.notes,
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: Colors
                                            .grey[500]),
                                    maxLines: 2,
                                    overflow:
                                    TextOverflow
                                        .ellipsis,
                                  ),
                                Text(
                                  '${deal.createdAt.day}/${deal.createdAt.month}/${deal.createdAt.year}',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: Colors
                                          .grey[500]),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets
                                .symmetric(
                                horizontal: 8,
                                vertical: 4),
                            decoration: BoxDecoration(
                              color: statusColor
                                  .withValues(
                                  alpha: 0.1),
                              borderRadius:
                              BorderRadius.circular(
                                  8),
                            ),
                            child: Text(
                              deal.status ==
                                  'accepted'
                                  ? widget.t(
                                  'Accepted',
                                  'منظور',
                                  'Accepted')
                                  : deal.status ==
                                  'rejected'
                                  ? widget.t(
                                  'Rejected',
                                  'مسترد',
                                  'Rejected')
                                  : widget.t(
                                  'Pending',
                                  'باقی',
                                  'Pending'),
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight:
                                  FontWeight.w600,
                                  color: statusColor),
                            ),
                          ),
                        ],
                      ),
                      if (deal.status ==
                          'pending') ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () =>
                                    _update(deal.id,
                                        'rejected'),
                                style: OutlinedButton
                                    .styleFrom(
                                  foregroundColor:
                                  Colors.red,
                                  side:
                                  const BorderSide(
                                      color: Colors
                                          .red),
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                      BorderRadius
                                          .circular(
                                          10)),
                                ),
                                child: Text(widget.t(
                                    'Reject',
                                    'مسترد',
                                    'Reject')),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () =>
                                    _update(deal.id,
                                        'accepted'),
                                style: ElevatedButton
                                    .styleFrom(
                                  backgroundColor:
                                  Colors.green,
                                  foregroundColor:
                                  Colors.white,
                                  shape: RoundedRectangleBorder(
                                      borderRadius:
                                      BorderRadius
                                          .circular(
                                          10)),
                                ),
                                child: Text(widget.t(
                                    'Accept',
                                    'قبول',
                                    'Accept')),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _tabBtn(
      String tab, String label, Color orange, bool isDark) {
    final isSelected = _tab == tab;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = tab),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: isSelected
                ? orange.withValues(alpha: 0.1)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: isSelected
                    ? orange
                    : Colors.grey.withValues(alpha: 0.3)),
          ),
          child: Text(label,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color:
                  isSelected ? orange : Colors.grey[600],
                  fontWeight: isSelected
                      ? FontWeight.w600
                      : FontWeight.normal,
                  fontSize: 12,
                  fontFamily: widget.isUrdu
                      ? 'NotoNastaliqUrdu'
                      : null)),
        ),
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

  const _FarmerProfileScreen({
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.farmerPhone,
    required this.farmerName,
    required this.onLogout,
  });

  @override
  State<_FarmerProfileScreen> createState() =>
      _FarmerProfileScreenState();
}

class _FarmerProfileScreenState
    extends State<_FarmerProfileScreen> {
  String _selectedLang = 'en';

  @override
  void initState() {
    super.initState();
    _selectedLang = widget.selectedLang;
    languageNotifier.addListener(_onLangChange);
  }

  void _onLangChange() {
    if (mounted)
      setState(() => _selectedLang = languageNotifier.value);
  }

  @override
  void dispose() {
    languageNotifier.removeListener(_onLangChange);
    super.dispose();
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

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);

    return RefreshIndicator(
      onRefresh: () async {},
      color: orange,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Profile card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? [
                    const Color(0xFF7B3F00),
                    const Color(0xFFF57C00)
                  ]
                      : [
                    const Color(0xFFF57C00),
                    const Color(0xFFFF9800)
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                      color: orange.withValues(alpha: 0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 5))
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: Colors.white, width: 2),
                    ),
                    child: const Icon(Icons.person_rounded,
                        color: Colors.white, size: 32),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(widget.farmerName,
                            style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white)),
                        Text('+92 ${widget.farmerPhone}',
                            style: TextStyle(
                                fontSize: 13,
                                color: Colors.white
                                    .withValues(alpha: 0.85))),
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white
                                .withValues(alpha: 0.2),
                            borderRadius:
                            BorderRadius.circular(10),
                          ),
                          child: Text(
                              _t('Farmer', 'کسان', 'Kisan'),
                              style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.white)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Language
            _section(
                _t('Language', 'زبان', 'Zabaan'), isDark),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: _card(isDark),
              child: Row(
                children: [
                  Expanded(
                      child: _langChip(
                          'English', 'en', orange, isDark)),
                  const SizedBox(width: 8),
                  Expanded(
                      child: _langChip(
                          'اردو', 'ur', orange, isDark)),
                  const SizedBox(width: 8),
                  Expanded(
                      child: _langChip(
                          'Roman', 'roman_ur', orange, isDark)),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Theme
            _section(
                _t('Theme', 'تھیم', 'Theme'), isDark),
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
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                              color: orange.withValues(alpha: 0.1),
                              borderRadius:
                              BorderRadius.circular(10)),
                          child: Icon(
                              dark
                                  ? Icons.wb_sunny_rounded
                                  : Icons.nightlight_rounded,
                              color: orange),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            dark
                                ? _t('Switch to Light',
                                'روشن تھیم', 'Light Theme')
                                : _t('Switch to Dark',
                                'تاریک تھیم', 'Dark Theme'),
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? Colors.white
                                    : Colors.black,
                                fontFamily: isUrdu
                                    ? 'NotoNastaliqUrdu'
                                    : null),
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios_rounded,
                            size: 14, color: Colors.grey[400]),
                      ],
                    ),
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
              child: Column(
                children: [
                  _infoRow(Icons.agriculture_rounded,
                      'HarvestMate v1.0', isDark, orange),
                  const Divider(height: 20),
                  _infoRow(
                      Icons.school_rounded,
                      'Riphah International University Sahiwal',
                      isDark,
                      orange),
                  const Divider(height: 20),
                  _infoRow(
                      Icons.people_rounded,
                      'Fatima Saleem & Maham Arshad',
                      isDark,
                      orange),
                ],
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: widget.onLogout,
                icon: const Icon(Icons.logout_rounded),
                label: Text(
                    _t('Logout', 'لاگ آؤٹ', 'Logout'),
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius:
                      BorderRadius.circular(14)),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, bool isDark) => Align(
    alignment: Alignment.centerLeft,
    child: Text(title,
        style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color:
            isDark ? Colors.white70 : Colors.grey[700],
            fontFamily:
            isUrdu ? 'NotoNastaliqUrdu' : null)),
  );

  BoxDecoration _card(bool isDark) => BoxDecoration(
    color:
    isDark ? const Color(0xFF1E1E1E) : Colors.white,
    borderRadius: BorderRadius.circular(16),
    boxShadow: [
      BoxShadow(
          color: Colors.black.withValues(alpha: 0.05),
          blurRadius: 8)
    ],
  );

  Widget _langChip(
      String label, String lang, Color primary, bool isDark) {
    final isSelected = _selectedLang == lang;
    return GestureDetector(
      onTap: () => _changeLang(lang),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? primary.withValues(alpha: 0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: isSelected
                  ? primary
                  : Colors.grey.withValues(alpha: 0.3),
              width: 1.5),
        ),
        child: Text(label,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected
                    ? FontWeight.w600
                    : FontWeight.normal,
                color: isSelected
                    ? primary
                    : (isDark
                    ? Colors.grey[400]
                    : Colors.grey[700]))),
      ),
    );
  }

  Widget _infoRow(
      IconData icon, String text, bool isDark, Color color) =>
      Row(
        children: [
          Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, color: color, size: 18)),
          const SizedBox(width: 12),
          Expanded(
              child: Text(text,
                  style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? Colors.white70
                          : Colors.grey[700]))),
        ],
      );
}