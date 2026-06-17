import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'dart:async';
import '../../../widgets/voice_text_field.dart';
import '../../../utils/data_sync_notifier.dart';
import '../../../utils/profile_pic_manager.dart';
import 'package:harvestmate/db/database.dart';
import '../../../db/database_instance.dart';
import '../../shared/harvestmate_qr_scanner_screen.dart';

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

class OperatorsScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final bool isRoman;
  final String farmerPhone;
  final File? profilePic;

  const OperatorsScreen({
    super.key,
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.isRoman,
    required this.farmerPhone,
    this.profilePic,
  });

  @override
  State<OperatorsScreen> createState() => _OperatorsScreenState();
}


class _OperatorsScreenState extends State<OperatorsScreen> {
  List<Map<String, dynamic>> _operators        = [];
  List<Map<String, dynamic>> _filteredOperators = [];
  List<FasalInfoData> _allFasals               = [];
  List<Deal> _allDeals                         = [];
  List<Review> _allReviews                     = [];
  bool _isLoading                              = true;
  Map<String, String>      _farmerNames        = {};
  Map<String, FasalInfoData> _farmerCrops      = {};
  Map<String, File?> _farmerProfilePics        = {};
  Map<String, File?> _operatorProfilePics      = {};
  Map<String, String> _operatorNames           = {};

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // ── Colour palette (matches previous screens) ─────────────
  static const Color _orange = Color(0xFFE87722);
  static const Color _green  = Color(0xFF2D7A45);
  static const Color _red    = Color(0xFFCB3333);
  static const Color _amber  = Color(0xFFD4870F);
  static const Color _blue   = Color(0xFF1976D2);

  // ── Language helpers ───────────────────────────────────────
  bool get _isUrdu  => widget.isUrdu;
  bool get _isRoman => widget.isRoman;

  String _t(String en, String ur, String roman) {
    if (_isUrdu) return ur;
    if (_isRoman) return roman;
    return en;
  }

  String? get _ff   => _isUrdu ? 'NotoNastaliqUrdu' : null;
  TextAlign get _ta => _isUrdu ? TextAlign.right : TextAlign.left;
  CrossAxisAlignment get _ca =>
      _isUrdu ? CrossAxisAlignment.end : CrossAxisAlignment.start;
  MainAxisAlignment get _ma =>
      _isUrdu ? MainAxisAlignment.end : MainAxisAlignment.start;
  WrapAlignment get _wa =>
      _isUrdu ? WrapAlignment.end : WrapAlignment.start;
  TextDirection get _dir =>
      _isUrdu ? TextDirection.rtl : TextDirection.ltr;

  @override
  void initState() {
    super.initState();
    _load();
    dataSyncNotifier.addListener(_onDataSync);
  }

  void _onDataSync() { if (mounted) _load(); }

  @override
  void dispose() {
    dataSyncNotifier.removeListener(_onDataSync);
    _searchController.dispose();
    super.dispose();
  }

  void _filterOperators() {
    if (_searchQuery.isEmpty) {
      setState(() => _filteredOperators = List.from(_operators));
    } else {
      setState(() {
        _filteredOperators = _operators.where((op) {
          final name  = (op['name'] as String).toLowerCase();
          final phone = (op['phone'] as String).toLowerCase();
          final q     = _searchQuery.toLowerCase();
          return name.contains(q) || phone.contains(q);
        }).toList();
      });
    }
  }

  Future<File?> _getOperatorProfilePic(String phone) async {
    final prefs   = await SharedPreferences.getInstance();
    final picPath = prefs.getString('operator_profile_pic_$phone');
    if (picPath != null && File(picPath).existsSync()) return File(picPath);
    return null;
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      _allDeals   = await appDatabase.getAllDeals();
      _allFasals  = await appDatabase.getAllFasalInfo();
      _allReviews = await appDatabase.getAllReviews();

      for (final fasal in _allFasals) {
        if (fasal.farmerPhone.isNotEmpty) {
          if (fasal.farmerName.isNotEmpty)
            _farmerNames[fasal.farmerPhone] = fasal.farmerName;
          if (!_farmerCrops.containsKey(fasal.farmerPhone))
            _farmerCrops[fasal.farmerPhone] = fasal;
        }
      }

      await _loadFarmerProfilePics();

      for (final deal in _allDeals) {
        if (deal.farmerPhone.isNotEmpty &&
            !_farmerNames.containsKey(deal.farmerPhone)) {
          _farmerNames[deal.farmerPhone] = _t('Farmer', 'کسان', 'Kisan');
        }
      }

      final allOpPhones = <String>{};
      for (final r in _allReviews.where((r) => r.fromRole == 'farmer')) {
        if (r.fromPhone == widget.farmerPhone || r.toPhone.isNotEmpty) {
          allOpPhones.add(r.toPhone);
        }
      }
      for (final deal in _allDeals) {
        if (deal.farmerPhone == widget.farmerPhone &&
            deal.operatorPhone.isNotEmpty) {
          allOpPhones.add(deal.operatorPhone);
        }
      }

      for (final phone in allOpPhones) {
        _operatorNames[phone] = _getOperatorNameFromDeals(phone);
        final pic = await _getOperatorProfilePic(phone);
        if (pic != null) _operatorProfilePics[phone] = pic;
      }

      final List<Map<String, dynamic>> ops = [];
      for (final phone in allOpPhones) {
        final reviews = _allReviews
            .where((r) =>
                r.toPhone == phone &&
                r.fromRole == 'farmer' &&
                r.fromPhone == widget.farmerPhone)
            .toList();

        final avg = reviews.isEmpty
            ? 0.0
            : reviews.fold(0.0, (s, r) => s + r.rating) / reviews.length;
        final opName = _operatorNames[phone] ?? _getOperatorNameFromDeals(phone);
        final enriched = await _enrichReviewsWithInfo(reviews);

        ops.add({
          'phone': phone,
          'name': opName,
          'rating': avg,
          'reviewCount': reviews.length,
          'allReviews': enriched,
          'profilePic': _operatorProfilePics[phone],
        });
      }

      ops.sort((a, b) =>
          (b['rating'] as double).compareTo(a['rating'] as double));

      if (mounted) {
        setState(() {
          _operators         = ops;
          _filteredOperators = List.from(ops);
          _isLoading         = false;
        });
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Error: $e', _red);
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadFarmerProfilePics() async {
    final phones = _allFasals.map((f) => f.farmerPhone).toSet();
    for (final phone in phones) {
      final pic = await ProfilePicManager.loadForRole('farmer', phone);
      if (pic != null) _farmerProfilePics[phone] = pic;
    }
  }

  String _getOperatorNameFromDeals(String operatorPhone) {
    final deal = _allDeals.firstWhere(
          (d) => d.operatorPhone == operatorPhone,
      orElse: () => Deal(id: 0, operatorPhone: '', farmerPhone: '',
          fasalInfoId: 0, status: '', notes: '', cropType: '', acres: 0,
          location: '', readyPercent: 0, offerPrice: 0, farmerName: '',
          message: '', createdAt: DateTime.now()),
    );
    if (deal.notes.isNotEmpty) {
      final match = RegExp(r'Operator: (.+)').firstMatch(deal.notes);
      if (match != null) return match.group(1)!;
    }
    return _t('Operator', 'آپریٹر', 'Operator');
  }

  String _getFarmerNameByPhone(String phone) {
    if (_farmerNames.containsKey(phone) && _farmerNames[phone]!.isNotEmpty)
      return _farmerNames[phone]!;
    return _t('Farmer', 'کسان', 'Kisan');
  }

  File?         _getFarmerProfilePic(String phone) => _farmerProfilePics[phone];
  FasalInfoData? _getFarmerCrop(String phone)       => _farmerCrops[phone];

  String _getCropNameForDeal(String farmerPhone, String operatorPhone) {
    final deal = _allDeals.firstWhere(
          (d) => d.farmerPhone == farmerPhone && d.operatorPhone == operatorPhone,
      orElse: () => Deal(id: 0, operatorPhone: '', farmerPhone: '',
          fasalInfoId: 0, status: '', notes: '', cropType: '', acres: 0,
          location: '', readyPercent: 0, offerPrice: 0, farmerName: '',
          message: '', createdAt: DateTime.now()),
    );
    if (deal.id != 0) {
      try {
        final fasal = _allFasals.firstWhere((f) => f.id == deal.fasalInfoId);
        return _getDisplayCrop(fasal.cropType);
      } catch (_) {}
    }
    return _t('General', 'عام', 'General');
  }

  Future<List<Map<String, dynamic>>> _enrichReviewsWithInfo(
      List<Review> reviews) async {
    final List<Map<String, dynamic>> enriched = [];
    for (final rev in reviews) {
      final deal = _allDeals.firstWhere(
            (d) => d.farmerPhone == rev.fromPhone && d.operatorPhone == rev.toPhone,
        orElse: () => Deal(id: 0, operatorPhone: '', farmerPhone: '',
            fasalInfoId: 0, status: '', notes: '', cropType: '', acres: 0,
            location: '', readyPercent: 0, offerPrice: 0, farmerName: '',
            message: '', createdAt: DateTime.now()),
      );
      bool isCropDeleted = false;
      if (deal.id != 0) {
        try {
          final fasal = _allFasals.firstWhere((f) => f.id == deal.fasalInfoId);
          isCropDeleted = fasal.isDeleted;
        } catch (_) {}
      }
      enriched.add({
        'review':          rev,
        'farmerName':      _getFarmerNameByPhone(rev.fromPhone),
        'farmerPhone':     rev.fromPhone,
        'farmerProfilePic':_getFarmerProfilePic(rev.fromPhone),
        'cropName':        _getCropNameForDeal(rev.fromPhone, rev.toPhone),
        'isCropDeleted':   isCropDeleted,
        'date':            rev.createdAt,
        'farmerCrop':      _getFarmerCrop(rev.fromPhone),
      });
    }
    enriched.sort((a, b) =>
        (b['date'] as DateTime).compareTo(a['date'] as DateTime));
    return enriched;
  }

  String _getDisplayCrop(String c) {
    if (_isUrdu) {
      switch (c) {
        case 'Wheat':    return 'گندم';
        case 'Rice':     return 'چاول';
        case 'Cotton':   return 'کپاس';
        case 'Sugarcane':return 'گنا';
        case 'Corn':     return 'مکئی';
        case 'Sunflower':return 'سورج مکھی';
        default: return c;
      }
    } else if (_isRoman) {
      switch (c) {
        case 'Wheat':    return 'Gandum';
        case 'Rice':     return 'Chawal';
        case 'Cotton':   return 'Kapas';
        case 'Sugarcane':return 'Ganna';
        case 'Corn':     return 'Makai';
        case 'Sunflower':return 'Suraj Mukhi';
        default: return c;
      }
    }
    return c;
  }

  String _getRelativeTime(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (_isUrdu) {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} سال پہلے';
      if (diff.inDays > 30)  return '${(diff.inDays / 30).floor()} مہینے پہلے';
      if (diff.inDays > 0)   return '${diff.inDays} دن پہلے';
      if (diff.inHours > 0)  return '${diff.inHours} گھنٹے پہلے';
      if (diff.inMinutes > 0) return '${diff.inMinutes} منٹ پہلے';
      return 'ابھی ابھی';
    } else if (_isRoman) {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} saal pehle';
      if (diff.inDays > 30)  return '${(diff.inDays / 30).floor()} mahine pehle';
      if (diff.inDays > 0)   return '${diff.inDays} din pehle';
      if (diff.inHours > 0)  return '${diff.inHours} ghante pehle';
      if (diff.inMinutes > 0) return '${diff.inMinutes} minute pehle';
      return 'abhi abhi';
    } else {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()}y ago';
      if (diff.inDays > 30)  return '${(diff.inDays / 30).floor()}mo ago';
      if (diff.inDays > 0)   return '${diff.inDays}d ago';
      if (diff.inHours > 0)  return '${diff.inHours}h ago';
      if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
      return 'Just now';
    }
  }

  String _getFullDateTime(DateTime d) =>
      '${d.day.toString().padLeft(2,'0')}/${d.month.toString().padLeft(2,'0')}/${d.year} '
          '${d.hour.toString().padLeft(2,'0')}:${d.minute.toString().padLeft(2,'0')}';

  String _getRatingText(double rating) {
    if (_isUrdu) {
      if (rating <= 1.5) return 'بری';
      if (rating <= 2.5) return 'ٹھیک';
      if (rating <= 3.5) return 'اچھا';
      if (rating <= 4.5) return 'بہت اچھا';
      return 'شاندار';
    } else if (_isRoman) {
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

  void _showSnackBar(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: TextStyle(fontSize: 13, fontFamily: _ff)),
      backgroundColor: color,
      duration: const Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  // ══════════════════════════════════════════════════════════
  // SHARED SMALL WIDGETS
  // ══════════════════════════════════════════════════════════

  Widget _avatar(File? pic, double size, Color accent) => Container(
    width: size, height: size,
    decoration: BoxDecoration(
      color: accent.withOpacity(0.1), shape: BoxShape.circle,
      border: Border.all(color: accent.withOpacity(0.25), width: 1.4),
    ),
    child: ClipOval(
      child: pic != null
          ? Image.file(pic, fit: BoxFit.cover, width: size, height: size)
          : Icon(Icons.person_rounded, size: size * 0.54, color: accent),
    ),
  );

  Widget _stars(double rating, {double size = 14}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: List.generate(5, (i) {
      if (i < rating.floor())
        return Icon(Icons.star_rounded, size: size, color: _amber);
      if (i < rating && rating % 1 > 0)
        return Icon(Icons.star_half_rounded, size: size, color: _amber);
      return Icon(Icons.star_outline_rounded, size: size,
          color: _amber.withOpacity(0.35));
    }),
  );

  Widget _ratingPill(double rating) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: _amber.withOpacity(0.12),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(_getRatingText(rating),
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600,
            color: _amber, fontFamily: _ff)),
  );

  Widget _cropPill(String cropName, bool isDeleted) {
    final color = isDeleted ? _red : _orange;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: _isUrdu
            ? [Text(cropName, style: TextStyle(fontSize: 12,
            fontWeight: FontWeight.w500, color: color, fontFamily: _ff)),
          const SizedBox(width: 5),
          Icon(Icons.grass_rounded, size: 13, color: color)]
            : [Icon(Icons.grass_rounded, size: 13, color: color),
          const SizedBox(width: 5),
          Text(cropName, style: TextStyle(fontSize: 12,
              fontWeight: FontWeight.w500, color: color))],
      ),
    );
  }

  Widget _commentBubble(String comment, bool isDark) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: isDark ? const Color(0xFF2E2E2E) : const Color(0xFFF5F5F5),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: _isUrdu
          ? [Expanded(child: Text(comment,
          style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic,
              color: isDark ? Colors.grey[300] : Colors.grey[700],
              fontFamily: _ff),
          textAlign: TextAlign.right)),
        const SizedBox(width: 8),
        Icon(Icons.format_quote_rounded, size: 14, color: Colors.grey[400])]
          : [Icon(Icons.format_quote_rounded, size: 14, color: Colors.grey[400]),
        const SizedBox(width: 8),
        Expanded(child: Text(comment,
            style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic,
                color: isDark ? Colors.grey[300] : Colors.grey[700])))],
    ),
  );

  /// Info row used in farmer detail sheet
  Widget _infoRow(IconData icon, String label, String value, bool isDark,
      {bool forceLtr = false}) {
    final iconBox = Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
          color: _orange.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10)),
      child: Icon(icon, size: 18, color: _orange),
    );
    final labelW = Text(label,
        style: TextStyle(fontSize: 11, color: Colors.grey[500],
            fontWeight: FontWeight.w500, fontFamily: _ff));
    final valueW = Text(value,
        textDirection: forceLtr ? TextDirection.ltr : null,
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500,
            color: isDark ? Colors.white : Colors.black, fontFamily: _ff),
        textAlign: _ta);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: _isUrdu
            ? [Expanded(child: valueW), const SizedBox(width: 10), labelW,
          const SizedBox(width: 10), iconBox]
            : [iconBox, const SizedBox(width: 10),
          SizedBox(width: 72, child: labelW),
          const SizedBox(width: 10), Expanded(child: valueW)],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // FARMER INFO BOTTOM SHEET
  // ══════════════════════════════════════════════════════════

  void _showFarmerInfo(String farmerName, String farmerPhone,
      FasalInfoData? crop, File? pic) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Directionality(
        textDirection: _dir,
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 30),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(child: Container(width: 44, height: 4,
                  decoration: BoxDecoration(color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 20),

              // Header badge
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: _orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _orange.withOpacity(0.2)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: _isUrdu
                        ? [Text(_t('Farmer Information', 'کسان کی معلومات',
                        'Kisan Ki Maloomat'),
                        style: TextStyle(fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _orange, fontFamily: _ff)),
                      const SizedBox(width: 8),
                      const Icon(Icons.person_rounded, color: _orange, size: 20)]
                        : [const Icon(Icons.person_rounded, color: _orange, size: 20),
                      const SizedBox(width: 8),
                      Text(_t('Farmer Information', 'کسان کی معلومات',
                          'Kisan Ki Maloomat'),
                          style: const TextStyle(fontSize: 14,
                              fontWeight: FontWeight.w700, color: _orange))],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Person row
              Row(
                children: _isUrdu
                    ? [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(farmerName, style: TextStyle(fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black,
                          fontFamily: _ff)),
                      const SizedBox(height: 4),
                      Directionality(textDirection: TextDirection.ltr,
                          child: Text(farmerPhone.getDisplayPhone(),
                              style: TextStyle(fontSize: 13,
                                  color: Colors.grey[500]))),
                    ])),
                  const SizedBox(width: 14),
                  _avatar(pic, 58, _orange)]
                    : [_avatar(pic, 58, _orange),
                  const SizedBox(width: 14),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(farmerName, style: TextStyle(fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black,
                            fontFamily: _ff)),
                        const SizedBox(height: 4),
                        Directionality(textDirection: TextDirection.ltr,
                            child: Text(farmerPhone.getDisplayPhone(),
                                style: TextStyle(fontSize: 13,
                                    color: Colors.grey[500]))),
                      ]))],
              ),

              if (crop != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _orange.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _orange.withOpacity(0.14)),
                  ),
                  child: Column(
                    crossAxisAlignment: _ca,
                    children: [
                      Row(children: _isUrdu
                          ? [Text(_t('Crop Details', 'فصل کی تفصیلات',
                          'Fasal Ki Tafseelat'),
                          style: TextStyle(fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _orange, fontFamily: _ff)),
                        const SizedBox(width: 8),
                        const Icon(Icons.agriculture_rounded,
                            color: _orange, size: 18)]
                          : [const Icon(Icons.agriculture_rounded,
                          color: _orange, size: 18),
                        const SizedBox(width: 8),
                        Text(_t('Crop Details', 'فصل کی تفصیلات',
                            'Fasal Ki Tafseelat'),
                            style: const TextStyle(fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _orange))]),
                      const SizedBox(height: 10),
                      _infoRow(Icons.grass_rounded,
                          _t('Crop', 'فصل', 'Fasal'),
                          _getDisplayCrop(crop.cropType), isDark),
                      _infoRow(Icons.crop_square_rounded,
                          _t('Acres', 'ایکڑ', 'Acre'),
                          crop.acres.toStringAsFixed(1), isDark),
                      _infoRow(Icons.location_on_rounded,
                          _t('Location', 'مقام', 'Muqam'),
                          crop.location, isDark),
                      _infoRow(Icons.percent_rounded,
                          _t('Ready', 'تیاری', 'Tayari'),
                          '${crop.readyPercent.toInt()}%', isDark),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _orange, foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: Text(_t('Close', 'بند کریں', 'Band Karein'),
                      style: TextStyle(fontSize: 15, fontFamily: _ff)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // ALL REVIEWS BOTTOM SHEET
  // ══════════════════════════════════════════════════════════

  void _showAllReviews(String operatorPhone,
      List<Map<String, dynamic>> enrichedReviews,
      String operatorName, File? operatorPic) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final double avg = enrichedReviews.isEmpty ? 0
        : enrichedReviews.fold(0.0, (s, r) =>
    s + (r['review'] as Review).rating) /
        enrichedReviews.length;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.9, minChildSize: 0.5, maxChildSize: 0.95,
        builder: (_, sc) => Directionality(
          textDirection: _dir,
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                Center(child: Container(
                    margin: const EdgeInsets.only(top: 12),
                    width: 44, height: 4,
                    decoration: BoxDecoration(color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 16),

                // Operator gradient card
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                          colors: [_orange, _orange.withOpacity(0.8)],
                          begin: Alignment.topLeft, end: Alignment.bottomRight),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: _orange.withOpacity(0.3),
                          blurRadius: 10, offset: const Offset(0, 4))],
                    ),
                    child: Row(
                      children: _isUrdu
                          ? [
                        Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(operatorName, style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.bold,
                                color: Colors.white)),
                            const SizedBox(height: 4),
                            Directionality(textDirection: TextDirection.ltr,
                                child: Text(operatorPhone.getDisplayPhone(),
                                    style: const TextStyle(fontSize: 13,
                                        color: Colors.white70))),
                          ],
                        )),
                        const SizedBox(width: 14),
                        Container(width: 54, height: 54,
                            decoration: BoxDecoration(color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 8)]),
                            child: ClipOval(child: operatorPic != null
                                ? Image.file(operatorPic, fit: BoxFit.cover)
                                : const Icon(Icons.person_rounded,
                                size: 30, color: _orange))),
                      ]
                          : [
                        Container(width: 54, height: 54,
                            decoration: BoxDecoration(color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 8)]),
                            child: ClipOval(child: operatorPic != null
                                ? Image.file(operatorPic, fit: BoxFit.cover)
                                : const Icon(Icons.person_rounded,
                                size: 30, color: _orange))),
                        const SizedBox(width: 14),
                        Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(operatorName, style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.bold,
                                color: Colors.white)),
                            const SizedBox(height: 4),
                            Directionality(textDirection: TextDirection.ltr,
                                child: Text(operatorPhone.getDisplayPhone(),
                                    style: const TextStyle(fontSize: 13,
                                        color: Colors.white70))),
                          ],
                        )),
                      ],
                    ),
                  ),
                ),

                // Avg rating bar
                if (avg > 0) ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: _amber.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _amber.withOpacity(0.2)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.star_rounded, color: _amber, size: 22),
                          const SizedBox(width: 6),
                          Text(avg.toStringAsFixed(1),
                              style: const TextStyle(fontSize: 20,
                                  fontWeight: FontWeight.bold, color: _amber)),
                          Text('/5', style: TextStyle(fontSize: 13,
                              color: Colors.grey[500])),
                          const SizedBox(width: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _amber.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${enrichedReviews.length} ${_t('Reviews', 'جائزے', 'Reviews')}',
                              style: TextStyle(fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _amber, fontFamily: _ff),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 12),
                Divider(height: 1, color: Colors.grey.withOpacity(0.12)),

                // Section label
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  child: Row(
                    children: _isUrdu
                        ? [Text(_t('All Reviews', 'تمام جائزے', 'Tamam Reviews'),
                        style: TextStyle(fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black,
                            fontFamily: _ff)),
                      const SizedBox(width: 8),
                      const Icon(Icons.comment_rounded, size: 18, color: _orange)]
                        : [const Icon(Icons.comment_rounded, size: 18, color: _orange),
                      const SizedBox(width: 8),
                      Text(_t('All Reviews', 'تمام جائزے', 'Tamam Reviews'),
                          style: TextStyle(fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : Colors.black))],
                  ),
                ),

                Expanded(
                  child: enrichedReviews.isEmpty
                      ? _buildEmptyReviews()
                      : ListView.builder(
                      controller: sc,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: enrichedReviews.length,
                      itemBuilder: (context, i) {
                        final item           = enrichedReviews[i];
                        final rev            = item['review'] as Review;
                        final farmerName     = item['farmerName'] as String;
                        final farmerPhone    = item['farmerPhone'] as String;
                        final farmerPic      = item['farmerProfilePic'] as File?;
                        final cropName       = item['cropName'] as String;
                        final isCropDeleted  = item['isCropDeleted'] as bool;
                        final reviewDate     = item['date'] as DateTime;
                        final farmerCrop     = item['farmerCrop'] as FasalInfoData?;

                        return GestureDetector(
                          onTap: () => _showFarmerInfo(
                              farmerName, farmerPhone, farmerCrop, farmerPic),
                          child: _buildReviewCard(
                            rev: rev, name: farmerName, pic: farmerPic,
                            cropName: cropName,
                            isCropDeleted: isCropDeleted,
                            reviewDate: reviewDate,
                            isDark: isDark,
                          ),
                        );
                      }),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Empty state ──────────────────────────────────────────
  Widget _buildEmptyReviews() => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.star_outline_rounded, size: 56, color: Colors.grey[300]),
      const SizedBox(height: 14),
      Text(_t('No reviews yet', 'ابھی کوئی جائزہ نہیں', 'Abhi koi review nahi'),
          style: TextStyle(fontSize: 15, color: Colors.grey[400], fontFamily: _ff)),
    ]),
  );

  // ─── Full review card (bottom sheet list) ─────────────────
  Widget _buildReviewCard({
    required Review rev,
    required String name,
    required File? pic,
    required String cropName,
    required bool isCropDeleted,
    required DateTime reviewDate,
    required bool isDark,
  }) {
    final dateBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: Colors.grey.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10)),
      child: Text(_getRelativeTime(reviewDate),
          style: TextStyle(fontSize: 10, color: Colors.grey[500],
              fontWeight: FontWeight.w500)),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04),
            blurRadius: 8, offset: const Offset(0, 2))],
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: _ca,
          children: [
            // Top: avatar · name · date
            Row(
              children: _isUrdu
                  ? [dateBadge, const SizedBox(width: 8),
                Expanded(child: Text(name,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black,
                        fontFamily: _ff),
                    textAlign: TextAlign.right)),
                const SizedBox(width: 10),
                _avatar(pic, 44, _orange)]
                  : [_avatar(pic, 44, _orange),
                const SizedBox(width: 10),
                Expanded(child: Text(name,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black))),
                const SizedBox(width: 8), dateBadge],
            ),
            const SizedBox(height: 8),

            // Phone — always LTR
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(mainAxisAlignment: _ma, children: [
                Icon(Icons.phone_rounded, size: 12, color: Colors.grey[500]),
                const SizedBox(width: 4),
                Text(rev.fromPhone.getDisplayPhone(),
                    style: TextStyle(fontSize: 12, color: Colors.grey[500])),
              ]),
            ),
            const SizedBox(height: 10),

            // Crop + stars
            Wrap(spacing: 8, runSpacing: 6, alignment: _wa, children: [
              _cropPill(cropName, isCropDeleted),
              Row(mainAxisSize: MainAxisSize.min, children: [
                _stars(rev.rating),
                const SizedBox(width: 6),
                _ratingPill(rev.rating),
              ]),
            ]),

            if (rev.comment.isNotEmpty) ...[
              const SizedBox(height: 10),
              _commentBubble(rev.comment, isDark),
            ],

            const SizedBox(height: 6),
            Align(
              alignment: _isUrdu ? Alignment.centerLeft : Alignment.centerRight,
              child: Text(_getFullDateTime(reviewDate),
                  style: TextStyle(fontSize: 10, color: Colors.grey[400])),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg     = isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF6F3EE);

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: bg,
        body: Directionality(
          textDirection: _dir,
          child: Column(
            children: [
              // ── Search + scan ─────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF2A2A2D) : Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
                        blurRadius: 8, offset: const Offset(0, 2))],
                  ),
                  child: VoiceTextField(
                    controller: _searchController,
                    onChanged: (v) { _searchQuery = v; _filterOperators(); },
                    textAlign: _isUrdu ? TextAlign.right : TextAlign.left,
                    style: TextStyle(fontSize: 14,
                        color: isDark ? Colors.white : Colors.black87),
                    decoration: InputDecoration(
                      hintText: _t(
                          'Search by name or phone...',
                          'نام یا فون نمبر سے تلاش کریں...',
                          'Naam ya phone number se talash karein...'),
                      hintStyle: TextStyle(fontSize: 13, color: Colors.grey[400],
                          fontFamily: _ff),
                      prefixIcon: const Icon(Icons.search_rounded,
                          color: _orange, size: 22),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                          icon: Icon(Icons.clear_rounded,
                              color: Colors.grey[400], size: 20),
                          onPressed: () {
                            _searchController.clear();
                            _searchQuery = '';
                            _filterOperators();
                          })
                          : null,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 14),
                    ),
                  ),
                ),
                    ),
                    const SizedBox(width: 10),
                    Material(
                      color: _orange,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        onTap: () {
                          openHarvestMateQrScanFlow(context);
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: SizedBox(
                          width: 52,
                          height: 52,
                          child: Icon(Icons.qr_code_scanner_rounded,
                              color: Colors.white, size: 26),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── List ────────────────────────────────────
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _load,
                  color: _orange,
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _filteredOperators.isEmpty
                      ? _buildEmptyList()
                      : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: _filteredOperators.length,
                    itemBuilder: (_, i) =>
                        _buildOperatorCard(_filteredOperators[i], isDark),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyList() => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
            color: _orange.withOpacity(0.06), shape: BoxShape.circle),
        child: Icon(Icons.people_outline_rounded, size: 52,
            color: _orange.withOpacity(0.35)),
      ),
      const SizedBox(height: 16),
      Text(_t('No operators found', 'کوئی آپریٹر نہیں ملا', 'Koi operator nahi mila'),
          style: TextStyle(fontSize: 15, color: Colors.grey[500], fontFamily: _ff)),
      if (_searchQuery.isNotEmpty) ...[
        const SizedBox(height: 6),
        Text(_t('Try different search', 'مختلف تلاش کریں', 'Mukhtalif talash karein'),
            style: TextStyle(fontSize: 13, color: Colors.grey[400], fontFamily: _ff)),
      ],
    ]),
  );

  // ─── Operator card ────────────────────────────────────────
  Widget _buildOperatorCard(Map<String, dynamic> op, bool isDark) {
    final phone       = op['phone'] as String;
    final name        = op['name'] as String;
    final rating      = op['rating'] as double;
    final reviewCount = op['reviewCount'] as int;
    final allReviews  = op['allReviews'] as List<Map<String, dynamic>>;
    final opPic       = op['profilePic'] as File?;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06),
            blurRadius: 12, offset: const Offset(0, 4))],
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
      ),
      child: Column(
        children: [
          // ── Coloured top strip ────────────────────────
          Container(height: 4, decoration: BoxDecoration(
              color: _orange,
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20)))),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Operator header row ───────────────────
                Row(
                  children: [
                    _avatar(opPic, 62, _orange),
                    const SizedBox(width: 14),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: _ca,
                        children: [
                          Text(name, style: TextStyle(fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : Colors.black,
                              fontFamily: _ff)),
                          const SizedBox(height: 3),
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Row(mainAxisAlignment: _ma, children: [
                              Icon(Icons.phone_rounded, size: 12,
                                  color: Colors.grey[400]),
                              const SizedBox(width: 4),
                              Text(phone.getDisplayPhone(),
                                  style: TextStyle(fontSize: 13,
                                      color: Colors.grey[500])),
                            ]),
                          ),
                          const SizedBox(height: 6),

                          // Stars + count tappable
                          GestureDetector(
                            onTap: () => _showAllReviews(
                                phone, allReviews, name, opPic),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: _amber.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: _amber.withOpacity(0.25)),
                              ),
                              child: Row(mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _stars(rating, size: 14),
                                    const SizedBox(width: 6),
                                    Text(
                                        '${rating.toStringAsFixed(1)} ($reviewCount)',
                                        style: TextStyle(fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: _amber)),
                                    const SizedBox(width: 4),
                                    Icon(Icons.chevron_right_rounded,
                                        size: 14, color: _amber),
                                  ]),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),
                Divider(height: 1, color: Colors.grey.withOpacity(0.1)),
                const SizedBox(height: 12),

                // ── Recent reviews preview ────────────────
                if (allReviews.isNotEmpty) ...[
                  Row(children: _isUrdu
                      ? [Text(_t('Recent Reviews', 'حالیہ جائزے', 'Haliya Reviews'),
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white70 : Colors.grey[700],
                          fontFamily: _ff)),
                    const SizedBox(width: 8),
                    Icon(Icons.history_rounded, size: 15,
                        color: isDark ? Colors.white54 : Colors.grey[500])]
                      : [Icon(Icons.history_rounded, size: 15,
                      color: isDark ? Colors.white54 : Colors.grey[500]),
                    const SizedBox(width: 8),
                    Text(_t('Recent Reviews', 'حالیہ جائزے', 'Haliya Reviews'),
                        style: TextStyle(fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white70 : Colors.grey[700],
                            fontFamily: _ff))]),
                  const SizedBox(height: 10),

                  ...allReviews.take(2).map((item) {
                    final rev           = item['review'] as Review;
                    final farmerName    = item['farmerName'] as String;
                    final farmerPic     = item['farmerProfilePic'] as File?;
                    final cropName      = item['cropName'] as String;
                    final isCropDeleted = item['isCropDeleted'] as bool;
                    final reviewDate    = item['date'] as DateTime;
                    final farmerPhone   = item['farmerPhone'] as String;
                    final farmerCrop    = item['farmerCrop'] as FasalInfoData?;

                    return GestureDetector(
                      onTap: () => _showFarmerInfo(
                          farmerName, farmerPhone, farmerCrop, farmerPic),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF2A2A2A)
                              : const Color(0xFFF8F9FA),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: Colors.grey.withOpacity(0.08)),
                        ),
                        child: Column(
                          crossAxisAlignment: _ca,
                          children: [
                            // Farmer row
                            Row(
                              children: _isUrdu
                                  ? [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                      color: Colors.grey.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8)),
                                  child: Text(_getRelativeTime(reviewDate),
                                      style: TextStyle(fontSize: 10,
                                          color: Colors.grey[500])),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(farmerName,
                                      style: TextStyle(fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: isDark
                                              ? Colors.white70
                                              : Colors.grey[700],
                                          fontFamily: _ff),
                                      textAlign: TextAlign.right),
                                ),
                                const SizedBox(width: 8),
                                _avatar(farmerPic, 34, _orange),
                              ]
                                  : [
                                _avatar(farmerPic, 34, _orange),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(farmerName,
                                      style: TextStyle(fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: isDark
                                              ? Colors.white70
                                              : Colors.grey[700],
                                          fontFamily: _ff)),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                      color: Colors.grey.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8)),
                                  child: Text(_getRelativeTime(reviewDate),
                                      style: TextStyle(fontSize: 10,
                                          color: Colors.grey[500])),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),

                            // Stars + crop
                            Wrap(spacing: 8, runSpacing: 4, alignment: _wa,
                                children: [
                                  _stars(rev.rating, size: 12),
                                  _cropPill(cropName, isCropDeleted),
                                ]),

                            if (rev.comment.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(rev.comment,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: _ta,
                                  style: TextStyle(fontSize: 12,
                                      color: Colors.grey[500], fontFamily: _ff)),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),
                ],

                const SizedBox(height: 12),

                // ── View all button ───────────────────────
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        _showAllReviews(phone, allReviews, name, opPic),
                    icon: Icon(Icons.list_alt_rounded, size: 18, color: _blue),
                    label: Text(
                      '${_t('View All Reviews', 'تمام جائزے دیکھیں', 'Tamam Reviews Dekhein')} ($reviewCount)',
                      style: TextStyle(fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _blue, fontFamily: _ff),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: _blue),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),

                // ── Hint text ─────────────────────────────
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    children: _isUrdu
                        ? [
                      Expanded(
                        child: Text(
                          _t('Tap on any review to see farmer details',
                              'کسی بھی جائزے پر ٹیپ کریں کسان کی تفصیلات دیکھنے کے لیے',
                              'Kisi bhi review par tap karein kisan ki tafseelat dekhne ke liye'),
                          style: TextStyle(fontSize: 11,
                              color: Colors.grey[500], fontFamily: _ff),
                          textAlign: TextAlign.right,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(Icons.info_outline_rounded,
                          size: 13, color: Colors.grey[400]),
                    ]
                        : [
                      Icon(Icons.info_outline_rounded,
                          size: 13, color: Colors.grey[400]),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _t('Tap on any review to see farmer details',
                              'کسی بھی جائزے پر ٹیپ کریں کسان کی تفصیلات دیکھنے کے لیے',
                              'Kisi bhi review par tap karein kisan ki tafseelat dekhne ke liye'),
                          style: TextStyle(fontSize: 11,
                              color: Colors.grey[500], fontFamily: _ff),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


