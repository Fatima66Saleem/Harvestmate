import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import '../../utils/language_manager.dart';
import '../../db/database_instance.dart';
import '../../db/database.dart';
import 'package:drift/drift.dart' show Value;

// Global theme toggle function
void toggleTheme(BuildContext context) {
  // Theme toggle logic - you can implement this
}

class FarmerHomeScreen extends StatefulWidget {
  const FarmerHomeScreen({super.key});

  @override
  State<FarmerHomeScreen> createState() => _FarmerHomeScreenState();
}

class _FarmerHomeScreenState extends State<FarmerHomeScreen>
    with TickerProviderStateMixin {
  int _currentIndex = 0;
  String _selectedLang = 'en';
  late AnimationController _fadeController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _loadLanguage();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeIn),
    );
    _fadeController.forward();
  }

  Future<void> _loadLanguage() async {
    final lang = await LanguageManager.getSavedLanguage();
    setState(() => _selectedLang = lang);
  }

  String _t(String en, String ur, String roman) {
    if (_selectedLang == 'ur') return ur;
    if (_selectedLang == 'roman_ur') return roman;
    return en;
  }

  bool get isUrdu => _selectedLang == 'ur';

  Future<void> _logout() async {
    // Show confirmation dialog before logout
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            _t('Logout', 'لاگ آؤٹ', 'Logout'),
            style: TextStyle(
              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
            ),
          ),
          content: Text(
            _t('Are you sure you want to logout?', 'کیا آپ لاگ آؤٹ کرنا چاہتے ہیں؟', 'Kya aap logout karna chahte hain?'),
            style: TextStyle(
              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                _t('Cancel', 'منسوخ', 'Cancel'),
                style: TextStyle(
                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: Text(
                _t('Logout', 'لاگ آؤٹ', 'Logout'),
                style: TextStyle(
                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (shouldLogout == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('phone');
      await prefs.remove('role');
      await prefs.remove('name');
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const _RoleSelectionRedirect()),
              (_) => false,
        );
      }
    }
  }

  List<Widget> get _screens => [
    _FarmerDashboard(
      selectedLang: _selectedLang,
      t: _t,
      isUrdu: isUrdu,
      onNavigate: (index) {
        setState(() {
          _currentIndex = index;
        });
      },
    ),
    _FasalStatusScreen(
      selectedLang: _selectedLang,
      t: _t,
      isUrdu: isUrdu,
    ),
    _MyDealsScreen(
      selectedLang: _selectedLang,
      t: _t,
      isUrdu: isUrdu,
    ),
    _ReviewScreen(
      selectedLang: _selectedLang,
      t: _t,
      isUrdu: isUrdu,
    ),
    _FarmerProfileScreen(
      selectedLang: _selectedLang,
      t: _t,
      isUrdu: isUrdu,
      onLogout: _logout,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            // Go back to previous screen or show confirmation
            if (_currentIndex != 0) {
              setState(() {
                _currentIndex = 0;
              });
            } else {
              // If on home screen, show logout dialog or go back
              _logout();
            }
          },
        ),
        title: Text(
          'HarvestMate 🌾',
          style: TextStyle(
            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              isDark ? Icons.wb_sunny_rounded : Icons.nightlight_round,
            ),
            onPressed: () => toggleTheme(context),
          ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: KeyedSubtree(
            key: ValueKey(_currentIndex),
            child: _screens[_currentIndex],
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: orange,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.grass_rounded),
            label: 'Crop',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.handshake_rounded),
            label: 'Deals',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.star_rounded),
            label: 'Reviews',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }
}

// ── Role Selection Redirect ───────────────────────────────────────────────────
class _RoleSelectionRedirect extends StatelessWidget {
  const _RoleSelectionRedirect();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

// ── Farmer Dashboard ──────────────────────────────────────────────────────────
class _FarmerDashboard extends StatelessWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final Function(int) onNavigate;

  const _FarmerDashboard({
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);

    return SingleChildScrollView(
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
                    ? [const Color(0xFF7B3F00), const Color(0xFFF57C00)]
                    : [const Color(0xFFF57C00), const Color(0xFFFF9800)],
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
                    const Icon(Icons.person_rounded, color: Colors.white, size: 32),
                    const SizedBox(width: 12),
                    Text(
                      t('Farmer Dashboard', 'کسان ڈیش بورڈ', 'Kisan Dashboard'),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  t('Share your crop status & connect with operators',
                      'اپنی فصل کی معلومات شیئر کریں', 'Apni fasal ki info share karein'),
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.9),
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Quick actions
          Text(
            t('Quick Actions', 'فوری اقدامات', 'Quick Actions'),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF1A1A1A),
              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
            ),
          ),
          const SizedBox(height: 12),

          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.25,
            children: [
              _actionCard(
                context,
                icon: Icons.grass_rounded,
                color: const Color(0xFF2E7D32),
                title: t('Crop Status', 'فصل کی حالت', 'Fasal Status'),
                subtitle: t('Upload photo', 'فوٹو اپلوڈ کریں', 'Photo upload karein'),
                isDark: isDark,
                isUrdu: isUrdu,
                onTap: () => onNavigate(1),
              ),
              _actionCard(
                context,
                icon: Icons.handshake_rounded,
                color: const Color(0xFF1976D2),
                title: t('My Deals', 'میرے سودے', 'Mere Saude'),
                subtitle: t('View deals', 'سودے دیکھیں', 'Saude dekhein'),
                isDark: isDark,
                isUrdu: isUrdu,
                onTap: () => onNavigate(2),
              ),
              _actionCard(
                context,
                icon: Icons.star_rounded,
                color: const Color(0xFFF9A825),
                title: t('Give Review', 'جائزہ دیں', 'Review Dein'),
                subtitle: t('Rate operator', 'آپریٹر کو ریٹ کریں', 'Operator ko rate karein'),
                isDark: isDark,
                isUrdu: isUrdu,
                onTap: () => onNavigate(3),
              ),
              _actionCard(
                context,
                icon: Icons.person_rounded,
                color: const Color(0xFF7B1FA2),
                title: t('Profile', 'پروفائل', 'Profile'),
                subtitle: t('Manage account', 'اکاؤنٹ', 'Account'),
                isDark: isDark,
                isUrdu: isUrdu,
                onTap: () => onNavigate(4),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Tips
          Text(
            t('Farming Tips 🌱', 'کاشتکاری کے نکات 🌱', 'Farming Tips 🌱'),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF1A1A1A),
              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
            ),
          ),
          const SizedBox(height: 12),
          _tipCard(
            context,
            tip: t(
              '🌾 Upload clear photos of your crop for better operator matching',
              '🌾 بہتر میچنگ کے لیے فصل کی واضح تصاویر اپلوڈ کریں',
              '🌾 Behtar matching ke liye fasal ki wazeh photos upload karein',
            ),
            isDark: isDark,
            isUrdu: isUrdu,
          ),
          const SizedBox(height: 8),
          _tipCard(
            context,
            tip: t(
              '⭐ Rate your operator after each harvest for better service',
              '⭐ بہتر سروس کے لیے ہر کٹائی کے بعد آپریٹر کو ریٹ کریں',
              '⭐ Behtar service ke liye har katai ke baad operator ko rate karein',
            ),
            isDark: isDark,
            isUrdu: isUrdu,
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _actionCard(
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
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.15),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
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
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
              ),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: Colors.grey[500],
                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tipCard(BuildContext context, {required String tip, required bool isDark, required bool isUrdu}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF2E7D32).withValues(alpha: 0.2)),
      ),
      child: Text(
        tip,
        style: TextStyle(
          fontSize: 13,
          color: isDark ? Colors.grey[300] : Colors.grey[700],
          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
          height: 1.5,
        ),
      ),
    );
  }
}

// ── Fasal Status Screen with Crop Type Dropdown ──────────────────────────────
class _FasalStatusScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;

  const _FasalStatusScreen({
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
  });

  @override
  State<_FasalStatusScreen> createState() => _FasalStatusScreenState();
}

class _FasalStatusScreenState extends State<_FasalStatusScreen> {
  File? _selectedImage;
  double _readyPercent = 50;
  String _selectedCropType = 'Wheat';
  final _customCropController = TextEditingController();
  final _acresController = TextEditingController();
  final _locationController = TextEditingController();
  bool _isLoading = false;
  bool _isCustomCrop = false;
  List<FasalInfoData> _myFasals = [];

  final List<String> _cropTypes = [
    'Wheat',
    'Rice',
    'Cotton',
    'Sugarcane',
    'Corn',
    'Sunflower',
    'Other'
  ];

  @override
  void initState() {
    super.initState();
    _loadMyFasals();
  }

  Future<void> _loadMyFasals() async {
    final prefs = await SharedPreferences.getInstance();
    final farmerPhone = prefs.getString('phone') ?? '';
    final allFasals = await appDatabase.getAllFasalInfo();
    setState(() {
      _myFasals = allFasals.where((f) => f.farmerPhone == farmerPhone).toList();
    });
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (picked != null) {
      setState(() => _selectedImage = File(picked.path));
    }
  }

  Future<void> _takePhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.camera, imageQuality: 70);
    if (picked != null) {
      setState(() => _selectedImage = File(picked.path));
    }
  }

  String _getCropValue() {
    if (_isCustomCrop) {
      return _customCropController.text.trim().isEmpty ? 'Other' : _customCropController.text;
    }
    return _selectedCropType;
  }

  Future<void> _saveToDatabase() async {
    final cropValue = _getCropValue();
    if (cropValue.isEmpty || cropValue == 'Other' && _isCustomCrop && _customCropController.text.trim().isEmpty) {
      _showSnackBar(widget.t('Please select or enter crop type', 'فصل کی قسم منتخب یا درج کریں', 'Fasal ki qisam select ya darj karein'), Colors.red);
      return;
    }
    if (_acresController.text.isEmpty) {
      _showSnackBar(widget.t('Please enter acres', 'ایکڑ درج کریں', 'Acre darj karein'), Colors.red);
      return;
    }
    if (_locationController.text.isEmpty) {
      _showSnackBar(widget.t('Please enter location', 'مقام درج کریں', 'Muqam darj karein'), Colors.red);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final farmerPhone = prefs.getString('phone') ?? '';
      final farmerName = prefs.getString('name') ?? 'Farmer';

      await appDatabase.insertFasalInfo(
        FasalInfoCompanion(
          farmerPhone: Value(farmerPhone),
          farmerName: Value(farmerName),
          cropType: Value(cropValue),
          acres: Value(double.tryParse(_acresController.text) ?? 0),
          readyPercent: Value(_readyPercent),
          location: Value(_locationController.text),
          photoPath: Value(_selectedImage?.path),
          isAvailable: Value(true),
        ),
      );

      await _loadMyFasals();
      _clearForm();
      _showSnackBar(widget.t('✅ Crop status saved!', '✅ فصل کی حالت محفوظ ہو گئی!', '✅ Fasal status save ho gaya!'), Colors.green);
    } catch (e) {
      _showSnackBar('Error: $e', Colors.red);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _clearForm() {
    _acresController.clear();
    _locationController.clear();
    _customCropController.clear();
    setState(() {
      _selectedImage = null;
      _readyPercent = 50;
      _selectedCropType = 'Wheat';
      _isCustomCrop = false;
    });
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color, behavior: SnackBarBehavior.floating),
    );
  }

  Color _getReadyColor(double percent) {
    if (percent < 40) return Colors.red;
    if (percent < 70) return Colors.orange;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          TabBar(
            tabs: [
              Tab(text: widget.t('Upload New', 'نیا اپ لوڈ', 'New Upload')),
              Tab(text: widget.t('My Crops', 'میری فصلیں', 'Meri Fasalein')),
            ],
            indicatorColor: orange,
            labelColor: orange,
            unselectedLabelColor: Colors.grey,
          ),
          Expanded(
            child: TabBarView(
              children: [
                // Tab 1: Upload Form
                SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Photo upload
                      GestureDetector(
                        onTap: _pickImage,
                        child: Container(
                          width: double.infinity,
                          height: 200,
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: orange.withValues(alpha: 0.3), width: 2),
                          ),
                          child: _selectedImage != null
                              ? ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Image.file(_selectedImage!, fit: BoxFit.cover),
                          )
                              : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_photo_alternate_rounded, size: 56, color: orange.withValues(alpha: 0.6)),
                              const SizedBox(height: 12),
                              Text(widget.t('Tap to upload crop photo', 'فصل کی تصویر اپلوڈ کریں', 'Fasal ki photo upload karein'),
                                  style: TextStyle(color: Colors.grey[500])),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _takePhoto,
                              icon: const Icon(Icons.camera_alt_rounded),
                              label: Text(widget.t('Camera', 'کیمرہ', 'Camera')),
                              style: OutlinedButton.styleFrom(foregroundColor: orange, side: BorderSide(color: orange)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _pickImage,
                              icon: const Icon(Icons.photo_library_rounded),
                              label: Text(widget.t('Gallery', 'گیلری', 'Gallery')),
                              style: OutlinedButton.styleFrom(foregroundColor: orange, side: BorderSide(color: orange)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Crop Type Dropdown
                      Text(
                        widget.t('Crop Type', 'فصل کی قسم', 'Fasal Ki Qisam'),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white70 : Colors.grey[700],
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (!_isCustomCrop)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedCropType,
                              isExpanded: true,
                              dropdownColor: isDark ? const Color(0xFF2A2A2A) : Colors.white,
                              items: _cropTypes.map((crop) {
                                return DropdownMenuItem(
                                  value: crop,
                                  child: Text(crop),
                                );
                              }).toList(),
                              onChanged: (val) {
                                setState(() {
                                  _selectedCropType = val!;
                                  if (val == 'Other') {
                                    _isCustomCrop = true;
                                  }
                                });
                              },
                            ),
                          ),
                        ),
                      if (_isCustomCrop)
                        Column(
                          children: [
                            TextField(
                              controller: _customCropController,
                              decoration: InputDecoration(
                                hintText: widget.t('Enter crop name', 'فصل کا نام درج کریں', 'Fasal ka naam darj karein'),
                                prefixIcon: Icon(Icons.edit_note_rounded, color: orange),
                                filled: true,
                                fillColor: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: orange, width: 2)),
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _isCustomCrop = false;
                                  _selectedCropType = 'Wheat';
                                  _customCropController.clear();
                                });
                              },
                              child: Text(widget.t('Back to predefined list', 'پہلے سے طے شدہ فہرست پر واپس جائیں', 'Pehle se tay shuda fehrist par wapas jayen')),
                            ),
                          ],
                        ),
                      const SizedBox(height: 16),

                      // Acres
                      _buildTextField(
                        controller: _acresController,
                        label: widget.t('Total Acres', 'کل ایکڑ', 'Kul Acre'),
                        icon: Icons.crop_square_rounded,
                        hint: widget.t('e.g. 5', 'مثلاً 5', 'jaise 5'),
                        isDark: isDark,
                        orange: orange,
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 14),

                      // Location
                      _buildTextField(
                        controller: _locationController,
                        label: widget.t('Village/City', 'گاؤں/شہر', 'Gaon/Shehar'),
                        icon: Icons.location_on_rounded,
                        hint: widget.t('e.g. Sahiwal', 'مثلاً ساہیوال', 'jaise Sahiwal'),
                        isDark: isDark,
                        orange: orange,
                      ),
                      const SizedBox(height: 20),

                      // Ready percentage
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(widget.t('Crop Ready %', 'فصل تیاری %', 'Fasal Tayyari %'),
                                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: isDark ? Colors.white : Colors.black)),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(color: _getReadyColor(_readyPercent).withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
                                  child: Text('${_readyPercent.toInt()}%',
                                      style: TextStyle(fontWeight: FontWeight.bold, color: _getReadyColor(_readyPercent), fontSize: 16)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Slider(
                              value: _readyPercent,
                              min: 0,
                              max: 100,
                              divisions: 10,
                              activeColor: _getReadyColor(_readyPercent),
                              inactiveColor: _getReadyColor(_readyPercent).withValues(alpha: 0.2),
                              onChanged: (val) => setState(() => _readyPercent = val),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(widget.t('Not Ready', 'تیار نہیں', 'Tayyar Nahi'), style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                                Text(widget.t('Fully Ready', 'مکمل تیار', 'Mukammal Tayyar'), style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Save button
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton.icon(
                          onPressed: _isLoading ? null : _saveToDatabase,
                          icon: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.save_rounded),
                          label: Text(_isLoading ? 'Saving...' : widget.t('Save Crop Status', 'فصل کی حالت محفوظ کریں', 'Fasal Status Save Karein')),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: orange,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
                // Tab 2: My Crops List
                _buildMyCropsList(isDark, orange),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMyCropsList(bool isDark, Color orange) {
    if (_myFasals.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.grass_outlined, size: 80, color: Colors.grey.withValues(alpha: 0.4)),
            const SizedBox(height: 16),
            Text(widget.t('No crops uploaded yet', 'ابھی کوئی فصل اپ لوڈ نہیں', 'Abhi koi fasal upload nahi'),
                style: TextStyle(fontSize: 16, color: Colors.grey[500])),
            const SizedBox(height: 8),
            Text(widget.t('Tap + to add your first crop', 'اپنی پہلی فصل شامل کریں', 'Apni pehli fasal shamil karein'),
                style: TextStyle(fontSize: 13, color: Colors.grey[400])),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _myFasals.length,
      itemBuilder: (context, index) {
        final fasal = _myFasals[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 4))],
          ),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: fasal.photoPath != null && File(fasal.photoPath!).existsSync()
                    ? ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(File(fasal.photoPath!), fit: BoxFit.cover),
                )
                    : Icon(Icons.grass_rounded, color: orange, size: 30),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(fasal.cropType, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
                    const SizedBox(height: 4),
                    Text('${fasal.acres.toStringAsFixed(1)} acres', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                    Text(fasal.location, style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _getReadyColor(fasal.readyPercent).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text('${fasal.readyPercent.toInt()}%', style: TextStyle(color: _getReadyColor(fasal.readyPercent), fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String hint,
    required bool isDark,
    required Color orange,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: orange),
        filled: true,
        fillColor: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: orange, width: 2)),
      ),
    );
  }

  @override
  void dispose() {
    _acresController.dispose();
    _locationController.dispose();
    _customCropController.dispose();
    super.dispose();
  }
}

// ── My Deals Screen ──────────────────────────────────────────────────────────
// ── My Deals Screen (Complete with functionality) ─────────────────────────────
class _MyDealsScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;

  const _MyDealsScreen({
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
  });

  @override
  State<_MyDealsScreen> createState() => _MyDealsScreenState();
}

class _MyDealsScreenState extends State<_MyDealsScreen> {
  List<Deal> _myDeals = [];
  List<FasalInfoData> _myFasals = [];
  bool _isLoading = true;
  String _selectedTab = 'pending'; // pending, accepted, rejected

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final farmerPhone = prefs.getString('phone') ?? '';

      final allDeals = await appDatabase.getAllDeals();
      final allFasals = await appDatabase.getAllFasalInfo();

      setState(() {
        _myDeals = allDeals.where((d) => d.farmerPhone == farmerPhone).toList();
        _myFasals = allFasals.where((f) => f.farmerPhone == farmerPhone).toList();
      });
    } catch (e) {
      debugPrint('Error loading deals: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updateDealStatus(int dealId, String newStatus) async {
    setState(() => _isLoading = true);
    try {
      final deal = _myDeals.firstWhere((d) => d.id == dealId);
      await appDatabase.updateDeal(
        DealsCompanion(
          id: Value(deal.id),
          operatorPhone: Value(deal.operatorPhone),
          farmerPhone: Value(deal.farmerPhone),
          fasalInfoId: Value(deal.fasalInfoId),
          status: Value(newStatus),
          notes: Value(deal.notes),
        ),
      );
      await _loadData();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newStatus == 'accepted'
                ? widget.t('✅ Deal accepted!', '✅ سودا قبول کر لیا!', '✅ Deal qabool kar li!')
                : widget.t('❌ Deal rejected', '❌ سودا مسترد کر دیا', '❌ Deal mustarad kar diya'),
          ),
          backgroundColor: newStatus == 'accepted' ? Colors.green : Colors.red,
        ),
      );
    } catch (e) {
      debugPrint('Error updating deal: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  String _getCropName(int fasalInfoId) {
    final fasal = _myFasals.firstWhere((f) => f.id == fasalInfoId, orElse: () => FasalInfoData(
      id: 0,
      farmerPhone: '',
      farmerName: '',
      cropType: 'Unknown',
      acres: 0,
      readyPercent: 0,
      location: '',
      photoPath: null,
      notes: '',
      isAvailable: false,
      updatedAt: DateTime.now(),
    ));
    return fasal.cropType;
  }

  List<Deal> _getFilteredDeals() {
    if (_selectedTab == 'pending') {
      return _myDeals.where((d) => d.status == 'pending').toList();
    } else if (_selectedTab == 'accepted') {
      return _myDeals.where((d) => d.status == 'accepted').toList();
    } else {
      return _myDeals.where((d) => d.status == 'rejected').toList();
    }
  }

  String _parsePriceFromNotes(String notes) {
    final regex = RegExp(r'Price: PKR (\d+)');
    final match = regex.firstMatch(notes);
    if (match != null) {
      return match.group(1)!;
    }
    return '0';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);
    final filteredDeals = _getFilteredDeals();

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: Column(
          children: [
            // Tab selector
            Container(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  _buildTabButton('pending', widget.t('Pending', 'زیر التواء', 'Pending'), orange, isDark),
                  const SizedBox(width: 8),
                  _buildTabButton('accepted', widget.t('Accepted', 'منظور شدہ', 'Accepted'), orange, isDark),
                  const SizedBox(width: 8),
                  _buildTabButton('rejected', widget.t('Rejected', 'مسترد شدہ', 'Rejected'), orange, isDark),
                ],
              ),
            ),

            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : filteredDeals.isEmpty
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _selectedTab == 'pending' ? Icons.pending_actions_rounded :
                      _selectedTab == 'accepted' ? Icons.check_circle_rounded :
                      Icons.cancel_rounded,
                      size: 80,
                      color: Colors.grey.withValues(alpha: 0.4),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _selectedTab == 'pending'
                          ? widget.t('No pending deals', 'کوئی زیر التواء سودا نہیں', 'Koi pending deal nahi')
                          : _selectedTab == 'accepted'
                          ? widget.t('No accepted deals', 'کوئی منظور شدہ سودا نہیں', 'Koi accepted deal nahi')
                          : widget.t('No rejected deals', 'کوئی مسترد شدہ سودا نہیں', 'Koi rejected deal nahi'),
                      style: TextStyle(fontSize: 16, color: Colors.grey[500]),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.t('Deals from operators will appear here', 'آپریٹرز کے سودے یہاں نظر آئیں گے', 'Operators kay sauday yahan nazar aayein ge'),
                      style: TextStyle(fontSize: 13, color: Colors.grey[400]),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
                  : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: filteredDeals.length,
                itemBuilder: (context, index) {
                  final deal = filteredDeals[index];
                  final price = _parsePriceFromNotes(deal.notes);
                  final cropName = _getCropName(deal.fasalInfoId);

                  return TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: Duration(milliseconds: 300 + (index * 80)),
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
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header
                          Row(
                            children: [
                              Container(
                                width: 45,
                                height: 45,
                                decoration: BoxDecoration(
                                  color: orange.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.handshake_rounded, color: Color(0xFFF57C00)),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      cropName,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? Colors.white : Colors.black,
                                      ),
                                    ),
                                    Text(
                                      '${widget.t('Price', 'قیمت', 'Price')}: PKR $price',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: deal.status == 'pending'
                                      ? Colors.orange.withValues(alpha: 0.1)
                                      : deal.status == 'accepted'
                                      ? Colors.green.withValues(alpha: 0.1)
                                      : Colors.red.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  deal.status == 'pending'
                                      ? widget.t('Pending', 'زیر التواء', 'Pending')
                                      : deal.status == 'accepted'
                                      ? widget.t('Accepted', 'منظور', 'Accepted')
                                      : widget.t('Rejected', 'مسترد', 'Rejected'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: deal.status == 'pending'
                                        ? Colors.orange
                                        : deal.status == 'accepted'
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Notes
                          Text(
                            deal.notes,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[500],
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 12),

                          // Date
                          Row(
                            children: [
                              Icon(Icons.calendar_today_rounded, size: 12, color: Colors.grey[500]),
                              const SizedBox(width: 4),
                              Text(
                                '${deal.createdAt.day}/${deal.createdAt.month}/${deal.createdAt.year}',
                                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                              ),
                            ],
                          ),

                          if (deal.status == 'pending') ...[
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _updateDealStatus(deal.id, 'rejected'),
                                    icon: const Icon(Icons.close_rounded, size: 18),
                                    label: Text(widget.t('Reject', 'مسترد کریں', 'Reject')),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.red,
                                      side: const BorderSide(color: Colors.red),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () => _updateDealStatus(deal.id, 'accepted'),
                                    icon: const Icon(Icons.check_rounded, size: 18),
                                    label: Text(widget.t('Accept', 'قبول کریں', 'Accept')),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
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
    );
  }

  Widget _buildTabButton(String tab, String label, Color orange, bool isDark) {
    final isSelected = _selectedTab == tab;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = tab),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? orange.withValues(alpha: 0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? orange : Colors.grey.withValues(alpha: 0.3),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? orange : Colors.grey[600],
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Review Screen ─────────────────────────────────────────────────────────────
class _ReviewScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;

  const _ReviewScreen({
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
  });

  @override
  State<_ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<_ReviewScreen> {
  double _rating = 0;
  final _commentController = TextEditingController();
  bool _isLoading = false;

  Future<void> _submitReview() async {
    if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.t('Please select a rating', 'ریٹنگ منتخب کریں', 'Rating select karein')), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await Future.delayed(const Duration(seconds: 1));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.t('⭐ Review submitted! Thank you', '⭐ جائزہ جمع ہو گیا! شکریہ', '⭐ Review submit ho gaya! Shukriya')),
          backgroundColor: Colors.green,
        ),
      );
      _rating = 0;
      _commentController.clear();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  String _getRatingText() {
    if (_rating == 0) return widget.t('Tap stars to rate', 'ستارے دبائیں', 'Stars dabao');
    if (_rating == 1) return widget.t('Poor 😞', 'خراب 😞', 'Kharab 😞');
    if (_rating == 2) return widget.t('Fair 😐', 'ٹھیک ہے 😐', 'Theek hai 😐');
    if (_rating == 3) return widget.t('Good 🙂', 'اچھا 🙂', 'Acha 🙂');
    if (_rating == 4) return widget.t('Very Good 😊', 'بہت اچھا 😊', 'Bohat Acha 😊');
    return widget.t('Excellent! 🌟', 'بہترین! 🌟', 'Behtareen! 🌟');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.t('Rate Your Operator', 'آپریٹر کو ریٹ کریں', 'Operator ko Rate Karein'),
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1A1A1A)),
          ),
          const SizedBox(height: 4),
          Text(
            widget.t('Your feedback helps improve service quality', 'آپ کا جائزہ سروس بہتر بنانے میں مدد کرتا ہے', 'Aapka review service behtar banane mein madad karta hai'),
            style: TextStyle(fontSize: 13, color: Colors.grey[500]),
          ),
          const SizedBox(height: 32),
          Center(
            child: Column(
              children: [
                Text(_getRatingText(), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: orange)),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    return GestureDetector(
                      onTap: () => setState(() => _rating = index + 1.0),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(8),
                        child: Icon(
                          index < _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                          size: 48,
                          color: index < _rating ? const Color(0xFFF9A825) : Colors.grey[400],
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          TextField(
            controller: _commentController,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: widget.t('Write your review', 'اپنا جائزہ لکھیں', 'Apna review likhein'),
              hintText: widget.t('How was the service?', 'سروس کیسی تھی؟', 'Service kaisi thi?'),
              prefixIcon: const Icon(Icons.rate_review_rounded),
              filled: true,
              fillColor: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: orange, width: 2)),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _submitReview,
              icon: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.send_rounded),
              label: Text(_isLoading ? 'Submitting...' : widget.t('Submit Review', 'جائزہ جمع کریں', 'Review Submit Karein')),
              style: ElevatedButton.styleFrom(
                backgroundColor: orange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }
}

// ── Farmer Profile Screen ─────────────────────────────────────────────────────
class _FarmerProfileScreen extends StatelessWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final VoidCallback onLogout;

  const _FarmerProfileScreen({
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final orange = const Color(0xFFF57C00);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const SizedBox(height: 20),
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: orange.withValues(alpha: 0.15),
              shape: BoxShape.circle,
              border: Border.all(color: orange, width: 2),
            ),
            child: Icon(Icons.person_rounded, size: 48, color: orange),
          ),
          const SizedBox(height: 12),
          Text(
            t('Farmer', 'کسان', 'Kisan'),
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black),
          ),
          const SizedBox(height: 32),

          _settingTile(
            context,
            icon: Icons.language_rounded,
            title: t('Language', 'زبان', 'Zabaan'),
            subtitle: t('English / اردو / Roman', 'English / اردو / Roman', 'English / اردو / Roman'),
            isDark: isDark,
            orange: orange,
            onTap: () {},
          ),
          _settingTile(
            context,
            icon: Icons.brightness_6_rounded,
            title: t('Theme', 'تھیم', 'Theme'),
            subtitle: t('Light / Dark', 'روشن / تاریک', 'Light / Dark'),
            isDark: isDark,
            orange: orange,
            onTap: () => toggleTheme(context),
          ),
          _settingTile(
            context,
            icon: Icons.info_outline_rounded,
            title: t('About App', 'ایپ کے بارے میں', 'App ke Baare Mein'),
            subtitle: 'HarvestMate v1.0',
            isDark: isDark,
            orange: orange,
            onTap: () {},
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: onLogout,
              icon: const Icon(Icons.logout_rounded),
              label: Text(t('Logout', 'لاگ آؤٹ', 'Logout')),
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
    );
  }

  Widget _settingTile(BuildContext context, {required IconData icon, required String title, required String subtitle, required bool isDark, required Color orange, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: orange.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: orange, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: isDark ? Colors.white : Colors.black)),
                  Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey[400]),
          ],
        ),
      ),
    );
  }
}