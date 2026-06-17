import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'dart:async';
import '../../../utils/language_manager.dart';
import '../../../widgets/voice_text_field.dart';
import '../../../utils/data_sync_notifier.dart';
import '../../../utils/profile_pic_manager.dart';
import '../../../main.dart';
import '../../../db/database_instance.dart';
import '../../shared/profile_qr_screen.dart';
import '../../../widgets/worker_qr_sheet.dart';
import '../../../utils/harvestmate_qr.dart';
import 'package:fl_chart/fl_chart.dart';

// ============================================================
// UTILITY EXTENSIONS
// ============================================================

extension StringExtension on String {
  String formatPhoneNumber() {
    String cleaned = replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.length == 10) {
      return cleaned;
    }
    if (cleaned.length == 11 && cleaned.startsWith('0')) {
      return cleaned.substring(1);
    }
    if (cleaned.length == 12 && cleaned.startsWith('92')) {
      return cleaned.substring(2);
    }
    return cleaned;
  }

  String getDisplayPhone() {
    return '+92 ${formatPhoneNumber()}';
  }
}

// ============================================================
// FARMER HOME SCREEN (MAIN CONTAINER)
// ============================================================

class FarmerProfileScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final bool isRoman;
  final String farmerPhone;
  final String farmerName;
  final File? profilePic;
  final VoidCallback onLogout;
  final Function(String) onNameUpdated;
  final Function(File?) onProfilePicUpdated;

  const FarmerProfileScreen({
    super.key,
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.isRoman,
    required this.farmerPhone,
    required this.farmerName,
    this.profilePic,
    required this.onLogout,
    required this.onNameUpdated,
    required this.onProfilePicUpdated,
  });

  @override
  State<FarmerProfileScreen> createState() => _FarmerProfileScreenState();
}


class _FarmerProfileScreenState extends State<FarmerProfileScreen>
    with SingleTickerProviderStateMixin {
  String _selectedLang = 'en';
  String _name = '';
  String _address = '';
  File? _profilePic;
  bool _isUpdatingName = false;
  bool _isUpdatingAddress = false;

  int _totalCrops = 0;
  int _activeDeals = 0;
  int _totalReviews = 0;
  bool _isLoadingStats = true;

  // Chart data — built from real DB
  int _dealsAccepted = 0;
  int _dealsPending = 0;
  int _dealsRejected = 0;
  // Last 7 days activity counts (index 0 = 6 days ago, index 6 = today)
  List<int> _weekActivity = List.filled(7, 0);
  bool _isLoadingCharts = true;

  int? _touchedDonutIndex;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  static const Color _orange = Color(0xFFE87722);
  static const Color _green = Color(0xFF2D7A45);
  static const Color _red = Color(0xFFCB3333);
  static const Color _amber = Color(0xFFD4870F);
  static const Color _cardDark = Color(0xFF1C1C1E);
  static const Color _surfaceDark = Color(0xFF2A2A2D);

  @override
  void initState() {
    super.initState();
    _selectedLang = widget.selectedLang;
    _name = widget.farmerName;
    _profilePic = widget.profilePic;

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);

    languageNotifier.addListener(_onLangChange);
    dataSyncNotifier.addListener(_onDataSync);
    _loadData();
    _loadStats();
    _loadChartData();
    _animController.forward();
  }

  void _onLangChange() {
    if (mounted) setState(() => _selectedLang = languageNotifier.value);
  }

  void _onDataSync() {
    if (mounted) {
      _loadStats();
      _loadChartData();
      _loadProfilePic();
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    languageNotifier.removeListener(_onLangChange);
    dataSyncNotifier.removeListener(_onDataSync);
    super.dispose();
  }

  Future<void> _loadProfilePic() async {
    final pic = await ProfilePicManager.loadForRole('farmer', widget.farmerPhone);
    if (mounted && pic != null) {
      setState(() => _profilePic = pic);
      widget.onProfilePicUpdated(pic);
    }
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _name = prefs.getString('name') ?? widget.farmerName;
        _address = prefs.getString('address') ?? '';
      });
    }
  }

  Future<void> _loadStats() async {
    if (!mounted) return;
    setState(() => _isLoadingStats = true);
    try {
      final crops = await appDatabase.getFasalInfoByFarmer(widget.farmerPhone);
      final deals = await appDatabase.getDealsByFarmer(widget.farmerPhone);
      final acceptedDeals = deals.where((d) => d.status == 'accepted').length;
      final reviews = await appDatabase.getReviewsByFarmer(widget.farmerPhone);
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

  Future<void> _loadChartData() async {
    if (!mounted) return;
    setState(() => _isLoadingCharts = true);
    try {
      final deals = await appDatabase.getDealsByFarmer(widget.farmerPhone);
      final crops = await appDatabase.getFasalInfoByFarmer(widget.farmerPhone);

      int accepted = 0, pending = 0, rejected = 0;
      for (final d in deals) {
        if (d.status == 'accepted') accepted++;
        else if (d.status == 'rejected') rejected++;
        else pending++;
      }

      // Build last-7-days activity from real deal + crop dates
      final List<int> week = List.filled(7, 0);
      final now = DateTime.now();

      for (final d in deals) {
        final diff = now.difference(d.createdAt).inDays;
        if (diff >= 0 && diff < 7) week[6 - diff]++;
      }
      for (final c in crops) {
        final diff = now.difference(c.updatedAt).inDays;
        if (diff >= 0 && diff < 7) week[6 - diff]++;
      }

      if (mounted) {
        setState(() {
          _dealsAccepted = accepted;
          _dealsPending = pending;
          _dealsRejected = rejected;
          _weekActivity = week;
          _isLoadingCharts = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingCharts = false);
    }
  }

  // ── Language helpers — original logic preserved ───────────
  String _t(String en, String ur, String roman) {
    if (widget.isUrdu) return ur;
    if (widget.isRoman) return roman;
    return en;
  }

  bool get isUrdu => widget.isUrdu;
  bool get isRoman => widget.isRoman;

  TextStyle _ts({
    double size = 14,
    FontWeight weight = FontWeight.normal,
    Color? color,
  }) =>
      TextStyle(
        fontSize: size,
        fontWeight: weight,
        color: color,
        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
        height: isUrdu ? 1.8 : 1.4,
      );

  String _getStatusText(String status) {
    if (status == 'accepted') return _t('Accepted', 'منظور', 'Manzoor');
    if (status == 'rejected') return _t('Rejected', 'مسترد', 'Mustard');
    return _t('Pending', 'زیر التواء', 'Zaer Iltawa');
  }

  String _getDisplayCrop(String englishCrop) {
    if (widget.isUrdu) {
      switch (englishCrop) {
        case 'Wheat': return 'گندم';
        case 'Rice': return 'چاول';
        case 'Cotton': return 'کپاس';
        case 'Sugarcane': return 'گنا';
        case 'Corn': return 'مکئی';
        case 'Sunflower': return 'سورج مکھی';
        default: return englishCrop;
      }
    } else if (widget.isRoman) {
      switch (englishCrop) {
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

  Future<void> _changeLang(String lang) async {
    await LanguageManager.changeLanguage(lang);
    setState(() => _selectedLang = lang);
  }

  Future<void> _pickProfilePic() async {
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          _t('Select Source', 'ماخذ منتخب کریں', 'Source Choose Karein'),
          style: _ts(size: 16, weight: FontWeight.w600),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(ctx, ImageSource.gallery),
            icon: const Icon(Icons.photo_library_rounded),
            label: Text(_t('Gallery', 'گیلری', 'Gallery'), style: _ts()),
          ),
          TextButton.icon(
            onPressed: () => Navigator.pop(ctx, ImageSource.camera),
            icon: const Icon(Icons.camera_alt_rounded),
            label: Text(_t('Camera', 'کیمرہ', 'Camera'), style: _ts()),
          ),
        ],
      ),
    );
    if (source != null) {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 70,
      );
      if (picked != null) {
        await ProfilePicManager.saveProfilePic(widget.farmerPhone, picked.path);
        if (mounted) {
          setState(() => _profilePic = File(picked.path));
          widget.onProfilePicUpdated(_profilePic);
        }
        _showSnackBar(
          _t('Profile photo updated!', 'تصویر اپ ڈیٹ ہو گئی!', 'Photo update ho gaya!'),
          _green,
        );
        dataSyncNotifier.notifyDataChanged(screenName: 'FarmerProfileScreen');
      }
    }
  }

  Future<void> _deleteProfilePic() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          _t('Remove Photo', 'تصویر ہٹائیں', 'Photo Hataein'),
          style: _ts(size: 16, weight: FontWeight.w600),
        ),
        content: Text(
          _t('Remove profile picture?', 'پروفائل تصویر ہٹائیں؟', 'Profile photo hataein?'),
          style: _ts(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(_t('No', 'نہیں', 'Nahi'), style: _ts()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(_t('Yes', 'ہاں', 'Haan'), style: _ts(color: _red)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ProfilePicManager.deleteProfilePic(widget.farmerPhone);
      if (mounted) {
        setState(() => _profilePic = null);
        widget.onProfilePicUpdated(null);
      }
      _showSnackBar(
        _t('Photo removed', 'تصویر ہٹا دی گئی', 'Photo hata di gai'),
        Colors.orange,
      );
      dataSyncNotifier.notifyDataChanged(screenName: 'FarmerProfileScreen');
    }
  }

  void _showSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: _ts(size: 13, color: Colors.white)),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _updateName() async {
    if (_name.trim().isEmpty) {
      _showSnackBar(
        _t('Name cannot be empty', 'نام خالی نہیں ہو سکتا', 'Naam khali nahi ho sakta'),
        _red,
      );
      return;
    }
    setState(() => _isUpdatingName = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('name', _name.trim());
      widget.onNameUpdated(_name.trim());
      dataSyncNotifier.notifyDataChanged(screenName: 'FarmerProfileScreen');
      _showSnackBar(
        _t('Name updated!', 'نام اپ ڈیٹ!', 'Naam update ho gaya!'),
        _green,
      );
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
      _showSnackBar(
        _t('Address updated!', 'پتہ اپ ڈیٹ!', 'Address update ho gaya!'),
        _green,
      );
    } finally {
      if (mounted) setState(() => _isUpdatingAddress = false);
    }
  }

  Future<void> _logoutWithConfirmation() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          _t('Logout', 'لاگ آؤٹ', 'Logout'),
          style: _ts(size: 16, weight: FontWeight.w600),
        ),
        content: Text(
          _t('Are you sure you want to logout?', 'کیا آپ لاگ آؤٹ کرنا چاہتے ہیں؟',
              'Kya aap logout karna chahte hain?'),
          style: _ts(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(_t('Cancel', 'منسوخ', 'Cancel'), style: _ts()),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(_t('Logout', 'لاگ آؤٹ', 'Logout'), style: _ts()),
          ),
        ],
      ),
    );
    if (confirm == true) widget.onLogout();
  }

  void _openFarmerQr() {
    showFarmerQrSheet(
      context: context,
      farmerPhone: widget.farmerPhone,
      farmerName: _name.isNotEmpty ? _name : widget.farmerName,
      profilePhoto: _profilePic,
      onEditCard: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProfileQrScreen(
              role: ProfileQrRole.farmer,
              phone: widget.farmerPhone,
              name: _name.isNotEmpty ? _name : widget.farmerName,
              profilePic: _profilePic,
            ),
          ),
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? _cardDark : const Color(0xFFF6F3EE);
    final cardBg = isDark ? _surfaceDark : Colors.white;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Directionality(
        textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: bg,
          body: FadeTransition(
            opacity: _fadeAnim,
            child: RefreshIndicator(
              onRefresh: () async {
                await _loadData();
                await _loadStats();
                await _loadChartData();
              },
              color: _orange,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // Profile Header
                  SliverToBoxAdapter(child: _buildProfileHeader(isDark)),

                  // QR card — tap to show scannable code (like worker screen)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Material(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          onTap: _openFarmerQr,
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: _orange.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.qr_code_2_rounded,
                                    color: _orange,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _t('My Farmer QR', 'میرا کسان QR', 'Mera Kisan QR'),
                                        style: _ts(size: 15, weight: FontWeight.w700),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _t(
                                          'Tap to view & share your QR card',
                                          'QR کارڈ دیکھیں اور شیئر کریں',
                                          'QR card dekhein aur share karein',
                                        ),
                                        style: _ts(size: 12, color: Colors.grey[600]),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(Icons.chevron_right_rounded,
                                    color: Colors.grey[400]),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Statistics
                  SliverToBoxAdapter(
                    child: _buildSection(
                      icon: Icons.bar_chart_rounded,
                      title: _t('Statistics', 'اعداد و شمار', 'Statistics'),
                      isDark: isDark,
                      cardBg: cardBg,
                      child: _isLoadingStats
                          ? _buildShimmerRow(3, 110)
                          : _buildStatsRow(isDark),
                    ),
                  ),

                  // Activity Charts (replaces Recent Activity)
                  SliverToBoxAdapter(
                    child: _buildSection(
                      icon: Icons.insights_rounded,
                      title: _t('Activity Overview', 'سرگرمیوں کا جائزہ', 'Sargarmiyon ka Jaiza'),
                      isDark: isDark,
                      cardBg: cardBg,
                      child: _isLoadingCharts
                          ? _buildShimmerBlock(280)
                          : _buildActivityCharts(isDark),
                    ),
                  ),

                  // Settings
                  SliverToBoxAdapter(
                    child: _buildSection(
                      icon: Icons.settings_rounded,
                      title: _t('Settings', 'ترتیبات', 'Settings'),
                      isDark: isDark,
                      cardBg: cardBg,
                      child: Column(
                        children: [
                          _buildSettingTile(
                            icon: Icons.qr_code_2_rounded,
                            title: _t('My Farmer QR', 'میرا کسان QR', 'Mera Kisan QR'),
                            subtitle: _t(
                              'Share your farm card with operators',
                              'آپریٹرز کے ساتھ فارم کارڈ شیئر کریں',
                              'Operators ke sath farm card share karein',
                            ),
                            isDark: isDark,
                            onTap: _openFarmerQr,
                          ),
                          _buildDivider(isDark),
                          _buildSettingTile(
                            icon: Icons.language_rounded,
                            title: _t('Language', 'زبان', 'Zaban'),
                            isDark: isDark,
                            trailing: _buildLangDropdown(isDark),
                          ),
                          _buildDivider(isDark),
                          _buildSettingTile(
                            icon: isDark
                                ? Icons.wb_sunny_rounded
                                : Icons.nightlight_rounded,
                            title: isDark
                                ? _t('Light Mode', 'روشن موڈ', 'Light Mode')
                                : _t('Dark Mode', 'تاریک موڈ', 'Dark Mode'),
                            isDark: isDark,
                            trailing: Switch(
                              value: isDark,
                              onChanged: (_) => toggleTheme(),
                              activeThumbColor: _orange,
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // About
                  SliverToBoxAdapter(
                    child: _buildSection(
                      icon: Icons.info_outline_rounded,
                      title: _t('About', 'معلومات', 'About'),
                      isDark: isDark,
                      cardBg: cardBg,
                      child: Column(
                        children: [
                          _buildAboutTile(Icons.agriculture_rounded, 'HarvestMate v1.0.0', isDark),
                          const SizedBox(height: 12),
                          _buildAboutTile(
                            Icons.school_rounded,
                            _t('Riphah International University Sahiwal',
                                'رفاہ انٹرنیشنل یونیورسٹی ساہیوال',
                                'Riphah International University Sahiwal'),
                            isDark,
                          ),
                          const SizedBox(height: 12),
                          _buildAboutTile(
                            Icons.people_rounded,
                            _t('Fatima Saleem & Maham Arshad', 'فاطمہ سلیم اور ماہم ارشد',
                                'Fatima Saleem & Maham Arshad'),
                            isDark,
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Logout
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                      child: _buildLogoutButton(),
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

  // ═══════════════════════════════════════════════════════════
  // PROFILE HEADER
  // ═══════════════════════════════════════════════════════════

  Widget _buildProfileHeader(bool isDark) {
    final nameCtrl = TextEditingController(text: _name);
    final addrCtrl = TextEditingController(text: _address);
    final textColor = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final hintColor = isDark ? Colors.grey[400] : Colors.grey[600];

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 52, 16, 0),
      decoration: BoxDecoration(
        color: _orange.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _orange.withOpacity(0.2), width: 0.5),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          children: [
            // Avatar + name row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar
                GestureDetector(
                  onTap: _pickProfilePic,
                  onLongPress: _profilePic != null ? _deleteProfilePic : null,
                  child: Stack(
                    children: [
                      Container(
                        width: 82,
                        height: 82,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: _orange, width: 2.5),
                          color: Colors.white.withOpacity(0.9),
                        ),
                        child: ClipOval(
                          child: _profilePic != null
                              ? Image.file(_profilePic!, fit: BoxFit.cover)
                              : Icon(Icons.person_rounded, size: 46, color: _orange),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: _orange, width: 1.5),
                          ),
                          child: Icon(Icons.camera_alt_rounded, size: 14, color: _orange),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),

                // Name + badge
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    isUrdu ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: _orange.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _orange.withOpacity(0.3), width: 0.8),
                        ),
                        child: Text(
                          _t('🌾 Farmer', '🌾 کسان', '🌾 Kisan'),
                          style: TextStyle(
                              fontSize: 11, color: _orange, fontWeight: FontWeight.w500),
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Name editable field
                      Row(
                        textDirection: TextDirection.ltr,
                        children: [
                          Expanded(
                            child: Theme(
                              data: Theme.of(context).copyWith(
                                splashColor: Colors.transparent,
                                highlightColor: Colors.transparent,
                                focusColor: Colors.transparent,
                                hoverColor: Colors.transparent,
                              ),
                              child: VoiceTextField(
                                controller: nameCtrl,
                                onChanged: (v) => _name = v,
                                textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: textColor,
                                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                  height: isUrdu ? 1.8 : 1.3,
                                ),
                                decoration: InputDecoration(
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                  hintText: _t('Your Name', 'آپ کا نام', 'Apka Naam'),
                                  hintStyle: TextStyle(
                                    fontSize: 14,
                                    color: hintColor,
                                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          _isUpdatingName
                              ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: _orange),
                          )
                              : GestureDetector(
                            onTap: _updateName,
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: _orange.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(Icons.check_rounded, size: 16, color: _orange),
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
            Divider(color: _orange.withOpacity(0.2), height: 1, thickness: 0.5),
            const SizedBox(height: 14),

            // Phone — always LTR, always shows +92
            Row(
              textDirection: TextDirection.ltr,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: _orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.phone_rounded, size: 14, color: _orange),
                ),
                const SizedBox(width: 10),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    widget.farmerPhone.getDisplayPhone(),
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontSize: 14,
                      color: textColor,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Address editable
            Row(
              textDirection: TextDirection.ltr,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: _orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.location_on_rounded, size: 14, color: _orange),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Theme(
                    data: Theme.of(context).copyWith(
                      splashColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      focusColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                    ),
                    child: VoiceTextField(
                      controller: addrCtrl,
                      onChanged: (v) => _address = v,
                      textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                      style: TextStyle(
                        fontSize: 13,
                        color: textColor,
                        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                        height: isUrdu ? 1.8 : 1.3,
                      ),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        hintText: _t('Your address', 'آپ کا پتہ', 'Apka pata'),
                        hintStyle: TextStyle(
                          fontSize: 12,
                          color: hintColor,
                          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                _isUpdatingAddress
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: _orange),
                )
                    : GestureDetector(
                  onTap: _updateAddress,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: _orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.save_rounded, size: 15, color: _orange),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // ACTIVITY CHARTS — real data, no dummy values
  // ═══════════════════════════════════════════════════════════

  Widget _buildActivityCharts(bool isDark) {
    final totalDeals = _dealsAccepted + _dealsPending + _dealsRejected;
    final axisColor = isDark ? Colors.white54 : Colors.grey[500]!;

    // Day labels based on language
    List<String> dayLabels;
    if (isUrdu) {
      dayLabels = ['پیر', 'منگل', 'بدھ', 'جمعرات', 'جمعہ', 'ہفتہ', 'اتوار'];
    } else if (isRoman) {
      dayLabels = ['Pir', 'Mangal', 'Budh', 'Jumerat', 'Juma', 'Hafta', 'Itwar'];
    } else {
      dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    }

    final maxY = (_weekActivity.isEmpty
        ? 1
        : _weekActivity.reduce((a, b) => a > b ? a : b) + 1)
        .toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Donut + Legend ─────────────────────────────────
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Donut chart
            SizedBox(
              width: 130,
              height: 130,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      pieTouchData: PieTouchData(
                        touchCallback: (event, response) {
                          setState(() {
                            _touchedDonutIndex =
                                response?.touchedSection?.touchedSectionIndex;
                          });
                        },
                      ),
                      sectionsSpace: 2,
                      centerSpaceRadius: 38,
                      sections: [
                        _donutSlice(_dealsAccepted.toDouble(), _green, 0, _touchedDonutIndex),
                        _donutSlice(_dealsPending.toDouble(), _amber, 1, _touchedDonutIndex),
                        _donutSlice(_dealsRejected.toDouble(), _red, 2, _touchedDonutIndex),
                      ],
                    ),
                  ),
                  // Center text
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$totalDeals',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                          height: 1.1,
                        ),
                      ),
                      Text(
                        _t('deals', 'سودے', 'saude'),
                        style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),

            // Legend
            Expanded(
              child: Column(
                crossAxisAlignment: isUrdu
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  _legendRow(
                      _green, _t('Accepted', 'منظور', 'Manzoor'), _dealsAccepted, isDark),
                  const SizedBox(height: 10),
                  _legendRow(
                      _amber, _t('Pending', 'زیر التواء', 'Zaer Iltawa'), _dealsPending, isDark),
                  const SizedBox(height: 10),
                  _legendRow(
                      _red, _t('Rejected', 'مسترد', 'Mustard'), _dealsRejected, isDark),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 22),

        // ── Section label ──────────────────────────────────
        Row(
          children: [
            Container(
              width: 3,
              height: 16,
              decoration: BoxDecoration(
                color: _orange,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _t('Last 7 Days Activity', 'گزشتہ 7 دن کی سرگرمی', 'Guzishta 7 Din ki Sargarmi'),
              style: _ts(
                size: 13,
                weight: FontWeight.w600,
                color: isDark ? Colors.white : const Color(0xFF1A1A1A),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // ── 7-day Bar Chart ────────────────────────────────
        SizedBox(
          height: 130,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: maxY,
              barTouchData: BarTouchData(
                enabled: true,
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, gi, rod, ri) => BarTooltipItem(
                    rod.toY.toInt().toString(),
                    const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ),
              titlesData: FlTitlesData(
                show: true,
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    getTitlesWidget: (value, _) {
                      final i = value.toInt();
                      if (i < 0 || i >= 7) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          dayLabels[i],
                          style: TextStyle(
                            fontSize: isUrdu ? 10 : 10,
                            color: axisColor,
                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 24,
                    interval: 1,
                    getTitlesWidget: (v, _) => Text(
                      v.toInt().toString(),
                      style: TextStyle(fontSize: 9, color: axisColor),
                    ),
                  ),
                ),
                topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) =>
                    FlLine(color: Colors.grey.withOpacity(0.1), strokeWidth: 1),
              ),
              borderData: FlBorderData(show: false),
              barGroups: List.generate(7, (i) {
                final count = _weekActivity[i].toDouble();
                return BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: count,
                      color: count > 0 ? _orange : Colors.grey.withOpacity(0.18),
                      width: 20,
                      borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(6)),
                      backDrawRodData: BackgroundBarChartRodData(
                        show: true,
                        toY: maxY,
                        color: Colors.grey.withOpacity(0.05),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ],
    );
  }

  PieChartSectionData _donutSlice(
      double value, Color color, int index, int? touched) {
    final isTouched = index == touched;
    return PieChartSectionData(
      value: value <= 0 ? 0.001 : value,
      color: value <= 0 ? color.withOpacity(0.15) : color,
      radius: isTouched ? 36 : 28,
      showTitle: false,
    );
  }

  Widget _legendRow(Color color, String label, int count, bool isDark) {
    return Row(
      mainAxisAlignment: isUrdu ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: [
        if (!isUrdu) ...[
          Container(
            width: 10,
            height: 10,
            decoration:
            BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
          ),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            style: _ts(size: 12, color: isDark ? Colors.white70 : Colors.grey[700]!),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: color.withOpacity(0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '$count',
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700, color: color),
          ),
        ),
        if (isUrdu) ...[
          const SizedBox(width: 8),
          Container(
            width: 10,
            height: 10,
            decoration:
            BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
          ),
        ],
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════
  // STATS
  // ═══════════════════════════════════════════════════════════

  Widget _buildStatsRow(bool isDark) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            Icons.grass_rounded,
            _totalCrops.toString(),
            _t('Crops', 'فصلیں', 'Fasalein'),
            _green,
            isDark,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildStatCard(
            Icons.handshake_rounded,
            _activeDeals.toString(),
            _t('Deals', 'سودے', 'Saude'),
            _orange,
            isDark,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildStatCard(
            Icons.star_rounded,
            _totalReviews.toString(),
            _t('Reviews', 'جائزے', 'Reviews'),
            _amber,
            isDark,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
      IconData icon, String value, String label, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: isDark ? color.withOpacity(0.12) : color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2), width: 1),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(isDark ? 0.25 : 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : const Color(0xFF1A1A1A),
              height: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: _ts(size: 11, color: Colors.grey[500]!),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // SECTION WRAPPER
  // ═══════════════════════════════════════════════════════════

  Widget _buildSection({
    required IconData icon,
    required String title,
    required Widget child,
    required bool isDark,
    required Color cardBg,
  }) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _orange.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: _orange, size: 20),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: _ts(
                    size: 16,
                    weight: FontWeight.w700,
                    color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Divider(
              height: 1,
              thickness: 0.5,
              color: (isDark ? Colors.white : Colors.black).withOpacity(0.08),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: child,
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // SHIMMER PLACEHOLDERS
  // ═══════════════════════════════════════════════════════════

  Widget _buildShimmerRow(int count, double height) {
    return Row(
      children: List.generate(count, (i) => Expanded(
        child: Container(
          margin: EdgeInsets.only(right: i < count - 1 ? 10 : 0),
          height: height,
          decoration: BoxDecoration(
            color: Colors.grey.withOpacity(0.12),
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      )),
    );
  }

  Widget _buildShimmerBlock(double height) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // SETTINGS WIDGETS
  // ═══════════════════════════════════════════════════════════

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    Widget? trailing,
    String? subtitle,
    VoidCallback? onTap,
    required bool isDark,
  }) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: _orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: _orange),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: _ts(
                    size: 14,
                    weight: FontWeight.w500,
                    color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: _ts(
                      size: 11,
                      color: isDark ? Colors.white54 : Colors.grey[600],
                    ),
                  ),
                ],
              ],
            ),
          ),
          trailing ??
              (onTap != null
                  ? Icon(Icons.chevron_right_rounded,
                      color: isDark ? Colors.white38 : Colors.grey[400])
                  : const SizedBox.shrink()),
        ],
      ),
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: content,
      ),
    );
  }

  Widget _buildLangDropdown(bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _orange.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _orange.withOpacity(0.25)),
      ),
      child: DropdownButton<String>(
        value: _selectedLang,
        underline: const SizedBox(),
        icon: const Icon(Icons.expand_more_rounded, color: _orange, size: 18),
        dropdownColor: isDark ? _surfaceDark : Colors.white,
        isDense: true,
        style: TextStyle(
          fontSize: 13,
          color: isDark ? Colors.white : const Color(0xFF1A1A1A),
        ),
        items: const [
          DropdownMenuItem(value: 'en', child: Text('English 🇬🇧')),
          DropdownMenuItem(value: 'ur', child: Text('اردو 🇵🇰')),
          DropdownMenuItem(value: 'roman', child: Text('Roman Urdu')),
        ],
        onChanged: (v) {
          if (v != null) _changeLang(v);
        },
      ),
    );
  }

  Widget _buildDivider(bool isDark) => Divider(
    height: 1,
    thickness: 0.5,
    color: (isDark ? Colors.white : Colors.black).withOpacity(0.07),
  );

  Widget _buildAboutTile(IconData icon, String text, bool isDark) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: _orange.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: _orange),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            text,
            style: _ts(size: 13, color: isDark ? Colors.white70 : Colors.grey[700]!),
          ),
        ),
      ],
    );
  }

  Widget _buildLogoutButton() {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: _logoutWithConfirmation,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 54,
          decoration: BoxDecoration(
            color: _red,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: _red.withOpacity(0.35),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.logout_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Text(
                _t('Logout', 'لاگ آؤٹ', 'Logout'),
                style: _ts(size: 15, weight: FontWeight.w700, color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

