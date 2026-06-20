import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../utils/language_manager.dart';
import '../../services/firebase_bootstrap.dart';
import '../../services/firestore_sync_service.dart';
import '../../utils/backup_helper.dart';
import '../../utils/person_photo_helper.dart';
import '../../widgets/voice_text_field.dart';
import '../../main.dart';
import '../../utils/session_helper.dart';
import '../../utils/data_sync_notifier.dart';
import '../../db/database_instance.dart';
import '../../db/database.dart';
import 'package:drift/drift.dart' show Value;
import '../../utils/profile_pic_manager.dart';
import '../../widgets/language_menu_button.dart';

import '../shared/profile_qr_screen.dart';
import '../../widgets/worker_qr_sheet.dart';
import '../../utils/harvestmate_qr.dart';
import '../../utils/phone_session.dart';

class SettingsScreen extends StatefulWidget {
  final bool isTab;
  const SettingsScreen({super.key, this.isTab = false});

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
  String? _profilePicPath;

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
    languageNotifier.addListener(_onLanguageChange);
    dataSyncNotifier.addListener(_onDataSync);
  }

  void _onLanguageChange() {
    if (mounted) {
      setState(() {
        _selectedLang = languageNotifier.value;
      });
    }
  }

  void _onDataSync() {
    if (mounted) {
      _loadProfilePic();
      _loadData();
    }
  }

  @override
  void dispose() {
    languageNotifier.removeListener(_onLanguageChange);
    dataSyncNotifier.removeListener(_onDataSync);
    _nameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _selectedLang = prefs.getString('language') ?? 'en';
        _phone = prefs.getString('phone_canonical') ??
            prefs.getString('phone') ??
            '';
        _role = prefs.getString('role') ?? 'operator';
        _name = prefs.getString('name') ?? '';
        _address = prefs.getString('address') ?? '';
        _nameController.text = _name;
        _addressController.text = _address;
      });
    }
  }

  Future<void> _loadProfilePic() async {
    final prefs = await SharedPreferences.getInstance();
    final phone = prefs.getString('phone') ?? '';
    final role = prefs.getString('role') ?? 'operator';
    final path = await ProfilePicManager.loadPathForRole(role, phone);
    if (mounted) setState(() => _profilePicPath = path);
  }

  Future<void> _cloudSync() async {
    if (_phone.isEmpty) return;
    if (!FirebaseBootstrap.isReady) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _t(
              'Firebase not ready',
              'Firebase تیار نہیں',
              'Firebase ready nahi',
            ),
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final isDemo = await PhoneSession.isDemoSession();
    if (isDemo) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _t(
                'Cloud Sync is not supported in Demo Mode. Please sign in with a real phone number.',
                'ڈیمو موڈ میں کلاؤڈ سنک کی سہولت دستیاب نہیں ہے۔ براہ کرم اصل فون نمبر سے لاگ ان کریں۔',
                'Demo Mode mein Cloud Sync support nahi hai. Please real phone number se log in karein.',
              ),
              style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
            ),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    try {
      final msg = await FirestoreSyncService.syncOperator(_phone);
      dataSyncNotifier.notifyDataChanged(screenName: 'SettingsScreen');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _t(
                'Sync failed: check internet connection.',
                'مطابقت پذیری ناکام: انٹرنیٹ کنکشن چیک کریں۔',
                'Sync fail ho gaya: internet check karein.',
              ),
              style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _importBackup() async {
    if (_phone.isEmpty) return;
    try {
      final msg = await BackupHelper.restoreFromDocuments(context, _phone);
      if (mounted && msg != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _exportBackup() async {
    if (_phone.isEmpty) return;
    try {
      await BackupHelper.shareBackup(_phone);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _t('Backup ready to share', 'بیک اپ تیار', 'Backup tayyar'),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  String _t(String en, String ur, String roman) {
    if (_selectedLang == 'ur') return ur;
    if (_selectedLang == 'roman') return roman;
    return en;
  }

  bool get isUrdu => _selectedLang == 'ur';
  bool get isRoman => _selectedLang == 'roman';

  Future<void> _changeLanguage(String lang) async {
    if (_selectedLang == lang) return;

    languageNotifier.value = lang;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', lang);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            lang == 'ur'
                ? '✅ زبان تبدیل ہو گئی! اردو'
                : lang == 'roman'
                ? '✅ زبان تبدیل ہو گئی! رومن اردو'
                : '✅ Language changed to English!',
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
          ),
          backgroundColor: Theme.of(context).colorScheme.primary,
          duration: const Duration(seconds: 1),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _pickProfilePic() async {
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(
            _t('Select Source', 'ماخذ منتخب کریں', 'Source Choose Karein'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
          ),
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
        );
      },
    );
    if (source != null) {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 70,
      );
      if (picked != null) {
        final prefs = await SharedPreferences.getInstance();
        final phone = prefs.getString('phone') ?? '';
        final role = prefs.getString('role') ?? 'operator';

        // Save via ProfilePicManager (writes both canonical and legacy keys)
        await ProfilePicManager.saveProfilePic(phone, picked.path, role: role);

        if (mounted) setState(() => _profilePicPath = picked.path);

        // Notify all screens about profile picture update
        dataSyncNotifier.notifyDataChanged(screenName: 'SettingsScreen');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                _t(
                  'Profile photo updated!',
                  'پروفائل تصویر اپ ڈیٹ!',
                  'Profile photo updated!',
                ),
                style: TextStyle(
                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                ),
              ),
              backgroundColor: Theme.of(context).colorScheme.primary,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  Future<void> _deleteProfilePic() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(
            _t('Remove Photo', 'تصویر ہٹائیں', 'Photo Hataein'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
          ),
          content: Text(
            _t(
              'Remove profile picture?',
              'پروفائل تصویر ہٹائیں؟',
              'Profile photo hataein?',
            ),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(_t('No', 'نہیں', 'No')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                _t('Yes', 'ہاں', 'Yes'),
                style: const TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
    if (confirm == true) {
      final prefs = await SharedPreferences.getInstance();
      final phone = prefs.getString('phone') ?? '';
      final role = prefs.getString('role') ?? 'operator';

      // Delete via ProfilePicManager (removes both canonical and legacy keys)
      await ProfilePicManager.deleteProfilePic(phone, role: role);

      if (mounted) setState(() => _profilePicPath = null);

      // Notify all screens about profile picture update
      dataSyncNotifier.notifyDataChanged(screenName: 'SettingsScreen');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _t('Photo removed', 'تصویر ہٹا دی', 'Photo hata di'),
              style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
            ),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _onProfilePicTap() {
    if (_profilePicPath != null) {
      showDialog(
        context: context,
        builder: (context) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          return AlertDialog(
            backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Text(
              _t('Profile Photo', 'پروفائل تصویر', 'Profile Photo'),
              style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.fullscreen_rounded),
                  title: Text(_t('View Photo', 'تصویر دیکھیں', 'Photo Dekhein')),
                  onTap: () {
                    Navigator.pop(context);
                    PersonPhotoHelper.showFullScreen(context, _profilePicPath!);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_rounded),
                  title: Text(_t('Change Photo', 'تصویر تبدیل کریں', 'Photo Tabdeel Karein')),
                  onTap: () {
                    Navigator.pop(context);
                    _pickProfilePic();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                  title: Text(
                    _t('Remove Photo', 'تصویر ہٹائیں', 'Photo Hataein'),
                    style: const TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _deleteProfilePic();
                  },
                ),
              ],
            ),
          );
        },
      );
    } else {
      _pickProfilePic();
    }
  }

  Future<void> _saveName() async {
    if (_nameController.text.trim().isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _t(
                'Name cannot be empty',
                'نام خالی نہیں ہو سکتا',
                'Naam khali nahi ho sakta',
              ),
              style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    setState(() => _isSavingName = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final newName = _nameController.text.trim();
      final phone = prefs.getString('phone') ?? '';
      final role = prefs.getString('role') ?? 'operator';

      // Save name in SharedPreferences
      await prefs.setString('name', newName);
      await prefs.setString('name_$_phone', newName);
      _name = newName;

      // Also update name in database for all deals
      if (role == 'operator') {
        final allDeals = await appDatabase.getAllDeals();
        for (final deal in allDeals.where((d) => d.operatorPhone == phone)) {
          String updatedNotes = deal.notes;
          final nameRegex = RegExp(r'Operator: (.+?)(?:\n|$)');
          final match = nameRegex.firstMatch(deal.notes);
          if (match != null) {
            updatedNotes = deal.notes.replaceFirst(
              match.group(0)!,
              'Operator: $newName\n',
            );
          } else {
            updatedNotes = '${deal.notes}\nOperator: $newName';
          }

          await appDatabase.updateDeal(
            DealsCompanion(
              id: Value(deal.id),
              operatorPhone: Value(deal.operatorPhone),
              farmerPhone: Value(deal.farmerPhone),
              fasalInfoId: Value(deal.fasalInfoId),
              status: Value(deal.status),
              notes: Value(updatedNotes),
              cropType: Value(deal.cropType),
              acres: Value(deal.acres),
              location: Value(deal.location),
              readyPercent: Value(deal.readyPercent),
              offerPrice: Value(deal.offerPrice),
              farmerName: Value(deal.farmerName),
              message: Value(deal.message),
              createdAt: Value(deal.createdAt),
            ),
          );
        }
      }

      if (mounted) setState(() => _isEditingName = false);

      // Notify all screens about name update
      dataSyncNotifier.notifyDataChanged(screenName: 'SettingsScreen');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _t('Name updated!', 'نام اپ ڈیٹ!', 'Name updated!'),
              style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
            ),
            backgroundColor: Theme.of(context).colorScheme.primary,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingName = false);
    }
  }

  Future<void> _saveAddress() async {
    setState(() => _isSavingAddress = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('address', _addressController.text.trim());
      await prefs.setString('address_$_phone', _addressController.text.trim());
      _address = _addressController.text.trim();
      if (mounted) setState(() => _isEditingAddress = false);

      // Notify all screens about address update
      dataSyncNotifier.notifyDataChanged(screenName: 'SettingsScreen');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _t('Address updated!', 'پتہ اپ ڈیٹ!', 'Address updated!'),
              style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
            ),
            backgroundColor: Theme.of(context).colorScheme.primary,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingAddress = false);
    }
  }

  Future<void> _logout() async {
    await SessionHelper.confirmLogout(
      context,
      title: _t('Logout', 'لاگ آؤٹ', 'Logout'),
      message: _t(
        'Are you sure you want to logout?',
        'کیا آپ واقعی لاگ آؤٹ کرنا چاہتے ہیں؟',
        'Kya aap logout karna chahte hain?',
      ),
      confirmLabel: _t('Logout', 'لاگ آؤٹ', 'Logout'),
      cancelLabel: _t('Cancel', 'منسوخ', 'Cancel'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = _role == 'operator' ? const Color(0xFF2E7D32) : const Color(0xFFF57C00);

    return Directionality(
      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: isDark
            ? const Color(0xFF121212)
            : const Color(0xFFF8F9FA),
        appBar: widget.isTab ? null : AppBar(
          actions: const [LanguageMenuButton()],
          title: Text(
            _t('Settings', 'ترتیبات', 'Settings'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
          ),
          centerTitle: true,
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: Colors.white,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Profile Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(13),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  border: Border.all(
                    color: isDark
                        ? Colors.grey.withAlpha(51)
                        : Colors.grey.withAlpha(102),
                    width: 1,
                  ),
                ),
                child: Column(
                  children: [
                    // Profile Picture
                    GestureDetector(
                      onTap: _onProfilePicTap,
                      onLongPress: _profilePicPath != null
                          ? _deleteProfilePic
                          : null,
                      child: Stack(
                        children: [
                          Container(
                            width: 85,
                            height: 85,
                            decoration: BoxDecoration(
                              color: primary.withAlpha(25),
                              shape: BoxShape.circle,
                              border: Border.all(color: primary, width: 2),
                              boxShadow: [
                                BoxShadow(
                                  color: primary.withAlpha(51),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: _profilePicPath != null
                                  ? (_profilePicPath!.startsWith('http')
                                      ? Image.network(_profilePicPath!, fit: BoxFit.cover)
                                      : Image.file(File(_profilePicPath!), fit: BoxFit.cover))
                                  : Icon(
                                      Icons.person_rounded,
                                      size: 45,
                                      color: primary,
                                    ),
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF2A2A2A)
                                    : Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(color: primary, width: 1.5),
                              ),
                              child: Icon(
                                Icons.camera_alt_rounded,
                                size: 14,
                                color: primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: primary.withAlpha(25),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _role == 'operator'
                            ? _t('Operator', 'آپریٹر', 'Operator')
                            : _t('Farmer', 'کسان', 'Kisan'),
                        style: TextStyle(
                          fontSize: 12,
                          color: primary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Name Row
                    _buildInfoRow(
                      icon: Icons.person_rounded,
                      label: _t('Name', 'نام', 'Naam'),
                      value: _name,
                      isEditing: _isEditingName,
                      controller: _nameController,
                      isSaving: _isSavingName,
                      onEdit: () => setState(() => _isEditingName = true),
                      onSave: _saveName,
                      onCancel: () => setState(() {
                        _isEditingName = false;
                        _nameController.text = _name;
                      }),
                      isDark: isDark,
                      primary: primary,
                    ),
                    const SizedBox(height: 16),

                    // Phone Row (Read Only)
                    _buildReadOnlyRow(
                      icon: Icons.phone_rounded,
                      label: _t('Phone', 'فون', 'Phone'),
                      value: '+92 $_phone',
                      isDark: isDark,
                      primary: primary,
                    ),
                    const SizedBox(height: 16),

                    // Address Row
                    _buildInfoRow(
                      icon: Icons.location_on_rounded,
                      label: _t('Address', 'پتہ', 'Pata'),
                      value: _address,
                      isEditing: _isEditingAddress,
                      controller: _addressController,
                      isSaving: _isSavingAddress,
                      onEdit: () => setState(() => _isEditingAddress = true),
                      onSave: _saveAddress,
                      onCancel: () => setState(() {
                        _isEditingAddress = false;
                        _addressController.text = _address;
                      }),
                      isDark: isDark,
                      primary: primary,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              if (_role == 'farmer') ...[
                _sectionHeader(
                  Icons.qr_code_2_rounded,
                  _t('My Farmer QR', 'میرا کسان QR', 'Mera Kisan QR'),
                  isDark,
                  primary,
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark
                          ? Colors.grey.withAlpha(51)
                          : Colors.grey.withAlpha(102),
                    ),
                  ),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: primary.withAlpha(25),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.qr_code_2_rounded, color: primary),
                    ),
                    title: Text(
                      _t('Show QR Card', 'QR کارڈ دکھائیں', 'QR Card Dikhayein'),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    subtitle: Text(
                      _t('Share with operators', 'آپریٹرز کے ساتھ شیئر کریں', 'Operators se share karein'),
                      style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      showFarmerQrSheet(
                        context: context,
                        farmerPhone: _phone,
                        farmerName: _name,
                        profilePhotoPath: _profilePicPath,
                        onEditCard: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ProfileQrScreen(
                                role: ProfileQrRole.farmer,
                                phone: _phone,
                                name: _name,
                                profilePic: _profilePicPath != null &&
                                        !_profilePicPath!.startsWith('http')
                                    ? File(_profilePicPath!)
                                    : null,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Language Section
              _sectionHeader(
                Icons.language_rounded,
                _t('Language', 'زبان', 'Zabaan'),
                isDark,
                primary,
              ),
              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(13),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  border: Border.all(
                    color: isDark
                        ? Colors.grey.withAlpha(51)
                        : Colors.grey.withAlpha(102),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _langCard(
                        title: 'English',
                        code: 'en',
                        icon: Icons.language_rounded,
                        isSelected: _selectedLang == 'en',
                        primary: primary,
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _langCard(
                        title: 'اردو',
                        code: 'ur',
                        icon: Icons.translate_rounded,
                        isSelected: _selectedLang == 'ur',
                        primary: primary,
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _langCard(
                        title: 'Roman',
                        code: 'roman',
                        icon: Icons.text_fields_rounded,
                        isSelected: _selectedLang == 'roman',
                        primary: primary,
                        isDark: isDark,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Theme Section
              _sectionHeader(
                Icons.brightness_6_rounded,
                _t('Theme', 'تھیم', 'Theme'),
                isDark,
                primary,
              ),
              const SizedBox(height: 12),

              ValueListenableBuilder<ThemeMode>(
                valueListenable: themeNotifier,
                builder: (context, themeMode, _) {
                  final isDarkMode = themeMode == ThemeMode.dark;
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(13),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                      border: Border.all(
                        color: isDark
                            ? Colors.grey.withAlpha(51)
                            : Colors.grey.withAlpha(102),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: primary.withAlpha(25),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            isDarkMode
                                ? Icons.wb_sunny_rounded
                                : Icons.nightlight_rounded,
                            color: primary,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isDarkMode
                                    ? _t(
                                        'Switch to Light',
                                        'روشن تھیم',
                                        'Light Theme',
                                      )
                                    : _t(
                                        'Switch to Dark',
                                        'تاریک تھیم',
                                        'Dark Theme',
                                      ),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? Colors.white
                                      : const Color(0xFF1A1A1A),
                                  fontFamily: isUrdu
                                      ? 'NotoNastaliqUrdu'
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isDarkMode
                                    ? _t(
                                        'Currently Dark Mode',
                                        'ابھی تاریک موڈ',
                                        'Abhi Dark Mode',
                                      )
                                    : _t(
                                        'Currently Light Mode',
                                        'ابھی روشن موڈ',
                                        'Abhi Light Mode',
                                      ),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: isDarkMode,
                          onChanged: (_) => toggleTheme(),
                          activeThumbColor: primary,
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 20),

              // Backup
              if (_role == 'operator' && _phone.isNotEmpty) ...[
                _sectionHeader(
                  Icons.backup_rounded,
                  _t('Backup', 'بیک اپ', 'Backup'),
                  isDark,
                  primary,
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark
                          ? Colors.grey.withAlpha(51)
                          : Colors.grey.withAlpha(102),
                    ),
                  ),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: primary.withAlpha(25),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.file_upload_outlined, color: primary),
                    ),
                    title: Text(
                      _t('Export Data', 'ڈیٹا برآمد', 'Data Export'),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    subtitle: Text(
                      _t(
                        'Share JSON backup via WhatsApp or email',
                        'واٹس ایپ یا ای میل سے بیک اپ',
                        'WhatsApp ya email se backup',
                      ),
                      style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _exportBackup,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark
                          ? Colors.grey.withAlpha(51)
                          : Colors.grey.withAlpha(102),
                    ),
                  ),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: primary.withAlpha(25),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.file_download_outlined, color: primary),
                    ),
                    title: Text(
                      _t('Restore Data', 'ڈیٹا بحال', 'Data Restore'),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    subtitle: Text(
                      _t(
                        'Merge a backup file from this device',
                        'اس فون کی بیک اپ فائل',
                        'Is phone ki backup file',
                      ),
                      style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _importBackup,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark
                          ? Colors.grey.withAlpha(51)
                          : Colors.grey.withAlpha(102),
                    ),
                  ),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0288D1).withAlpha(25),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.cloud_sync_rounded,
                        color: Color(0xFF0288D1),
                      ),
                    ),
                    title: Text(
                      _t('Cloud Sync', 'کلاؤڈ سنک', 'Cloud Sync'),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    subtitle: Text(
                      _t(
                        'Upload & download operator data',
                        'ڈیٹا اپ لوڈ/ڈاؤن لوڈ',
                        'Data upload/download',
                      ),
                      style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _cloudSync,
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // About Section
              _sectionHeader(
                Icons.info_outline_rounded,
                _t('About', 'معلومات', 'About'),
                isDark,
                primary,
              ),
              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(13),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  border: Border.all(
                    color: isDark
                        ? Colors.grey.withAlpha(51)
                        : Colors.grey.withAlpha(102),
                    width: 1,
                  ),
                ),
                child: Column(
                  children: [
                    _aboutTile(
                      icon: Icons.agriculture_rounded,
                      title: 'HarvestMate',
                      subtitle: _t(
                        'Farm Management System',
                        'فارم مینجمنٹ سسٹم',
                        'Farm Management System',
                      ),
                      isDark: isDark,
                      primary: primary,
                    ),
                    const Divider(height: 20),
                    _aboutTile(
                      icon: Icons.code_rounded,
                      title: _t('Version', 'ورژن', 'Version'),
                      subtitle: '2.0.0',
                      isDark: isDark,
                      primary: primary,
                    ),
                    const Divider(height: 20),
                    _aboutTile(
                      icon: Icons.school_rounded,
                      title: _t('University', 'یونیورسٹی', 'University'),
                      subtitle: 'Riphah International University Sahiwal',
                      isDark: isDark,
                      primary: primary,
                    ),
                    const Divider(height: 20),
                    _aboutTile(
                      icon: Icons.people_rounded,
                      title: _t('Developed by', 'ڈویلپرز', 'Developed by'),
                      subtitle: 'Fatima Saleem & Maham Arshad',
                      isDark: isDark,
                      primary: primary,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Logout Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _logout,
                  icon: const Icon(Icons.logout_rounded),
                  label: Text(
                    _t('Logout', 'لاگ آؤٹ', 'Logout'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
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
    required IconData icon,
    required bool isSelected,
    required Color primary,
    required bool isDark,
  }) {
    return GestureDetector(
      onTap: () => _changeLanguage(code),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? primary
              : (isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5)),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? primary : Colors.grey.withAlpha(76),
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 26,
              color: isSelected
                  ? Colors.white
                  : (isDark ? Colors.grey[400] : Colors.grey[700]),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected
                    ? Colors.white
                    : (isDark ? Colors.grey[400] : Colors.grey[700]),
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
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: primary.withAlpha(25),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: VoiceTextField(
              controller: controller,
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white : Colors.black,
              ),
              textAlign: isUrdu ? TextAlign.right : TextAlign.left,
              decoration: InputDecoration(
                hintText: label,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                filled: true,
                fillColor: isDark
                    ? const Color(0xFF2A2A2A)
                    : const Color(0xFFF5F5F5),
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (isSaving)
            SizedBox(
              width: 30,
              height: 30,
              child: CircularProgressIndicator(strokeWidth: 2, color: primary),
            )
          else ...[
            IconButton(
              icon: Icon(Icons.check_circle, color: Colors.green, size: 24),
              onPressed: onSave,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            const SizedBox(width: 4),
            IconButton(
              icon: Icon(Icons.cancel, color: Colors.red, size: 24),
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
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: primary.withAlpha(25),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                ),
                Text(
                  value.isEmpty
                      ? _t('Tap to add', 'شامل کریں', 'Shamil karein')
                      : value,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.white : Colors.black,
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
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
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: primary.withAlpha(25),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 20, color: primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white : Colors.black,
                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(
    IconData icon,
    String title,
    bool isDark,
    Color primary,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: primary.withAlpha(25),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: primary, size: 20),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF1A1A1A),
            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
          ),
        ),
      ],
    );
  }

  Widget _aboutTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isDark,
    required Color primary,
  }) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: primary.withAlpha(25),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: primary, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
