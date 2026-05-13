import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../utils/language_manager.dart';
import '../../main.dart';
import '../login/role_selection_screen.dart';
import '../home/home_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // User Data
  String _selectedLang = 'en';
  String _phone = '';
  String _role = '';
  String _name = '';
  String _address = '';
  File? _profilePic;

  // Edit States
  bool _isEditingName = false;
  bool _isEditingAddress = false;
  bool _isSavingName = false;
  bool _isSavingAddress = false;

  // Controllers
  late TextEditingController _nameController;
  late TextEditingController _addressController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _addressController = TextEditingController();
    _loadData();
    _loadProfilePic();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _selectedLang = prefs.getString('language') ?? 'en';
      _phone = prefs.getString('phone') ?? '';
      _role = prefs.getString('role') ?? 'operator';
      _name = prefs.getString('name') ?? '';
      _address = prefs.getString('address') ?? '';
      _nameController.text = _name;
      _addressController.text = _address;
    });
  }

  Future<void> _loadProfilePic() async {
    final prefs = await SharedPreferences.getInstance();
    final picPath = prefs.getString('profile_pic');
    if (picPath != null && File(picPath).existsSync()) {
      if (mounted) setState(() => _profilePic = File(picPath));
    }
  }

  String _t(String en, String ur, String roman) {
    if (_selectedLang == 'ur') return ur;
    if (_selectedLang == 'roman_ur') return roman;
    return en;
  }

  bool get isUrdu => _selectedLang == 'ur';

  Future<void> _changeLanguage(String lang) async {
    if (_selectedLang == lang) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', lang);
    setState(() => _selectedLang = lang);
    languageNotifier.value = lang;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          lang == 'ur' ? '✅ زبان تبدیل ہو گئی! اردو' :
          lang == 'roman_ur' ? '✅ Language changed to Roman Urdu!' :
          '✅ Language changed to English!',
        ),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 1),
      ),
    );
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_t('✅ Profile photo updated!', '✅ تصویر اپ ڈیٹ!', '✅ Photo updated!')),
            backgroundColor: Colors.green,
          ),
        );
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_t('Photo removed', 'تصویر ہٹا دی', 'Photo hata di')),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  Future<void> _saveName() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_t('Name cannot be empty', 'نام خالی نہیں ہو سکتا', 'Naam khali nahi ho sakta')), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isSavingName = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('name', _nameController.text.trim());
      _name = _nameController.text.trim();
      setState(() => _isEditingName = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_t('✅ Name updated!', '✅ نام اپ ڈیٹ!', '✅ Name updated!')), backgroundColor: Colors.green),
      );
    } finally {
      setState(() => _isSavingName = false);
    }
  }

  Future<void> _saveAddress() async {
    setState(() => _isSavingAddress = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('address', _addressController.text.trim());
      _address = _addressController.text.trim();
      setState(() => _isEditingAddress = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_t('✅ Address updated!', '✅ پتہ اپ ڈیٹ!', '✅ Address updated!')), backgroundColor: Colors.green),
      );
    } finally {
      setState(() => _isSavingAddress = false);
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              Icon(Icons.logout_rounded, color: Colors.red, size: 28),
              const SizedBox(width: 10),
              Text(_t('Logout', 'لاگ آؤٹ', 'Logout'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
            ],
          ),
          content: Text(
            _t('Are you sure you want to logout?', 'کیا آپ واقعی لاگ آؤٹ کرنا چاہتے ہیں؟', 'Kya aap logout karna chahte hain?'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_t('Cancel', 'منسوخ', 'Cancel'))),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: Text(_t('Logout', 'لاگ آؤٹ', 'Logout')),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('phone');
      await prefs.remove('role');
      await prefs.remove('name');
      await prefs.remove('address');
      await prefs.remove('language');
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
              (_) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final green = const Color(0xFF2E7D32);

    return Directionality(
      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _t('Settings', 'ترتیبات', 'Settings'),
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
          ),
          centerTitle: true,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.home_rounded),
            onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false),
            tooltip: _t('Home', 'ہوم', 'Home'),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const SizedBox(height: 8),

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
                  boxShadow: [BoxShadow(color: green.withValues(alpha: 0.3), blurRadius: 15, offset: const Offset(0, 5))],
                ),
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _pickProfilePic,
                      onLongPress: _profilePic != null ? _deleteProfilePic : null,
                      child: Stack(
                        children: [
                          Container(
                            width: 80, height: 80,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: ClipOval(
                              child: _profilePic != null
                                  ? Image.file(_profilePic!, fit: BoxFit.cover)
                                  : Icon(Icons.person_rounded, size: 45, color: Colors.white),
                            ),
                          ),
                          Positioned(
                            bottom: 0, right: 0,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: green, width: 1.5)),
                              child: Icon(Icons.camera_alt_rounded, size: 14, color: green),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20)),
                      child: Text(
                        _role == 'operator' ? _t('Operator', 'آپریٹر', 'Operator') : _t('Farmer', 'کسان', 'Kisan'),
                        style: const TextStyle(fontSize: 11, color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      icon: Icons.person_rounded,
                      label: _t('Name', 'نام', 'Naam'),
                      value: _name,
                      isEditing: _isEditingName,
                      controller: _nameController,
                      isSaving: _isSavingName,
                      onEdit: () => setState(() => _isEditingName = true),
                      onSave: _saveName,
                      onCancel: () => setState(() { _isEditingName = false; _nameController.text = _name; }),
                      isDark: isDark,
                      primary: green,
                    ),
                    const SizedBox(height: 12),
                    _buildReadOnlyRow(
                      icon: Icons.phone_rounded,
                      label: _t('Phone', 'فون', 'Phone'),
                      value: '+92 $_phone',
                      isDark: isDark,
                      primary: green,
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      icon: Icons.location_on_rounded,
                      label: _t('Address', 'پتہ', 'Pata'),
                      value: _address,
                      isEditing: _isEditingAddress,
                      controller: _addressController,
                      isSaving: _isSavingAddress,
                      onEdit: () => setState(() => _isEditingAddress = true),
                      onSave: _saveAddress,
                      onCancel: () => setState(() { _isEditingAddress = false; _addressController.text = _address; }),
                      isDark: isDark,
                      primary: green,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Language Section
              _sectionHeader(Icons.language_rounded, _t('Language', 'زبان', 'Zabaan'), isDark, green),
              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: _cardDecoration(isDark),
                child: Row(
                  children: [
                    Expanded(
                      child: _langCard(
                        title: 'English',
                        code: 'en',
                        flag: '🇬🇧',
                        isSelected: _selectedLang == 'en',
                        primary: green,
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _langCard(
                        title: 'اردو',
                        code: 'ur',
                        flag: '🇵🇰',
                        isSelected: _selectedLang == 'ur',
                        primary: green,
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _langCard(
                        title: 'Roman',
                        code: 'roman_ur',
                        flag: '📝',
                        isSelected: _selectedLang == 'roman_ur',
                        primary: green,
                        isDark: isDark,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Theme Section
              _sectionHeader(Icons.brightness_6_rounded, _t('Theme', 'تھیم', 'Theme'), isDark, green),
              const SizedBox(height: 12),

              ValueListenableBuilder<ThemeMode>(
                valueListenable: themeNotifier,
                builder: (context, themeMode, _) {
                  final isDarkMode = themeMode == ThemeMode.dark;
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: _cardDecoration(isDark),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: green.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
                          child: Icon(isDarkMode ? Icons.wb_sunny_rounded : Icons.nightlight_rounded, color: green, size: 24),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isDarkMode ? _t('Switch to Light', 'روشن تھیم', 'Light Theme') : _t('Switch to Dark', 'تاریک تھیم', 'Dark Theme'),
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: isDark ? Colors.white : const Color(0xFF1A1A1A), fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isDarkMode ? _t('Currently Dark Mode', 'ابھی تاریک موڈ', 'Abhi Dark Mode') : _t('Currently Light Mode', 'ابھی روشن موڈ', 'Abhi Light Mode'),
                                style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: isDarkMode,
                          onChanged: (_) => toggleTheme(),
                          activeColor: green,
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 20),

              // About Section
              _sectionHeader(Icons.info_outline_rounded, _t('About', 'معلومات', 'About'), isDark, green),
              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: _cardDecoration(isDark),
                child: Column(
                  children: [
                    _aboutTile(
                      icon: Icons.agriculture_rounded,
                      title: 'HarvestMate',
                      subtitle: _t('Farm Management System', 'فارم مینجمنٹ سسٹم', 'Farm Management System'),
                      isDark: isDark,
                      primary: green,
                    ),
                    const Divider(height: 20),
                    _aboutTile(
                      icon: Icons.code_rounded,
                      title: _t('Version', 'ورژن', 'Version'),
                      subtitle: '1.0.0',
                      isDark: isDark,
                      primary: green,
                    ),
                    const Divider(height: 20),
                    _aboutTile(
                      icon: Icons.school_rounded,
                      title: _t('University', 'یونیورسٹی', 'University'),
                      subtitle: 'Riphah International University Sahiwal',
                      isDark: isDark,
                      primary: green,
                    ),
                    const Divider(height: 20),
                    _aboutTile(
                      icon: Icons.people_rounded,
                      title: _t('Developed by', 'ڈویلپرز', 'Developed by'),
                      subtitle: 'Fatima Saleem & Maham Arshad',
                      isDark: isDark,
                      primary: green,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Logout Button
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: _logout,
                  icon: const Icon(Icons.logout_rounded),
                  label: Text(_t('Logout', 'لاگ آؤٹ', 'Logout'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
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
    );
  }

  Widget _langCard({
    required String title,
    required String code,
    required String flag,
    required bool isSelected,
    required Color primary,
    required bool isDark,
  }) {
    return GestureDetector(
      onTap: () => _changeLanguage(code),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(colors: [primary, primary.withValues(alpha: 0.8)])
              : null,
          color: isSelected ? null : (isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5)),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? primary : Colors.grey.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Text(flag, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? Colors.white : (isDark ? Colors.grey[400] : Colors.grey[700]),
                fontFamily: title == 'اردو' ? 'NotoNastaliqUrdu' : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    required bool isEditing,
    required TextEditingController controller,
    required bool isSaving,
    required VoidCallback onEdit,
    required VoidCallback onSave,
    required VoidCallback onCancel,
    required bool isDark,
    required Color primary,
  }) {
    if (isEditing) {
      return Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 16, color: primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              style: TextStyle(fontSize: 14, color: isDark ? Colors.white : Colors.black),
              decoration: InputDecoration(
                hintText: label,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (isSaving)
            const SizedBox(width: 30, height: 30, child: CircularProgressIndicator(strokeWidth: 2))
          else ...[
            IconButton(
              icon: Icon(Icons.check_circle, color: Colors.green, size: 22),
              onPressed: onSave,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            IconButton(
              icon: Icon(Icons.cancel, color: Colors.red, size: 22),
              onPressed: onCancel,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ],
      );
    }

    return GestureDetector(
      onTap: onEdit,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 16, color: primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                Text(value.isEmpty ? _t('Tap to add', 'شامل کریں', 'Shamil karein') : value,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black)),
              ],
            ),
          ),
          Icon(Icons.edit_rounded, size: 18, color: Colors.grey[400]),
        ],
      ),
    );
  }

  Widget _buildReadOnlyRow({
    required IconData icon,
    required String label,
    required String value,
    required bool isDark,
    required Color primary,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 16, color: primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[500])),
              Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(IconData icon, String title, bool isDark, Color primary) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(gradient: LinearGradient(colors: [primary, primary.withValues(alpha: 0.7)]), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
        const SizedBox(width: 12),
        Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1A1A1A), fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
      ],
    );
  }

  Widget _aboutTile({required IconData icon, required String title, required String subtitle, required bool isDark, required Color primary}) {
    return Row(
      children: [
        Container(width: 36, height: 36, decoration: BoxDecoration(color: primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: primary, size: 18)),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: isDark ? Colors.white : const Color(0xFF1A1A1A), fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
              const SizedBox(height: 2),
              Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey[500]), overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ],
    );
  }

  BoxDecoration _cardDecoration(bool isDark) {
    return BoxDecoration(
      color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      borderRadius: BorderRadius.circular(20),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 12, offset: const Offset(0, 4))],
      border: Border.all(color: isDark ? Colors.grey.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.2)),
    );
  }
}