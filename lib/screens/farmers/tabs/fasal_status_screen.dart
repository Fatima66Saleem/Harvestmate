import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'dart:async';
import 'dart:convert';
import '../../../widgets/voice_text_field.dart';
import '../../../utils/data_sync_notifier.dart';
import '../../../utils/profile_pic_manager.dart';
import '../../../utils/person_photo_helper.dart';
import '../../../db/database.dart';
import 'package:drift/drift.dart' show Value;
import '../../../db/database_instance.dart';
import '../../../widgets/language_menu_button.dart';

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

class FasalStatusScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final bool isRoman;
  final String farmerPhone;
  final String farmerName;
  final dynamic profilePic;

  const FasalStatusScreen({
    super.key,
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.isRoman,
    required this.farmerPhone,
    required this.farmerName,
    this.profilePic,
  });

  @override
  State<FasalStatusScreen> createState() => _FasalStatusScreenState();
}


class _FasalStatusScreenState extends State<FasalStatusScreen>
    with TickerProviderStateMixin {
  List<File> _cropImages = [];
  double _readyPercent = 50;
  String _cropType = '';
  bool _isCustom = false;
  late TabController _tabController;

  final _customCtrl = TextEditingController();
  final _acresCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  bool _isSaving = false;
  bool _isLoading = false;
  List<FasalInfoData> _myFasals = [];
  FasalInfoData? _editingFasal;
  FasalInfoData? _lastDeletedCrop;
  Timer? _undoTimer;
  String? _profilePicPath;
  String? get _widgetProfilePicPath {
    final pic = widget.profilePic;
    if (pic is File) return pic.path;
    if (pic is String) return pic;
    return null;
  }

  final Map<int, String?> _cropFarmerProfilePics = {};

  final FocusNode _nameFocus = FocusNode();
  final FocusNode _acresFocus = FocusNode();
  final FocusNode _locationFocus = FocusNode();
  final FocusNode _notesFocus = FocusNode();

  List<String> _getCropsList() {
    if (widget.isUrdu) {
      return ['گندم', 'چاول', 'کپاس', 'گنا', 'مکئی', 'سورج مکھی', 'دیگر'];
    } else if (widget.isRoman) {
      return [
        'Gandum',
        'Chawal',
        'Kapas',
        'Ganna',
        'Makai',
        'Suraj Mukhi',
        'Other',
      ];
    }
    return [
      'Wheat',
      'Rice',
      'Cotton',
      'Sugarcane',
      'Corn',
      'Sunflower',
      'Other',
    ];
  }

  String _getValidCropType() {
    final cropsList = _getCropsList();
    if (cropsList.contains(_cropType)) return _cropType;
    return cropsList[0];
  }

  void _updateCropTypeForLanguage() {
    final displayCrop = _getDisplayCrop(_getEnglishCrop(_cropType));
    final cropsList = _getCropsList();
    if (cropsList.contains(displayCrop)) {
      setState(() => _cropType = displayCrop);
    } else {
      setState(() => _cropType = cropsList[0]);
    }
  }

  String _getEnglishCrop(String displayCrop) {
    final Map<String, String> cropMap = {
      'گندم': 'Wheat',
      'چاول': 'Rice',
      'کپاس': 'Cotton',
      'گنا': 'Sugarcane',
      'مکئی': 'Corn',
      'سورج مکھی': 'Sunflower',
      'دیگر': 'Other',
      'Gandum': 'Wheat',
      'Chawal': 'Rice',
      'Kapas': 'Cotton',
      'Ganna': 'Sugarcane',
      'Makai': 'Corn',
      'Suraj Mukhi': 'Sunflower',
      'Other': 'Other',
    };
    return cropMap[displayCrop] ?? displayCrop;
  }

  String _getDisplayCrop(String englishCrop) {
    if (widget.isUrdu) {
      switch (englishCrop) {
        case 'Wheat':
          return 'گندم';
        case 'Rice':
          return 'چاول';
        case 'Cotton':
          return 'کپاس';
        case 'Sugarcane':
          return 'گنا';
        case 'Corn':
          return 'مکئی';
        case 'Sunflower':
          return 'سورج مکھی';
        default:
          return englishCrop;
      }
    } else if (widget.isRoman) {
      switch (englishCrop) {
        case 'Wheat':
          return 'Gandum';
        case 'Rice':
          return 'Chawal';
        case 'Cotton':
          return 'Kapas';
        case 'Sugarcane':
          return 'Ganna';
        case 'Corn':
          return 'Makai';
        case 'Sunflower':
          return 'Suraj Mukhi';
        default:
          return englishCrop;
      }
    }
    return englishCrop;
  }

  String _t(String en, String ur, String roman) {
    if (widget.isUrdu) return ur;
    if (widget.isRoman) return roman;
    return en;
  }

  Color _getReadyColor(double percent) {
    if (percent < 40) return const Color(0xFFCB3333);
    if (percent < 70) return Colors.orange;
    return const Color(0xFF2D7A45);
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (widget.isUrdu) {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} سال پہلے';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} مہینے پہلے';
      if (diff.inDays > 0) return '${diff.inDays} دن پہلے';
      if (diff.inHours > 0) return '${diff.inHours} گھنٹے پہلے';
      if (diff.inMinutes > 0) return '${diff.inMinutes} منٹ پہلے';
      return 'ابھی ابھی';
    } else if (widget.isRoman) {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} saal pehle';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} mahine pehle';
      if (diff.inDays > 0) return '${diff.inDays} din pehle';
      if (diff.inHours > 0) return '${diff.inHours} ghante pehle';
      if (diff.inMinutes > 0) return '${diff.inMinutes} minute pehle';
      return 'abhi abhi';
    } else {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()}y ago';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()}mo ago';
      if (diff.inDays > 0) return '${diff.inDays}d ago';
      if (diff.inHours > 0) return '${diff.inHours}h ago';
      if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
      return 'Just now';
    }
  }

  void _showSnackBar(String message, Color color, {int duration = 2}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
            fontSize: 14,
          ),
        ),
        backgroundColor: color,
        duration: Duration(seconds: duration),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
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
    final pic = await ProfilePicManager.loadPathForRole('farmer', widget.farmerPhone);
    if (mounted && pic != null) {
      setState(() => _profilePicPath = pic);
    } else if (_widgetProfilePicPath != null) {
      setState(() => _profilePicPath = _widgetProfilePicPath);
    }
  }

  Future<void> _loadFarmerProfilePicsForCrops() async {
    for (final crop in _myFasals) {
      final pic = await ProfilePicManager.loadPathForRole('farmer', crop.farmerPhone);
      if (pic != null) {
        _cropFarmerProfilePics[crop.id] = pic;
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _savePersonalInfo() async {
    if (_nameCtrl.text.trim().isEmpty) {
      _showSnackBar(
        _t('Name is required', 'نام ضروری ہے', 'Naam zaroori hai'),
        const Color(0xFFCB3333),
      );
      return;
    }
    setState(() => _isSaving = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('name', _nameCtrl.text.trim());
      await prefs.setString('address', _addressCtrl.text.trim());

      for (final crop in _myFasals) {
        await appDatabase.updateFasalInfo(
          FasalInfoCompanion(
            id: Value(crop.id),
            farmerPhone: Value(crop.farmerPhone),
            farmerName: Value(_nameCtrl.text.trim()),
            cropType: Value(crop.cropType),
            acres: Value(crop.acres),
            readyPercent: Value(crop.readyPercent),
            location: Value(crop.location),
            photoPath: Value(crop.photoPath),
            notes: Value(crop.notes),
            isAvailable: Value(crop.isAvailable),
            updatedAt: Value(crop.updatedAt),
          ),
        );
      }

      _showSnackBar(
        _t('Info saved!', 'معلومات محفوظ!', 'Info save!'),
        const Color(0xFF2D7A45),
      );
      dataSyncNotifier.notifyDataChanged(screenName: 'FasalStatusScreen');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickProfilePic() async {
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          _t('Select Source', 'ماخذ منتخب کریں', 'Source Choose Karein'),
          style: TextStyle(
            fontSize: 18,
            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(context, ImageSource.gallery),
            icon: const Icon(Icons.photo_library, size: 22),
            label: Text(
              _t('Gallery', 'گیلری', 'Gallery'),
              style: const TextStyle(fontSize: 16),
            ),
          ),
          TextButton.icon(
            onPressed: () => Navigator.pop(context, ImageSource.camera),
            icon: const Icon(Icons.camera_alt, size: 22),
            label: Text(
              _t('Camera', 'کیمرہ', 'Camera'),
              style: const TextStyle(fontSize: 16),
            ),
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
          setState(() => _profilePicPath = picked.path);
          dataSyncNotifier.notifyDataChanged(screenName: 'FasalStatusScreen');
        }
        _showSnackBar(
          _t('Profile updated!', 'تصویر اپ ڈیٹ!', 'Photo updated!'),
          const Color(0xFF2D7A45),
        );
      }
    }
  }

  Future<void> _deleteProfilePic() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          _t('Remove Photo', 'تصویر ہٹائیں', 'Photo Hataein'),
          style: TextStyle(
            fontSize: 18,
            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
          ),
        ),
        content: Text(
          _t(
            'Remove profile picture?',
            'پروفائل تصویر ہٹائیں؟',
            'Profile photo hataein?',
          ),
          style: TextStyle(
            fontSize: 16,
            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              _t('No', 'نہیں', 'No'),
              style: const TextStyle(fontSize: 15),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              _t('Yes', 'ہاں', 'Yes'),
              style: const TextStyle(color: Color(0xFFCB3333), fontSize: 15),
            ),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ProfilePicManager.deleteProfilePic(widget.farmerPhone);
      if (mounted) {
        setState(() => _profilePicPath = null);
        dataSyncNotifier.notifyDataChanged(screenName: 'FasalStatusScreen');
      }
      _showSnackBar(
        _t('Photo removed', 'تصویر ہٹا دی', 'Photo hata di'),
        Colors.orange,
      );
    }
  }

  Future<void> _loadFasals() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final data = await appDatabase.getFasalInfoByFarmer(widget.farmerPhone);
      if (mounted) {
        setState(() => _myFasals = data);
        await _loadFarmerProfilePicsForCrops();
      }
    } catch (e) {
      if (mounted) _showSnackBar('Error: $e', const Color(0xFFCB3333));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _onRefresh() async {
    await _loadFasals();
    await _loadProfilePic();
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
          _cropImages = paths
              .map((p) => File(p.toString()))
              .where((f) => f.existsSync())
              .toList();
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

    _tabController.animateTo(0);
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
    final List<XFile> pickedImages = await ImagePicker().pickMultiImage(
      imageQuality: 70,
      limit: 5 - _cropImages.length,
    );
    if (pickedImages.isNotEmpty) {
      setState(
        () => _cropImages.addAll(pickedImages.map((img) => File(img.path))),
      );
      _showSnackBar(
        '${_cropImages.length}/5 ${_t('photos selected', 'تصاویر منتخب', 'photos selected')}',
        const Color(0xFF2D7A45),
        duration: 1,
      );
    }
  }

  Future<void> _deleteFasalWithUndo(FasalInfoData fasal) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          _t('Delete Crop', 'فصل حذف کریں', 'Fasal Hatao'),
          style: TextStyle(
            fontSize: 18,
            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
          ),
        ),
        content: Text(
          _t('Are you sure?', 'کیا آپ یقین رکھتے ہیں؟', 'Kya aap sure hain?'),
          style: TextStyle(
            fontSize: 16,
            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              _t('Cancel', 'منسوخ', 'Cancel'),
              style: const TextStyle(fontSize: 15),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Colors.white,
            ),
            child: Text(
              _t('Delete', 'حذف', 'Delete'),
              style: const TextStyle(fontSize: 15),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        _lastDeletedCrop = fasal;
        await appDatabase.deleteFasalInfo(fasal.id);
        await _loadFasals();
        dataSyncNotifier.notifyDataChanged(screenName: 'FasalStatusScreen');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                _t('Crop deleted', 'فصل حذف ہو گئی', 'Fasal delete ho gayi'),
                style: TextStyle(
                  fontSize: 14,
                  fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                ),
              ),
              action: SnackBarAction(
                label: _t('UNDO', 'واپس', 'UNDO'),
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
          _showSnackBar(_t('Error', 'خرابی', 'Error'), const Color(0xFFCB3333));
        }
      }
    }
  }

  Future<void> _undoDeleteCrop() async {
    if (_lastDeletedCrop == null) return;
    try {
      await appDatabase.insertFasalInfo(
        FasalInfoCompanion(
          farmerPhone: Value(_lastDeletedCrop!.farmerPhone),
          farmerName: Value(_lastDeletedCrop!.farmerName),
          cropType: Value(_lastDeletedCrop!.cropType),
          acres: Value(_lastDeletedCrop!.acres),
          readyPercent: Value(_lastDeletedCrop!.readyPercent),
          location: Value(_lastDeletedCrop!.location),
          photoPath: Value(_lastDeletedCrop!.photoPath),
          notes: Value(_lastDeletedCrop!.notes),
          isAvailable: const Value(true),
        ),
      );
      await _loadFasals();
      dataSyncNotifier.notifyDataChanged(screenName: 'FasalStatusScreen');
      if (mounted) {
        _showSnackBar(
          _t('Crop restored!', 'فصل واپس آ گئی!', 'Fasal wapas aa gayi!'),
          const Color(0xFF2D7A45),
        );
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(_t('Error', 'خرابی', 'Error'), const Color(0xFFCB3333));
      }
    } finally {
      _lastDeletedCrop = null;
      _undoTimer?.cancel();
    }
  }

  void _showCropDetails(FasalInfoData fasal) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final displayCrop = _getDisplayCrop(fasal.cropType);
    final readyColor = _getReadyColor(fasal.readyPercent);
    final farmerProfilePic = _cropFarmerProfilePics[fasal.id];

    List<String> photoPaths = [];
    if (fasal.photoPath != null && fasal.photoPath!.isNotEmpty) {
      try {
        photoPaths = List<String>.from(jsonDecode(fasal.photoPath!));
      } catch (e) {
        photoPaths = [fasal.photoPath!];
      }
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => Directionality(
        textDirection: widget.isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: DraggableScrollableSheet(
          initialChildSize: 0.9,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) => Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                // Drag Indicator
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Container(
                    width: 50,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: scrollController,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Crop Name with Icon
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                const Color(0xFFE87722).withValues(alpha: 0.15),
                                const Color(0xFFE87722).withValues(alpha: 0.05),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFE87722).withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.grass_rounded, color: const Color(0xFFE87722), size: 28),
                              const SizedBox(width: 12),
                              Text(
                                displayCrop,
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFFE87722),
                                  fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Farmer Information Card
                        Container(
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF8F9FA),
                            borderRadius: BorderRadius.circular(20),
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
                              // Header
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE87722).withValues(alpha: 0.1),
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(20),
                                    topRight: Radius.circular(20),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.person_rounded, color: const Color(0xFFE87722), size: 22),
                                    const SizedBox(width: 10),
                                    Text(
                                      _t('Farmer Information', 'کسان کی معلومات', 'Kisan Ki Maloomat'),
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFFE87722),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Farmer Details
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  children: [
                                    // Profile Row
                                    Row(
                                      children: [
                                        PersonPhotoHelper.avatar(
                                          photoPath: farmerProfilePic,
                                          name: fasal.farmerName,
                                          color: const Color(0xFFE87722),
                                          size: 65,
                                          fontSize: 22,
                                        ),
                                        const SizedBox(width: 18),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                _t('Name', 'نام', 'Naam'),
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  color: Colors.grey[500],
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                              const SizedBox(height: 5),
                                              Text(
                                                fasal.farmerName,
                                                style: TextStyle(
                                                  fontSize: 17,
                                                  fontWeight: FontWeight.bold,
                                                  color: isDark ? Colors.white : Colors.black,
                                                  fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 18),
                                    Divider(color: Colors.grey.withValues(alpha: 0.2)),
                                    const SizedBox(height: 14),

                                    // Phone Number
                                    Container(
                                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                                      decoration: BoxDecoration(
                                        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFE87722).withValues(alpha: 0.1),
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Icon(Icons.phone_rounded, size: 20, color: const Color(0xFFE87722)),
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  _t('Phone Number', 'فون نمبر', 'Phone Number'),
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    color: Colors.grey[500],
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                                const SizedBox(height: 3),
                                                Directionality(
                                                  textDirection: TextDirection.ltr,
                                                  child: Text(
                                                    fasal.farmerPhone.getDisplayPhone(),
                                                    style: TextStyle(
                                                      fontSize: 15,
                                                      fontWeight: FontWeight.w600,
                                                      color: isDark ? Colors.white : Colors.black,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    if (_addressCtrl.text.isNotEmpty) ...[
                                      const SizedBox(height: 14),
                                      // Address
                                      Container(
                                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                                        decoration: BoxDecoration(
                                          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(10),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFE87722).withValues(alpha: 0.1),
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: Icon(Icons.location_on_rounded, size: 20, color: const Color(0xFFE87722)),
                                            ),
                                            const SizedBox(width: 14),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    _t('Address', 'پتہ', 'Pata'),
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      color: Colors.grey[500],
                                                      fontWeight: FontWeight.w500,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 3),
                                                  Text(
                                                    _addressCtrl.text,
                                                    style: TextStyle(
                                                      fontSize: 15,
                                                      fontWeight: FontWeight.w500,
                                                      color: isDark ? Colors.white : Colors.black,
                                                      fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Crop Photos Section
                        if (photoPaths.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF8F9FA),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.photo_library_rounded, color: const Color(0xFFE87722), size: 20),
                                    const SizedBox(width: 10),
                                    Text(
                                      _t('Crop Photos', 'فصل کی تصاویر', 'Fasal Ki Tasaveer'),
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: isDark ? Colors.white : Colors.black,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                SizedBox(
                                  height: 130,
                                  child: ListView.builder(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: photoPaths.length,
                                    itemBuilder: (context, index) => GestureDetector(
                                      onTap: () => PersonPhotoHelper.showFullScreen(context, photoPaths[index]),
                                      child: Container(
                                        margin: const EdgeInsets.only(right: 12),
                                        width: 130,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(14),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.1),
                                              blurRadius: 8,
                                            ),
                                          ],
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(14),
                                          child: PersonPhotoHelper.isRemoteUrl(photoPaths[index])
                                              ? Image.network(
                                                  photoPaths[index],
                                                  fit: BoxFit.cover,
                                                  loadingBuilder: (context, child, progress) =>
                                                      progress == null
                                                          ? child
                                                          : const Center(child: CircularProgressIndicator(color: Color(0xFFE87722))),
                                                  errorBuilder: (context, error, stackTrace) =>
                                                      const Icon(Icons.broken_image, size: 40, color: Colors.grey),
                                                )
                                              : Image.file(
                                                  File(photoPaths[index]),
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (context, error, stackTrace) =>
                                                      const Icon(Icons.broken_image, size: 40, color: Colors.grey),
                                                ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                        ],

                        // Crop Details Card
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF8F9FA),
                            borderRadius: BorderRadius.circular(20),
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
                              Row(
                                children: [
                                  Icon(Icons.agriculture_rounded, color: const Color(0xFFE87722), size: 22),
                                  const SizedBox(width: 10),
                                  Text(
                                    _t('Crop Details', 'فصل کی تفصیلات', 'Fasal Ki Tafseelat'),
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? Colors.white : Colors.black,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),

                              // Crop Info
                              _buildDetailCardImproved(
                                icon: Icons.crop_square_rounded,
                                label: _t('Total Area', 'کل رقبہ', 'Total Raqba'),
                                value: '${fasal.acres.toStringAsFixed(1)} ${_t('Acres', 'ایکڑ', 'Acres')}',
                                isDark: isDark,
                              ),
                              _buildDetailCardImproved(
                                icon: Icons.location_on_rounded,
                                label: _t('Crop Location', 'فصل کا مقام', 'Fasal Ka Muqam'),
                                value: fasal.location,
                                isDark: isDark,
                              ),
                              _buildDetailCardImproved(
                                icon: Icons.percent_rounded,
                                label: _t('Ready Percentage', 'تیاری کا تناسب', 'Tayari Ka Tanasub'),
                                value: '${fasal.readyPercent.toInt()}%',
                                isDark: isDark,
                                valueColor: readyColor,
                              ),
                              _buildDetailCardImproved(
                                icon: Icons.calendar_today_rounded,
                                label: _t('Last Updated', 'آخری اپ ڈیٹ', 'Aakhri Update'),
                                value: _formatDateTime(fasal.updatedAt),
                                isDark: isDark,
                              ),
                              if (fasal.notes.isNotEmpty)
                                _buildDetailCardImproved(
                                  icon: Icons.note_rounded,
                                  label: _t('Additional Notes', 'اضافی نوٹس', 'Izafi Notes'),
                                  value: fasal.notes,
                                  isDark: isDark,
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),

                        // Progress Bar
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: readyColor.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: readyColor.withValues(alpha: 0.25)),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    _t('Harvest Readiness', 'کٹائی کی تیاری', 'Katai Ki Tayari'),
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: isDark ? Colors.white : Colors.black,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: readyColor.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(25),
                                    ),
                                    child: Text(
                                      '${fasal.readyPercent.toInt()}%',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: readyColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: LinearProgressIndicator(
                                  value: fasal.readyPercent / 100,
                                  backgroundColor: Colors.grey.withValues(alpha: 0.2),
                                  valueColor: AlwaysStoppedAnimation<Color>(readyColor),
                                  minHeight: 10,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    _t('Just Planted', 'ابھی لگائی', 'Abhi Lagai'),
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey[500],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  Text(
                                    _t('Ready to Harvest', 'کٹائی کے لیے تیار', 'Katai Kay Liye Tayar'),
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey[500],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Action Buttons
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => Navigator.pop(context),
                                style: OutlinedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  side: BorderSide(color: Colors.grey.withValues(alpha: 0.5)),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.close_rounded, size: 20, color: Colors.grey[600]),
                                    const SizedBox(width: 10),
                                    Text(
                                      _t('Close', 'بند کریں', 'Band Karein'),
                                      style: TextStyle(fontSize: 16, color: Colors.grey[600], fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  Navigator.pop(context);
                                  _startEdit(fasal);
                                },
                                icon: const Icon(Icons.edit_rounded, size: 20),
                                label: Text(
                                  _t('Edit Crop', 'فصل ترمیم کریں', 'Fasal Tarmeem Karein'),
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Theme.of(context).colorScheme.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailCardImproved({
    required IconData icon,
    required String label,
    required String value,
    required bool isDark,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFE87722).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 22, color: const Color(0xFFE87722)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[500],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: valueColor ?? (isDark ? Colors.white : Colors.black),
                    fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      _showSnackBar(
        _t(
          'Save your name first',
          'پہلے نام محفوظ کریں',
          'Pehle naam save karein',
        ),
        const Color(0xFFCB3333),
      );
      return;
    }
    if (_acresCtrl.text.trim().isEmpty) {
      _showSnackBar(
        _t('Acres required', 'ایکڑ ضروری ہے', 'Acre zaroori hai'),
        const Color(0xFFCB3333),
      );
      return;
    }
    if (_locationCtrl.text.trim().isEmpty) {
      _showSnackBar(
        _t('Location required', 'مقام ضروری ہے', 'Muqam zaroori hai'),
        const Color(0xFFCB3333),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      String cropVal = _isCustom
          ? _customCtrl.text.trim()
          : _getEnglishCrop(_cropType);
      String? photoPathsJson = _cropImages.isNotEmpty
          ? jsonEncode(_cropImages.map((f) => f.path).toList())
          : (_editingFasal?.photoPath);
      final now = DateTime.now();

      if (_editingFasal != null) {
        await appDatabase.updateFasalInfo(
          FasalInfoCompanion(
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
            updatedAt: Value(now),
          ),
        );
        setState(() => _editingFasal = null);
        _showSnackBar(
          _t('Crop updated!', 'فصل اپ ڈیٹ!', 'Fasal update!'),
          const Color(0xFF2D7A45),
        );
      } else {
        await appDatabase.insertFasalInfo(
          FasalInfoCompanion(
            farmerPhone: Value(widget.farmerPhone),
            farmerName: Value(_nameCtrl.text.trim()),
            cropType: Value(cropVal),
            acres: Value(double.tryParse(_acresCtrl.text.trim()) ?? 0),
            readyPercent: Value(_readyPercent.clamp(0.0, 100.0)),
            location: Value(_locationCtrl.text.trim()),
            photoPath: Value(photoPathsJson),
            notes: Value(_notesCtrl.text.trim()),
            isAvailable: const Value(true),
            updatedAt: Value(now),
          ),
        );
        _showSnackBar(
          _t('Crop saved!', 'فصل محفوظ!', 'Fasal save!'),
          const Color(0xFF2D7A45),
        );
      }
      await _loadFasals();
      _cancelEdit();
      _tabController.animateTo(1);
      dataSyncNotifier.notifyDataChanged(screenName: 'FasalStatusScreen');
    } catch (e) {
      _showSnackBar('Error: $e', const Color(0xFFCB3333));
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Widget _getCropThumbnail(FasalInfoData fasal) {
    if (fasal.photoPath != null && fasal.photoPath!.isNotEmpty) {
      List<String> paths = [];
      try {
        paths = List<String>.from(jsonDecode(fasal.photoPath!));
      } catch (e) {
        paths = [fasal.photoPath!];
      }
      if (paths.isNotEmpty) {
        final path = paths.first;
        final isRemote = PersonPhotoHelper.isRemoteUrl(path);
        if (isRemote || File(path).existsSync()) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: isRemote
                ? Image.network(
                    path,
                    fit: BoxFit.cover,
                    width: 55,
                    height: 55,
                    errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.broken_image, size: 28, color: Colors.grey),
                  )
                : Image.file(
                    File(path),
                    fit: BoxFit.cover,
                    width: 55,
                    height: 55,
                    errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.broken_image, size: 28, color: Colors.grey),
                  ),
          );
        }
      }
    }
    return Icon(Icons.grass_rounded, color: const Color(0xFFE87722), size: 32);
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required bool isDark,
    bool isRequired = false,
    TextInputType keyboardType = TextInputType.text,
    TextInputAction textInputAction = TextInputAction.next,
    FocusNode? focusNode,
    VoidCallback? onSubmitted,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : Colors.grey[700],
                fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
              ),
            ),
            if (isRequired)
              const Text(
                ' *',
                style: TextStyle(color: Color(0xFFCB3333), fontSize: 16),
              ),
          ],
        ),
        const SizedBox(height: 10),
        VoiceTextField(
          controller: controller,
          focusNode: focusNode,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          onEditingComplete: onSubmitted,
          maxLines: maxLines,
          style: TextStyle(
            fontSize: 16,
            color: isDark ? Colors.white : Colors.black,
          ),
          textAlign: widget.isUrdu ? TextAlign.right : TextAlign.left,
          decoration: InputDecoration(
            hintText: label,
            hintStyle: TextStyle(fontSize: 14, color: Colors.grey[500]),
            prefixIcon: widget.isUrdu
                ? null
                : Icon(icon, size: 22, color: const Color(0xFFE87722)),
            suffixIcon: widget.isUrdu
                ? Icon(icon, size: 22, color: const Color(0xFFE87722))
                : null,
            filled: true,
            fillColor: isDark
                ? const Color(0xFF2A2A2A)
                : const Color(0xFFF5F5F5),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
        ),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    _cropType = _getCropsList()[0];
    _tabController = TabController(length: 2, vsync: this);
    _loadFasals();
    _loadPersonalInfo();
    _loadProfilePic();
  }

  @override
  void didUpdateWidget(covariant FasalStatusScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedLang != widget.selectedLang) {
      _updateCropTypeForLanguage();
      _loadFasals();
    }
    if (oldWidget.profilePic != widget.profilePic) {
      setState(() => _profilePicPath = _widgetProfilePicPath);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _customCtrl.dispose();
    _acresCtrl.dispose();
    _locationCtrl.dispose();
    _notesCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _nameFocus.dispose();
    _acresFocus.dispose();
    _locationFocus.dispose();
    _notesFocus.dispose();
    _undoTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cropsList = _getCropsList();
    final validCropType = _getValidCropType();

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          actions: const [LanguageMenuButton()],
          title: null,
          centerTitle: true,
          elevation: 0,
          backgroundColor: Colors.transparent,
          foregroundColor: const Color(0xFFE87722),
          toolbarHeight: 35,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(45),
            child: TabBar(
              controller: _tabController,
              indicatorColor: const Color(0xFFE87722),
              labelColor: const Color(0xFFE87722),
              unselectedLabelColor: Colors.grey,

              // Selected Tab ka Style (No zoom effect, size is fixed)
              labelStyle: TextStyle(
                fontSize: widget.isUrdu ? 14 : 16, // isUrdu ko widget.isUrdu se replace kiya
                fontWeight: FontWeight.bold,
                fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
              ),

              // Unselected Tab ka Style (Same size as selected)
              unselectedLabelStyle: TextStyle(
                fontSize: widget.isUrdu ? 14 : 16,
                fontWeight: FontWeight.bold,
                fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
              ),

              isScrollable: false, // Tabs ko center mein lane ke liye
              indicatorWeight: 3,
              indicatorPadding: EdgeInsets.zero,
              padding: EdgeInsets.zero,
              labelPadding: const EdgeInsets.symmetric(
                vertical: 8,
              ),
              tabs: [
                Tab(
                  text: _t('Add Crop', 'فصل شامل کریں', 'Fasal Shamil Karein'),
                ),
                Tab(
                  text: _t('My Crops', 'میری فصلیں', 'Meri Fasalein'),
                ),
              ],
            ),
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            // Tab 1: Add Crop
            RefreshIndicator(
              onRefresh: _onRefresh,
              color: const Color(0xFFE87722),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_editingFasal != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1976D2).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFF1976D2).withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.edit_rounded,
                              color: Color(0xFF1976D2),
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _t(
                                  'Editing mode - Save to update',
                                  'ترمیم موڈ - محفوظ کریں',
                                  'Edit mode - Save karein',
                                ),
                                style: const TextStyle(
                                  color: Color(0xFF1976D2),
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _cancelEdit,
                              child: Text(
                                _t('Cancel', 'منسوخ', 'Cancel'),
                                style: const TextStyle(
                                  color: Color(0xFFCB3333),
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Profile Card
                    Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          const SizedBox(height: 20),
                          Center(
                            child: Stack(
                              children: [
                                GestureDetector(
                                  onTap: _pickProfilePic,
                                  onLongPress: _profilePicPath != null
                                      ? _deleteProfilePic
                                      : null,
                                  child: PersonPhotoHelper.avatar(
                                    photoPath: _profilePicPath,
                                    name: _nameCtrl.text,
                                    color: const Color(0xFFE87722),
                                    size: 90,
                                    fontSize: 30,
                                  ),
                                ),
                                Positioned(
                                  bottom: 0,
                                  right: 5,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE87722),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt_rounded,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                if (_profilePicPath != null)
                                  Positioned(
                                    top: 0,
                                    right: 5,
                                    child: GestureDetector(
                                      onTap: _deleteProfilePic,
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFCB3333),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.close_rounded,
                                          size: 12,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              children: [
                                _buildTextField(
                                  controller: _nameCtrl,
                                  label: _t(
                                    'Full Name',
                                    'پورا نام',
                                    'Pura Naam',
                                  ),
                                  icon: Icons.person_rounded,
                                  isDark: isDark,
                                  isRequired: true,
                                  textInputAction: TextInputAction.next,
                                  focusNode: _nameFocus,
                                  onSubmitted: () => FocusScope.of(
                                    context,
                                  ).requestFocus(_acresFocus),
                                ),
                                const SizedBox(height: 14),
                                // Ye code Profile Card ke andar phone number display karne wali jagah pe lagayein
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.phone_rounded,
                                        size: 18,
                                        color: Colors.grey[500],
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        widget.farmerPhone.getDisplayPhone(),
                                        // Chahe Urdu ho ya Roman, number hamesha Left-to-Right (+92 333...) hi show hoga
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: Colors.grey[600],
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                _buildTextField(
                                  controller: _addressCtrl,
                                  label: _t('Address', 'پتہ', 'Pata'),
                                  icon: Icons.location_on_rounded,
                                  isDark: isDark,
                                  textInputAction: TextInputAction.done,
                                  onSubmitted: () =>
                                      FocusScope.of(context).unfocus(),
                                ),
                                const SizedBox(height: 18),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    onPressed: _savePersonalInfo,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Theme.of(context).colorScheme.primary,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: _isSaving
                                        ? const SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : Text(
                                            _t(
                                              'Save Information',
                                              'معلومات محفوظ کریں',
                                              'Info Save',
                                            ),
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Crop Details Header
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE87722).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.grass_rounded,
                            color: const Color(0xFFE87722),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          _t(
                            'Crop Details',
                            'فصل کی تفصیلات',
                            'Fasal Ki Tafseelat',
                          ),
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Crop Photos
                    Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _t(
                              'Crop Photos',
                              'فصل کی تصاویر',
                              'Fasal Ki Tasaveer',
                            ),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white70 : Colors.grey[700],
                            ),
                          ),
                          const SizedBox(height: 10),
                          GestureDetector(
                            onTap: _pickMultipleImages,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 20),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF2A2A2A)
                                    : const Color(0xFFF5F5F5),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(
                                    0xFFE87722,
                                  ).withValues(alpha: 0.3),
                                  width: 1.5,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.add_photo_alternate_rounded,
                                    size: 42,
                                    color: const Color(
                                      0xFFE87722,
                                    ).withValues(alpha: 0.6),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _t(
                                      'Tap to add photos (Max 5)',
                                      'تصاویر شامل کریں (زیادہ سے زیادہ 5)',
                                      'Tasaveer shamil karein (Max 5)',
                                    ),
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey[500],
                                    ),
                                  ),
                                  if (_cropImages.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Text(
                                        '${_cropImages.length}/5 ${_t('selected', 'منتخب', 'selected')}',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: const Color(0xFFE87722),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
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
                                itemBuilder: (context, index) => Stack(
                                  children: [
                                    Container(
                                      margin: const EdgeInsets.only(right: 10),
                                      width: 80,
                                      height: 80,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(10),
                                        image: DecorationImage(
                                          image: FileImage(_cropImages[index]),
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: 2,
                                      right: 2,
                                      child: GestureDetector(
                                        onTap: () => setState(
                                          () => _cropImages.removeAt(index),
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.all(2),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(alpha: 
                                              0.6,
                                            ),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.close_rounded,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    // Crop Type Dropdown
                    // Crop Type Dropdown
                    Container(
                      margin: const EdgeInsets.only(bottom: 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                _t('Crop Type', 'فصل کی قسم', 'Fasal Ki Qisam'),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? Colors.white70
                                      : Colors.grey[700],
                                ),
                              ),
                              const Text(
                                ' *',
                                style: TextStyle(
                                  color: Color(0xFFCB3333),
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Container(
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF2A2A2A)
                                  : const Color(0xFFF5F5F5),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: !_isCustom
                                ? DropdownButtonFormField<String>(
                                    initialValue: validCropType,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      border: InputBorder.none,
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 12,
                                      ),
                                    ),
                                    dropdownColor: isDark
                                        ? const Color(0xFF2A2A2A)
                                        : Colors.white,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      color: Colors.black,
                                    ),
                                    // <-- YAHAN CHANGE (color: Colors.black fixed)
                                    iconEnabledColor: const Color(0xFFE87722),
                                    // <-- Dropdown icon color orange
                                    items: cropsList
                                        .map(
                                          (c) => DropdownMenuItem(
                                            value: c,
                                            child: Text(c),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (v) => setState(() {
                                      _cropType = v!;
                                      if (v == cropsList.last) _isCustom = true;
                                    }),
                                  )
                                : VoiceTextField(
                                    controller: _customCtrl,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      color: Colors.black,
                                    ),
                                    // <-- YAHAN CHANGE (color: Colors.black fixed)
                                    textAlign: widget.isUrdu
                                        ? TextAlign.right
                                        : TextAlign.left,
                                    decoration: InputDecoration(
                                      hintText: _t(
                                        'Enter crop name',
                                        'فصل کا نام',
                                        'Fasal ka naam',
                                      ),
                                      hintStyle: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 12,
                                          ),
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
                              child: Text(
                                _t(
                                  'Select from list',
                                  'فہرست سے انتخاب کریں',
                                  'List se intekhab karein',
                                ),
                                style: TextStyle(
                                  fontSize: 13,
                                  color: const Color(0xFFE87722),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    _buildTextField(
                      controller: _acresCtrl,
                      label: _t('Acres', 'ایکڑ', 'Acre'),
                      icon: Icons.crop_square_rounded,
                      isDark: isDark,
                      isRequired: true,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      focusNode: _acresFocus,
                      onSubmitted: () =>
                          FocusScope.of(context).requestFocus(_locationFocus),
                    ),
                    const SizedBox(height: 16),

                    _buildTextField(
                      controller: _locationCtrl,
                      label: _t('Location', 'مقام', 'Muqam'),
                      icon: Icons.location_on_rounded,
                      isDark: isDark,
                      isRequired: true,
                      textInputAction: TextInputAction.next,
                      focusNode: _locationFocus,
                      onSubmitted: () =>
                          FocusScope.of(context).requestFocus(_notesFocus),
                    ),
                    const SizedBox(height: 16),

                    // Notes field
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _t(
                            'Notes (Optional)',
                            'نوٹس (اختیاری)',
                            'Notes (Optional)',
                          ),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white70 : Colors.grey[700],
                          ),
                        ),
                        const SizedBox(height: 10),
                        VoiceTextField(
                          controller: _notesCtrl,
                          focusNode: _notesFocus,
                          maxLines: 2,
                          style: TextStyle(
                            fontSize: 15,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                          textAlign: widget.isUrdu
                              ? TextAlign.right
                              : TextAlign.left,
                          decoration: InputDecoration(
                            hintText: _t(
                              'Add notes about your crop...',
                              'اپنی فصل کے بارے میں نوٹس شامل کریں...',
                              'Apni fasal ke bare mein notes shamil karein...',
                            ),
                            hintStyle: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[500],
                            ),
                            filled: true,
                            fillColor: isDark
                                ? const Color(0xFF2A2A2A)
                                : const Color(0xFFF5F5F5),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFE87722).withValues(alpha: 0.2),
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _t(
                                  'Crop Ready %',
                                  'فصل تیاری %',
                                  'Fasal Tayyari %',
                                ),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _getReadyColor(
                                    _readyPercent,
                                  ).withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${_readyPercent.toInt()}%',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: _getReadyColor(_readyPercent),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Slider(
                            value: _readyPercent,
                            min: 0,
                            max: 100,
                            divisions: 10,
                            activeColor: _getReadyColor(_readyPercent),
                            inactiveColor: _getReadyColor(
                              _readyPercent,
                            ).withValues(alpha: 0.2),
                            onChanged: (v) => setState(() => _readyPercent = v),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _t('Just Planted', 'ابھی لگائی', 'Abhi Lagai'),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[500],
                                ),
                              ),
                              Text(
                                _t(
                                  'Ready to Harvest',
                                  'کٹائی کے لیے تیار',
                                  'Katai Kay Liye Tayar',
                                ),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[500],
                                ),
                              ),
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
                        onPressed: _isSaving ? null : _save,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Icon(
                                _editingFasal != null
                                    ? Icons.update_rounded
                                    : Icons.save_rounded,
                                size: 20,
                              ),
                        label: Text(
                          _editingFasal != null
                              ? _t(
                                  'Update Crop',
                                  'فصل اپ ڈیٹ کریں',
                                  'Fasal Update Karein',
                                )
                              : _t(
                                  'Save Crop',
                                  'فصل محفوظ کریں',
                                  'Fasal Save Karein',
                                ),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _editingFasal != null
                              ? const Color(0xFF1976D2)
                              : const Color(0xFFE87722),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),

            // Tab 2: My Crops List
            RefreshIndicator(
              onRefresh: _onRefresh,
              color: const Color(0xFFE87722),
              child: _isLoading && _myFasals.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : _myFasals.isEmpty
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE87722).withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.grass_rounded,
                        size: 60,
                        color: const Color(0xFFE87722).withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _t(
                        'No crops yet',
                        'ابھی کوئی فصل نہیں',
                        'Abhi koi fasal nahi',
                      ),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[600],
                        fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _t(
                        'Tap + to add your first crop',
                        '+ پر ٹیپ کریں اپنی پہلی فصل شامل کرنے کے لیے',
                        '+ par tap karein apni pehli fasal shamil karne ke liye',
                      ),
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[500],
                        fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                      ),
                    ),
                    const SizedBox(height: 25),
                    ElevatedButton.icon(
                      onPressed: () => _tabController.animateTo(0),
                      icon: const Icon(Icons.add_rounded, size: 22),
                      label: Text(
                        _t(
                          'Add Crop',
                          'فصل شامل کریں',
                          'Fasal Shamil Karein',
                        ),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      iconAlignment: widget.isUrdu ? IconAlignment.end : IconAlignment.start,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 14,
                        ),
                        elevation: 2,
                      ),
                    ),
                  ],
                ),
              )
                  : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _myFasals.length,
                itemBuilder: (context, index) {
                  final crop = _myFasals[index];
                  final displayCrop = _getDisplayCrop(crop.cropType);
                  final readyColor = _getReadyColor(crop.readyPercent);
                  final farmerProfilePic = _cropFarmerProfilePics[crop.id];

                  return Dismissible(
                    key: Key(crop.id.toString()),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFCB3333),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.delete_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _t('Delete', 'حذف', 'Delete'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    confirmDismiss: (_) async {
                      _deleteFasalWithUndo(crop);
                      return false;
                    },
                    child: GestureDetector(
                      onTap: () => _showCropDetails(crop),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 6,
                            ),
                          ],
                          border: Border.all(
                            color: readyColor.withValues(alpha: 0.2),
                            width: 1,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              // Crop Image / Thumbnail
                              Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE87722).withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: farmerProfilePic != null
                                      ? (farmerProfilePic.startsWith('http://') || farmerProfilePic.startsWith('https://')
                                          ? Image.network(
                                              farmerProfilePic,
                                              fit: BoxFit.cover,
                                              width: 60,
                                              height: 60,
                                            )
                                          : Image.file(
                                              File(farmerProfilePic),
                                              fit: BoxFit.cover,
                                              width: 60,
                                              height: 60,
                                            ))
                                      : _getCropThumbnail(crop),
                                ),
                              ),
                              const SizedBox(width: 14),

                              // Crop Details
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      displayCrop,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: isDark ? Colors.white : Colors.black,
                                        fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    // Acres
                                    Text(
                                      '${crop.acres.toStringAsFixed(1)} ${_t('Acres', 'ایکڑ', 'Acres')}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: const Color(0xFFE87722),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    // Location
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.location_on_rounded,
                                          size: 12,
                                          color: Colors.grey[500],
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            crop.location,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey[500],
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                    // Time
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.access_time_rounded,
                                          size: 10,
                                          color: Colors.grey[500],
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          _formatDateTime(crop.updatedAt),
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: Colors.grey[500],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),

                              // Ready Percentage (percentage percentage upar se hata diya, sirf percentage number)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: readyColor.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${crop.readyPercent.toInt()}%',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: readyColor,
                                  ),
                                ),
                              ),

                              const SizedBox(width: 8),

                              // Edit Button
                              Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1976D2).withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.edit_rounded,
                                    color: Color(0xFF1976D2),
                                    size: 20,
                                  ),
                                  onPressed: () => _startEdit(crop),
                                  padding: const EdgeInsets.all(8),
                                  constraints: const BoxConstraints(),
                                ),
                              ),
                            ],
                          ),
                        ),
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
}


