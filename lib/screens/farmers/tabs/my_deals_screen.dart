import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:async';
import '../../../widgets/voice_text_field.dart';
import '../../../utils/data_sync_notifier.dart';
import '../../../utils/profile_pic_manager.dart';
import '../../../utils/person_photo_helper.dart';
import '../../../db/database.dart';
import 'package:drift/drift.dart' show Value;
import '../../../db/database_instance.dart';
import '../../../utils/deal_helper.dart';
import '../../tracking/live_tracking_screen.dart';
import '../../../widgets/voice_note_player.dart';
import '../../chat/chat_screen.dart';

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

class MyDealsScreen extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;
  final bool isUrdu;
  final bool isRoman;
  final String farmerPhone;
  final dynamic profilePic;

  const MyDealsScreen({
    super.key,
    required this.selectedLang,
    required this.t,
    required this.isUrdu,
    required this.isRoman,
    required this.farmerPhone,
    this.profilePic,
  });

  @override
  State<MyDealsScreen> createState() => _MyDealsScreenState();
}

class _MyDealsScreenState extends State<MyDealsScreen>
    with SingleTickerProviderStateMixin {
  String? get _widgetProfilePicPath {
    final pic = widget.profilePic;
    if (pic is File) return pic.path;
    if (pic is String) return pic;
    return null;
  }

  List<Deal> _deals = [];
  List<Deal> _filteredDeals = [];
  List<Review> _allReviews = [];
  List<FasalInfoData> _allFasals = [];
  final Map<String, String> _farmerNames = {};
  final Map<String, String?> _farmerProfilePics = {};
  final Map<String, String?> _operatorProfilePics = {};
  final Map<String, String> _operatorNames = {};
  bool _isLoading = true;
  String _tab = 'pending';
  Deal? _lastDeletedDeal;
  List<Review>? _lastDeletedReviews;
  Timer? _undoTimer;

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  late TabController _tabController;

  // ── Color palette ─────────────────────────────────────────
  static const Color _orange = Color(0xFFE87722);
  static const Color _green = Color(0xFF2D7A45);
  static const Color _red = Color(0xFFCB3333);
  static const Color _amber = Color(0xFFD4870F);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        setState(() {
          if (_tabController.index == 0) {
            _tab = 'pending';
          } else if (_tabController.index == 1) {
            _tab = 'accepted';
          } else {
            _tab = 'rejected';
          }
        });
      }
    });
    _load();
    dataSyncNotifier.addListener(_onDataSync);
  }

  void _onDataSync() {
    if (mounted && dataSyncNotifier.lastUpdatedScreen != 'MyDealsScreen') {
      _load();
    }
  }

  @override
  void dispose() {
    dataSyncNotifier.removeListener(_onDataSync);
    _undoTimer?.cancel();
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _filterDeals() {
    if (_searchQuery.isEmpty) {
      setState(() => _filteredDeals = List.from(_deals));
    } else {
      setState(() {
        _filteredDeals = _deals.where((deal) {
          final operatorName =
              _operatorNames[deal.operatorPhone] ??
              _t('Operator', 'آپریٹر', 'Operator');
          final phone = deal.operatorPhone.toLowerCase();
          final query = _searchQuery.toLowerCase();
          return operatorName.toLowerCase().contains(query) ||
              phone.contains(query);
        }).toList();
      });
    }
  }

  Future<String?> _getOperatorProfilePic(String phone) async {
    return ProfilePicManager.loadPathForRole('operator', phone);
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final data = await appDatabase.getDealsByFarmer(widget.farmerPhone);
      final reviews = await appDatabase.getAllReviews();
      final fasals = await appDatabase.getAllFasalInfo();

      for (final fasal in fasals) {
        if (fasal.farmerPhone.isNotEmpty && fasal.farmerName.isNotEmpty) {
          _farmerNames[fasal.farmerPhone] = fasal.farmerName;
        }
      }

      await _loadFarmerProfilePics();

      for (final deal in data) {
        final operatorPhone = deal.operatorPhone;
        if (!_operatorProfilePics.containsKey(operatorPhone)) {
          final pic = await _getOperatorProfilePic(operatorPhone);
          if (pic != null) _operatorProfilePics[operatorPhone] = pic;
        }
        if (!_operatorNames.containsKey(operatorPhone)) {
          String operatorName = '';
          final regex = RegExp(r'Operator: (.+?)(?:\n|$)');
          final match = regex.firstMatch(deal.notes);
          if (match != null) operatorName = match.group(1)!;
          if (operatorName.isEmpty) {
            operatorName = _t('Operator', 'آپریٹر', 'Operator');
          }
          _operatorNames[operatorPhone] = operatorName;
        }
      }

      if (mounted) {
        setState(() {
          _deals = data;
          _filteredDeals = List.from(data);
          _allReviews = reviews;
          _allFasals = fasals;
          _isLoading = false;
        });
        _filterDeals();
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Error: ${e.toString()}', _red);
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadFarmerProfilePics() async {
    final farmerPhones = _allFasals.map((f) => f.farmerPhone).toSet();
    for (final phone in farmerPhones) {
      final picPath = await ProfilePicManager.loadPathForRole('farmer', phone);
      if (picPath != null) {
        _farmerProfilePics[phone] = picPath;
      }
    }
  }

  String _t(String en, String ur, String roman) {
    if (widget.isUrdu) return ur;
    if (widget.isRoman) return roman;
    return en;
  }

  bool get _isUrdu => widget.isUrdu;

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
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

  String _getFullDateTime(DateTime date) =>
      '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

  String _getRatingText(double rating) {
    if (widget.isUrdu) {
      if (rating <= 1.5) return 'بری';
      if (rating <= 2.5) return 'ٹھیک';
      if (rating <= 3.5) return 'اچھا';
      if (rating <= 4.5) return 'بہت اچھا';
      return 'شاندار';
    } else if (widget.isRoman) {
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
    if (_farmerNames.containsKey(phone) && _farmerNames[phone]!.isNotEmpty) {
      return _farmerNames[phone]!;
    }
    return _t('Farmer', 'کسان', 'Kisan');
  }

  String? _getFarmerProfilePic(String phone) => _farmerProfilePics[phone];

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

  String _getCropNameForDeal(int? fasalInfoId) {
    if (fasalInfoId == null) {
      return _getDisplayCrop(
        _t('Deleted Crop', 'حذف شدہ فصل', 'Deleted Fasal'),
      );
    }
    final fasal = _allFasals.firstWhere(
      (f) => f.id == fasalInfoId,
      orElse: () => FasalInfoData(
        id: 0,
        farmerPhone: '',
        farmerName: '',
        cropType: _t('Deleted Crop', 'حذف شدہ فصل', 'Deleted Fasal'),
        acres: 0,
        readyPercent: 0,
        location: '',
        photoPath: null,
        notes: '',
        isAvailable: false,
        isDeleted: true,
        deletedAt: null,
        updatedAt: DateTime.now(),
      ),
    );
    return _getDisplayCrop(fasal.cropType);
  }

  FasalInfoData? _getCropDetails(int? fasalInfoId) {
    if (fasalInfoId == null) return null;
    try {
      return _allFasals.firstWhere((f) => f.id == fasalInfoId);
    } catch (e) {
      return null;
    }
  }

  bool _hasFarmerReviewedOperator(String operatorPhone) => _allReviews.any(
    (r) => r.fromPhone == widget.farmerPhone && r.toPhone == operatorPhone,
  );

  Review? _getFarmerReviewForOperator(String operatorPhone) {
    try {
      return _allReviews.firstWhere(
        (r) => r.fromPhone == widget.farmerPhone && r.toPhone == operatorPhone,
      );
    } catch (e) {
      return null;
    }
  }

  List<Review> _getAllReviewsAboutOperator(String operatorPhone) =>
      _allReviews.where((r) => r.toPhone == operatorPhone).toList();

  List<Review> _getReviewsFromOperatorsToFarmer() => _allReviews
      .where((r) => r.toPhone == widget.farmerPhone && r.fromRole == 'operator')
      .toList();

  void _showSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            fontSize: 13,
            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
          ),
        ),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ─── Info row used inside bottom sheets ───────────────────
  Widget _infoRow(
    IconData icon,
    String label,
    String value,
    bool isDark,
    bool isUrdu,
  ) {
    final iconBox = Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: _orange.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 18, color: _orange),
    );

    final labelText = Text(
      label,
      style: TextStyle(
        fontSize: 11,
        color: Colors.grey[500],
        fontWeight: FontWeight.w500,
        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
      ),
    );

    // Phone numbers always LTR
    final isPhoneValue = icon == Icons.phone_rounded || value.contains('+');

    final valueText = Text(
      value,
      textDirection: isPhoneValue ? TextDirection.ltr : null,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: isDark ? Colors.white : Colors.black,
        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
      ),
      textAlign: isUrdu ? TextAlign.right : TextAlign.left,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: isUrdu
            ? [
                Expanded(child: valueText),
                const SizedBox(width: 10),
                labelText,
                const SizedBox(width: 10),
                iconBox,
              ]
            : [
                iconBox,
                const SizedBox(width: 10),
                SizedBox(width: 70, child: labelText),
                const SizedBox(width: 10),
                Expanded(child: valueText),
              ],
      ),
    );
  }

  // ─── Review stars widget ───────────────────────────────────
  Widget _buildStars(double rating, {double size = 14}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        if (i < rating.floor()) {
          return Icon(Icons.star_rounded, size: size, color: _amber);
        } else if (i < rating && rating % 1 > 0) {
          return Icon(Icons.star_half_rounded, size: size, color: _amber);
        }
        return Icon(
          Icons.star_outline_rounded,
          size: size,
          color: _amber.withValues(alpha: 0.4),
        );
      }),
    );
  }

  // ─── Rating badge ──────────────────────────────────────────
  Widget _ratingBadge(double rating) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: _amber.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(
      _getRatingText(rating),
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w600,
        color: _amber,
        fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
      ),
    ),
  );

  // ─── Crop tag ──────────────────────────────────────────────
  Widget _cropTag(String cropName, bool isCropDeleted) {
    final color = isCropDeleted ? _red : _green;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: _isUrdu
            ? [
                Text(
                  cropName,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: color,
                    fontFamily: 'NotoNastaliqUrdu',
                  ),
                ),
                const SizedBox(width: 5),
                Icon(Icons.grass_rounded, size: 13, color: color),
              ]
            : [
                Icon(Icons.grass_rounded, size: 13, color: color),
                const SizedBox(width: 5),
                Text(
                  cropName,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: color,
                    fontFamily: widget.isRoman ? null : null,
                  ),
                ),
              ],
      ),
    );
  }

  // ─── Comment bubble ────────────────────────────────────────
  Widget _commentBubble(String comment, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[850] : const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: _isUrdu
            ? [
                Expanded(
                  child: Text(
                    comment,
                    style: TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: isDark ? Colors.grey[300] : Colors.grey[700],
                      fontFamily: 'NotoNastaliqUrdu',
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.format_quote_rounded,
                  size: 14,
                  color: Colors.grey[400],
                ),
              ]
            : [
                Icon(
                  Icons.format_quote_rounded,
                  size: 14,
                  color: Colors.grey[400],
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    comment,
                    style: TextStyle(
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      color: isDark ? Colors.grey[300] : Colors.grey[700],
                    ),
                  ),
                ),
              ],
      ),
    );
  }

  // ─── Person row (avatar + name + phone) ───────────────────
  Widget _personRow({
    required String? pic,
    required String name,
    required String phone,
    required bool isDark,
    double avatarSize = 50,
  }) {
    final avatar = PersonPhotoHelper.avatar(
      photoPath: pic,
      name: name,
      color: _orange,
      size: avatarSize,
      fontSize: avatarSize * 0.35,
    );

    final nameCol = Expanded(
      child: Column(
        crossAxisAlignment: _isUrdu
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black,
              fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
            ),
          ),
          const SizedBox(height: 3),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              phone.getDisplayPhone(),
              style: TextStyle(fontSize: 13, color: Colors.grey[500]),
            ),
          ),
        ],
      ),
    );

    return Row(
      children: _isUrdu
          ? [nameCol, const SizedBox(width: 14), avatar]
          : [avatar, const SizedBox(width: 14), nameCol],
    );
  }

  // ════════════════════════════════════════════════════════════
  // FARMER INFO BOTTOM SHEET
  // ════════════════════════════════════════════════════════════

  void _showFarmerInfo(
    String farmerPhone,
    String farmerName,
    FasalInfoData? crop,
    String? pic,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Directionality(
        textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 30),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),

              // Header badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _orange.withValues(alpha: 0.2)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: _isUrdu
                      ? [
                          Text(
                            _t(
                              'Farmer Information',
                              'کسان کی معلومات',
                              'Kisan Ki Maloomat',
                            ),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _orange,
                              fontFamily: 'NotoNastaliqUrdu',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Icon(Icons.person_rounded, color: _orange, size: 20),
                        ]
                      : [
                          Icon(Icons.person_rounded, color: _orange, size: 20),
                          const SizedBox(width: 10),
                          Text(
                            _t(
                              'Farmer Information',
                              'کسان کی معلومات',
                              'Kisan Ki Maloomat',
                            ),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _orange,
                            ),
                          ),
                        ],
                ),
              ),
              const SizedBox(height: 20),

              _personRow(
                pic: pic,
                name: farmerName,
                phone: farmerPhone,
                isDark: isDark,
              ),

              if (crop != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _orange.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _orange.withValues(alpha: 0.15)),
                  ),
                  child: Column(
                    crossAxisAlignment: _isUrdu
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: _isUrdu
                            ? [
                                Text(
                                  _t(
                                    'Crop Details',
                                    'فصل کی تفصیلات',
                                    'Fasal Ki Tafseelat',
                                  ),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: _orange,
                                    fontFamily: 'NotoNastaliqUrdu',
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.agriculture_rounded,
                                  color: _orange,
                                  size: 18,
                                ),
                              ]
                            : [
                                Icon(
                                  Icons.agriculture_rounded,
                                  color: _orange,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _t(
                                    'Crop Details',
                                    'فصل کی تفصیلات',
                                    'Fasal Ki Tafseelat',
                                  ),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: _orange,
                                  ),
                                ),
                              ],
                      ),
                      const SizedBox(height: 10),
                      _infoRow(
                        Icons.grass_rounded,
                        _t('Crop', 'فصل', 'Fasal'),
                        _getDisplayCrop(crop.cropType),
                        isDark,
                        _isUrdu,
                      ),
                      _infoRow(
                        Icons.crop_square_rounded,
                        _t('Acres', 'ایکڑ', 'Acre'),
                        crop.acres.toStringAsFixed(1),
                        isDark,
                        _isUrdu,
                      ),
                      _infoRow(
                        Icons.percent_rounded,
                        _t('Ready %', 'تیاری %', 'Tayari %'),
                        '${crop.readyPercent.toInt()}%',
                        isDark,
                        _isUrdu,
                      ),
                      _infoRow(
                        Icons.location_on_rounded,
                        _t('Location', 'مقام', 'Muqam'),
                        crop.location,
                        isDark,
                        _isUrdu,
                      ),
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
                    backgroundColor: _orange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    _t('Close', 'بند کریں', 'Band Karein'),
                    style: TextStyle(
                      fontSize: 15,
                      fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // OPERATOR REVIEWS BOTTOM SHEET
  // ════════════════════════════════════════════════════════════

  void _showOperatorReviews(String operatorPhone) {
    final allReviews = _getAllReviewsAboutOperator(operatorPhone);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final double avgRating = allReviews.isEmpty
        ? 0
        : allReviews.fold(0.0, (s, r) => s + r.rating) / allReviews.length;
    final operatorPic = _operatorProfilePics[operatorPhone];
    final operatorName =
        _operatorNames[operatorPhone] ?? _t('Operator', 'آپریٹر', 'Operator');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, sc) => Directionality(
          textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
            ),
            child: Column(
              children: [
                // Handle
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),

                // Operator header card
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [_orange, _orange.withValues(alpha: 0.8)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: _orange.withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: _isUrdu
                          ? [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      operatorName,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Directionality(
                                      textDirection: TextDirection.ltr,
                                      child: Text(
                                        operatorPhone.getDisplayPhone(),
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Colors.white70,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 14),
                              PersonPhotoHelper.avatar(
                                photoPath: operatorPic,
                                name: operatorName,
                                color: _orange,
                                size: 54,
                                fontSize: 18,
                              ),
                            ]
                          : [
                              PersonPhotoHelper.avatar(
                                photoPath: operatorPic,
                                name: operatorName,
                                color: _orange,
                                size: 54,
                                fontSize: 18,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      operatorName,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Directionality(
                                      textDirection: TextDirection.ltr,
                                      child: Text(
                                        operatorPhone.getDisplayPhone(),
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Colors.white70,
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

                // Premium Reviews Breakdown
                if (allReviews.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _amber.withValues(alpha: 0.2),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _amber.withValues(alpha: 0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Column(
                            children: [
                              Text(
                                avgRating.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontSize: 36,
                                  fontWeight: FontWeight.bold,
                                  color: _amber,
                                ),
                              ),
                              _buildStars(avgRating, size: 14),
                              const SizedBox(height: 4),
                              Text(
                                '${allReviews.length} ${_t('Reviews', 'جائزے', 'Reviews')}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Column(
                              children: List.generate(5, (index) {
                                final starCount = 5 - index;
                                final count = allReviews
                                    .where((r) => r.rating.round() == starCount)
                                    .length;
                                final percent = allReviews.isEmpty
                                    ? 0.0
                                    : count / allReviews.length;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Row(
                                    children: [
                                      Text(
                                        '$starCount',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[600],
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(
                                        Icons.star_rounded,
                                        size: 12,
                                        color: _amber,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                          child: LinearProgressIndicator(
                                            value: percent,
                                            minHeight: 6,
                                            backgroundColor: isDark
                                                ? Colors.grey[800]
                                                : Colors.grey[200],
                                            valueColor:
                                                const AlwaysStoppedAnimation<
                                                  Color
                                                >(_amber),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 12),
                Divider(height: 1, color: Colors.grey.withValues(alpha: 0.12)),
                const SizedBox(height: 4),

                // Section label
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: _isUrdu
                        ? [
                            Text(
                              _t('All Reviews', 'تمام جائزے', 'Tamam Reviews'),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.black,
                                fontFamily: 'NotoNastaliqUrdu',
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.comment_rounded,
                              size: 18,
                              color: _orange,
                            ),
                          ]
                        : [
                            Icon(
                              Icons.comment_rounded,
                              size: 18,
                              color: _orange,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _t('All Reviews', 'تمام جائزے', 'Tamam Reviews'),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.black,
                              ),
                            ),
                          ],
                  ),
                ),

                Expanded(
                  child: allReviews.isEmpty
                      ? _buildEmptyReviews()
                      : ListView.builder(
                          controller: sc,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: allReviews.length,
                          itemBuilder: (context, index) {
                            final rev = allReviews[index];
                            final farmerName = _getFarmerNameByPhone(
                              rev.fromPhone,
                            );
                            final farmerProfilePic = _getFarmerProfilePic(
                              rev.fromPhone,
                            );
                            final cropName = _getCropNameForDeal(
                              _deals
                                  .firstWhere(
                                    (d) =>
                                        d.operatorPhone == operatorPhone &&
                                        d.farmerPhone == rev.fromPhone,
                                    orElse: () => _deals.first,
                                  )
                                  .fasalInfoId,
                            );
                            final isCropDeleted = cropName.contains('Deleted');
                            final cropDetails = _getCropDetails(
                              _deals
                                  .firstWhere(
                                    (d) =>
                                        d.operatorPhone == operatorPhone &&
                                        d.farmerPhone == rev.fromPhone,
                                    orElse: () => _deals.first,
                                  )
                                  .fasalInfoId,
                            );

                            return GestureDetector(
                              onTap: () => _showFarmerInfo(
                                rev.fromPhone,
                                farmerName,
                                cropDetails,
                                farmerProfilePic,
                              ),
                              child: _buildReviewCard(
                                rev: rev,
                                name: farmerName,
                                pic: farmerProfilePic,
                                cropName: cropName,
                                isCropDeleted: isCropDeleted,
                                accentColor: _orange,
                                isDark: isDark,
                              ),
                            );
                          },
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

  // ════════════════════════════════════════════════════════════
  // OPERATOR REVIEWS FOR FARMER BOTTOM SHEET
  // ════════════════════════════════════════════════════════════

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
          textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
            ),
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),

                // Header card — green
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [_green, _green.withValues(alpha: 0.8)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: _green.withValues(alpha: 0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: _isUrdu
                          ? [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      _t(
                                        'Reviews from Operators',
                                        'آپریٹرز کے جائزے',
                                        'Operators Ke Reviews',
                                      ),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${myReviews.length} ${_t('Reviews', 'جائزے', 'Reviews')}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 14),
                              PersonPhotoHelper.avatar(
                                photoPath: _widgetProfilePicPath,
                                name: _t('Farmer', 'کسان', 'Kisan'),
                                color: _green,
                                size: 50,
                                fontSize: 16,
                              ),
                            ]
                          : [
                              PersonPhotoHelper.avatar(
                                photoPath: _widgetProfilePicPath,
                                name: _t('Farmer', 'کسان', 'Kisan'),
                                color: _green,
                                size: 50,
                                fontSize: 16,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _t(
                                        'Reviews from Operators',
                                        'آپریٹرز کے جائزے',
                                        'Operators Ke Reviews',
                                      ),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${myReviews.length} ${_t('Reviews', 'جائزے', 'Reviews')}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                    ),
                  ),
                ), // Added missing closing parenthesis for Padding
                // Premium Reviews Breakdown for Farmer
                if (myReviews.isNotEmpty) ...[
                  Builder(
                    builder: (context) {
                      final avg =
                          myReviews.fold(0.0, (s, r) => s + r.rating) /
                          myReviews.length;
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF2A2A2A)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _amber.withValues(alpha: 0.2),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _amber.withValues(alpha: 0.05),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Column(
                                children: [
                                  Text(
                                    avg.toStringAsFixed(1),
                                    style: const TextStyle(
                                      fontSize: 36,
                                      fontWeight: FontWeight.bold,
                                      color: _amber,
                                    ),
                                  ),
                                  _buildStars(avg, size: 14),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${myReviews.length} ${_t('Reviews', 'جائزے', 'Reviews')}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[500],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                child: Column(
                                  children: List.generate(5, (index) {
                                    final starCount = 5 - index;
                                    final count = myReviews
                                        .where(
                                          (r) => r.rating.round() == starCount,
                                        )
                                        .length;
                                    final percent = myReviews.isEmpty
                                        ? 0.0
                                        : count / myReviews.length;
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: Row(
                                        children: [
                                          Text(
                                            '$starCount',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[600],
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          const Icon(
                                            Icons.star_rounded,
                                            size: 12,
                                            color: _amber,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              child: LinearProgressIndicator(
                                                value: percent,
                                                minHeight: 6,
                                                backgroundColor: isDark
                                                    ? Colors.grey[800]
                                                    : Colors.grey[200],
                                                valueColor:
                                                    const AlwaysStoppedAnimation<
                                                      Color
                                                    >(_amber),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],

                const SizedBox(height: 12),
                Divider(height: 1, color: Colors.grey.withValues(alpha: 0.12)),

                Expanded(
                  child: myReviews.isEmpty
                      ? _buildEmptyReviews()
                      : ListView.builder(
                          controller: sc,
                          padding: const EdgeInsets.all(16),
                          itemCount: myReviews.length,
                          itemBuilder: (context, index) {
                            final rev = myReviews[index];
                            final operatorName =
                                _operatorNames[rev.fromPhone] ??
                                _t('Operator', 'آپریٹر', 'Operator');
                            final operatorPic =
                                _operatorProfilePics[rev.fromPhone];
                            final cropName = _getCropNameForDeal(
                              _deals
                                  .firstWhere(
                                    (d) => d.operatorPhone == rev.fromPhone,
                                    orElse: () => _deals.first,
                                  )
                                  .fasalInfoId,
                            );
                            final isCropDeleted = cropName.contains('Deleted');

                            return _buildReviewCard(
                              rev: rev,
                              name: operatorName,
                              pic: operatorPic,
                              cropName: cropName,
                              isCropDeleted: isCropDeleted,
                              accentColor: _green,
                              isDark: isDark,
                            );
                          },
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

  // ─── Shared review card ────────────────────────────────────
  Widget _buildReviewCard({
    required Review rev,
    required String name,
    required String? pic,
    required String cropName,
    required bool isCropDeleted,
    required Color accentColor,
    required bool isDark,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: _isUrdu
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            // Person row + date
            Row(
              children: _isUrdu
                  ? [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _formatDate(rev.createdAt),
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey[500],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          name,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black,
                            fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ),
                      const SizedBox(width: 10),
                      _avatar(pic, name, 44, accentColor),
                    ]
                  : [
                      _avatar(pic, name, 44, accentColor),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          name,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _formatDate(rev.createdAt),
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey[500],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
            ),
            const SizedBox(height: 10),

            // Phone
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                mainAxisAlignment: _isUrdu
                    ? MainAxisAlignment.end
                    : MainAxisAlignment.start,
                children: [
                  Icon(Icons.phone_rounded, size: 12, color: Colors.grey[500]),
                  const SizedBox(width: 4),
                  Text(
                    rev.fromPhone.getDisplayPhone(),
                    style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Crop tag + stars row
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: _isUrdu ? WrapAlignment.end : WrapAlignment.start,
              children: [
                _cropTag(cropName, isCropDeleted),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildStars(rev.rating),
                    const SizedBox(width: 6),
                    _ratingBadge(rev.rating),
                  ],
                ),
              ],
            ),

            if (rev.comment.isNotEmpty) ...[
              const SizedBox(height: 10),
              _commentBubble(rev.comment, isDark),
            ],

            const SizedBox(height: 6),
            Align(
              alignment: _isUrdu ? Alignment.centerLeft : Alignment.centerRight,
              child: Text(
                _getFullDateTime(rev.createdAt),
                style: TextStyle(fontSize: 10, color: Colors.grey[400]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _avatar(String? pic, String name, double size, Color accent) {
    return PersonPhotoHelper.avatar(
      photoPath: pic,
      name: name,
      color: accent,
      size: size,
      fontSize: size * 0.35,
    );
  }

  Widget _buildEmptyReviews() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.star_outline_rounded, size: 56, color: Colors.grey[300]),
          const SizedBox(height: 14),
          Text(
            _t(
              'No reviews yet',
              'ابھی کوئی جائزہ نہیں',
              'Abhi koi review nahi',
            ),
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey[400],
              fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
            ),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // DELETE DEAL
  // ════════════════════════════════════════════════════════════

  Future<void> _deleteDeal(Deal deal) async {
    final relatedReviews = _allReviews
        .where(
          (r) =>
              r.fromPhone == deal.farmerPhone &&
                  r.toPhone == deal.operatorPhone ||
              r.fromPhone == deal.operatorPhone &&
                  r.toPhone == deal.farmerPhone,
        )
        .toList();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          _t('Delete Deal', 'سودا حذف کریں', 'Deal Hatao'),
          style: TextStyle(
            fontSize: 16,
            fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _t(
                'Are you sure?',
                'کیا آپ یقین رکھتے ہیں؟',
                'Kya aap sure hain?',
              ),
              style: TextStyle(
                fontSize: 14,
                fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
              ),
            ),
            if (relatedReviews.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _red.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, size: 16, color: _red),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _t(
                          '⚠️ This will also delete ${relatedReviews.length} review(s)!',
                          '⚠️ اس سے ${relatedReviews.length} جائزے بھی حذف ہو جائیں گے!',
                          '⚠️ Is se ${relatedReviews.length} reviews bhi delete ho jayenge!',
                        ),
                        style: TextStyle(fontSize: 12, color: _red),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_t('Cancel', 'منسوخ', 'Cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _red,
              foregroundColor: Colors.white,
            ),
            child: Text(_t('Delete', 'حذف', 'Delete')),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        _lastDeletedDeal = deal;
        _lastDeletedReviews = relatedReviews;

        for (final review in relatedReviews) {
          await appDatabase.deleteReview(review.id);
        }
        await appDatabase.deleteDeal(deal.id);
        await _load();
        dataSyncNotifier.notifyDataChanged(screenName: 'MyDealsScreen');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                _t('Deal deleted', 'سودا حذف ہو گیا', 'Deal delete ho gaya'),
                style: TextStyle(
                  fontSize: 13,
                  fontFamily: widget.isUrdu ? 'NotoNastaliqUrdu' : null,
                ),
              ),
              action: SnackBarAction(
                label: _t('UNDO', 'واپس', 'UNDO'),
                onPressed: _undoDelete,
                textColor: _orange,
              ),
              duration: const Duration(seconds: 5),
              behavior: SnackBarBehavior.floating,
            ),
          );
          _undoTimer?.cancel();
          _undoTimer = Timer(const Duration(seconds: 5), () {
            if (mounted) {
              _lastDeletedDeal = null;
              _lastDeletedReviews = null;
            }
          });
        }
      } catch (e) {
        _showSnackBar(_t('Error deleting deal', 'خرابی', 'Error'), _red);
      }
    }
  }

  Future<void> _undoDelete() async {
    if (_lastDeletedDeal == null) return;
    try {
      await appDatabase.insertDeal(
        DealsCompanion(
          operatorPhone: Value(_lastDeletedDeal!.operatorPhone),
          farmerPhone: Value(_lastDeletedDeal!.farmerPhone),
          fasalInfoId: Value(_lastDeletedDeal!.fasalInfoId),
          status: Value(_lastDeletedDeal!.status),
          notes: Value(_lastDeletedDeal!.notes),
          cropType: Value(_lastDeletedDeal!.cropType),
          acres: Value(_lastDeletedDeal!.acres),
          location: Value(_lastDeletedDeal!.location),
          readyPercent: Value(_lastDeletedDeal!.readyPercent),
          offerPrice: Value(_lastDeletedDeal!.offerPrice),
          farmerName: Value(_lastDeletedDeal!.farmerName),
          message: Value(_lastDeletedDeal!.message),
          createdAt: Value(_lastDeletedDeal!.createdAt),
        ),
      );
      if (_lastDeletedReviews != null) {
        for (final review in _lastDeletedReviews!) {
          await appDatabase.insertReview(
            ReviewsCompanion(
              fromPhone: Value(review.fromPhone),
              toPhone: Value(review.toPhone),
              fromRole: Value(review.fromRole),
              rating: Value(review.rating),
              comment: Value(review.comment),
              createdAt: Value(review.createdAt),
            ),
          );
        }
      }
      await _load();
      dataSyncNotifier.notifyDataChanged(screenName: 'MyDealsScreen');
      _showSnackBar(
        _t('Deal restored!', 'سودا واپس آ گیا!', 'Deal wapas aa gaya!'),
        _green,
      );
    } catch (e) {
      _showSnackBar(_t('Error restoring deal', 'خرابی', 'Error'), _red);
    } finally {
      _lastDeletedDeal = null;
      _lastDeletedReviews = null;
      _undoTimer?.cancel();
    }
  }

  // ════════════════════════════════════════════════════════════
  // GIVE / EDIT REVIEW DIALOG
  // ════════════════════════════════════════════════════════════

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
    final operatorName =
        _operatorNames[deal.operatorPhone] ??
        _t('Operator', 'آپریٹر', 'Operator');
    final operatorPic = _operatorProfilePics[deal.operatorPhone];

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setS) => Directionality(
          textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: AlertDialog(
            backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                _avatar(operatorPic, operatorName, 44, _green),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: _isUrdu
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEditing
                            ? _t(
                                'Edit Review',
                                'جائزہ ترمیم کریں',
                                'Review Tarmeem Karein',
                              )
                            : _t('Give Review', 'جائزہ دیں', 'Review Dein'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black,
                          fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
                        ),
                      ),
                      Text(
                        operatorName,
                        style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _cropTag(cropName, false),
                const SizedBox(height: 10),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    deal.operatorPhone.getDisplayPhone(),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _t('Rating', 'ریٹنگ', 'Rating'),
                  style: TextStyle(
                    fontSize: 14,
                    fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    5,
                    (i) => GestureDetector(
                      onTap: () => setS(() => rating = i + 1.0),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Icon(
                          i < rating
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: _amber,
                          size: 34,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                VoiceTextField(
                  onChanged: (v) => comment = v,
                  maxLines: 3,
                  textAlign: _isUrdu ? TextAlign.right : TextAlign.left,
                  controller: TextEditingController(text: comment),
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: _t(
                      'Write your review...',
                      'اپنا جائزہ لکھیں...',
                      'Apna review likhein...',
                    ),
                    hintStyle: TextStyle(fontSize: 12, color: Colors.grey[400]),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: Colors.grey.withValues(alpha: 0.3),
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(_t('Cancel', 'منسوخ', 'Cancel')),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context);
                  if (isEditing && existingReviewId != null) {
                    await appDatabase.updateReview(
                      ReviewsCompanion(
                        id: Value(existingReviewId),
                        fromPhone: Value(widget.farmerPhone),
                        toPhone: Value(deal.operatorPhone),
                        fromRole: const Value('farmer'),
                        rating: Value(rating),
                        comment: Value(comment),
                        createdAt: Value(DateTime.now()),
                      ),
                    );
                  } else {
                    await appDatabase.insertReview(
                      ReviewsCompanion(
                        fromPhone: Value(widget.farmerPhone),
                        toPhone: Value(deal.operatorPhone),
                        fromRole: const Value('farmer'),
                        rating: Value(rating),
                        comment: Value(comment),
                        createdAt: Value(DateTime.now()),
                      ),
                    );
                  }
                  await _load();
                  dataSyncNotifier.notifyDataChanged(
                    screenName: 'MyDealsScreen',
                  );
                  _showSnackBar(
                    isEditing
                        ? _t(
                            'Review updated!',
                            'جائزہ اپ ڈیٹ!',
                            'Review updated!',
                          )
                        : _t(
                            'Review submitted!',
                            'جائزہ جمع!',
                            'Review submitted!',
                          ),
                    _green,
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(_t('Submit', 'جمع', 'Submit')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // UPDATE DEAL STATUS
  // ════════════════════════════════════════════════════════════

  Future<void> _update(int id, String status) async {
    final deal = _deals.firstWhere((d) => d.id == id);
    await appDatabase.updateDeal(
      DealsCompanion(
        id: Value(deal.id),
        operatorPhone: Value(deal.operatorPhone),
        farmerPhone: Value(deal.farmerPhone),
        fasalInfoId: Value(deal.fasalInfoId),
        status: Value(status),
        notes: Value(deal.notes),
        cropType: Value(deal.cropType),
        acres: Value(deal.acres),
        location: Value(deal.location),
        readyPercent: Value(deal.readyPercent),
        offerPrice: Value(deal.offerPrice),
        farmerName: Value(deal.farmerName),
        message: Value(deal.message),
      ),
    );

    if (status == 'accepted') {
      await DealHelper.createJobFromDeal(deal.copyWith(status: status));
    }

    await _load();
    dataSyncNotifier.notifyDataChanged(screenName: 'MyDealsScreen');
    _showSnackBar(
      status == 'accepted'
          ? _t(
              'Deal accepted! Job created for operator.',
              'سودا قبول! آپریٹر کے لیے کام بن گیا۔',
              'Deal qabool! Operator ke liye kaam ban gaya.',
            )
          : _t('Deal rejected', 'سودا مسترد', 'Deal reject'),
      status == 'accepted' ? _green : _red,
    );
  }

  List<Deal> get _filteredByStatus =>
      _deals.where((d) => d.status == _tab).toList();

  String _parsePriceFromNotes(String notes) {
    final regex = RegExp(r'Price: Rs (\d+)');
    final match = regex.firstMatch(notes);
    if (match != null) return match.group(1)!;
    return '0';
  }

  // ════════════════════════════════════════════════════════════
  // COUNTER OFFER DIALOG
  // ════════════════════════════════════════════════════════════

  void _showCounterOfferDialog(Deal deal) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final priceStr = deal.offerPrice > 0
        ? deal.offerPrice.toStringAsFixed(0)
        : _parsePriceFromNotes(deal.notes);
    final TextEditingController priceCtrl = TextEditingController(
      text: priceStr,
    );
    final TextEditingController msgCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Icon(Icons.handshake_rounded, color: _orange),
              const SizedBox(width: 8),
              Text(
                _t('Counter Offer', 'جوابی پیشکش', 'Counter Offer'),
                style: TextStyle(
                  fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: priceCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: _t(
                    'New Price (Rs)',
                    'نئی قیمت (روپے)',
                    'Nai Qeemat (Rs)',
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(Icons.attach_money_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: msgCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: _t(
                    'Message to Operator',
                    'آپریٹر کے لیے پیغام',
                    'Operator ke liye paigham',
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(Icons.message_rounded),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                _t('Cancel', 'منسوخ', 'Cancel'),
                style: const TextStyle(color: Colors.grey),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                final newPrice =
                    double.tryParse(priceCtrl.text) ?? deal.offerPrice;
                final newMsg =
                    "${_t('Farmer:', 'کسان:', 'Farmer:')} ${msgCtrl.text}";

                await appDatabase.updateDeal(
                  DealsCompanion(
                    id: Value(deal.id),
                    operatorPhone: Value(deal.operatorPhone),
                    farmerPhone: Value(deal.farmerPhone),
                    fasalInfoId: Value(deal.fasalInfoId),
                    status: const Value('pending'),
                    notes: Value(deal.notes),
                    cropType: Value(deal.cropType),
                    acres: Value(deal.acres),
                    location: Value(deal.location),
                    readyPercent: Value(deal.readyPercent),
                    offerPrice: Value(newPrice),
                    farmerName: Value(deal.farmerName),
                    message: Value(newMsg),
                  ),
                );
                await _load();
                dataSyncNotifier.notifyDataChanged(screenName: 'MyDealsScreen');
                if (mounted) {
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  _showSnackBar(
                    _t(
                      'Counter offer sent!',
                      'جوابی پیشکش بھیج دی گئی!',
                      'Counter offer sent!',
                    ),
                    _green,
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _orange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                _t('Send', 'بھیجیں', 'Bhejein'),
                style: TextStyle(
                  fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════
  // BUILD
  // ════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filteredByStatus = _filteredByStatus;
    final dealsToShow = _searchQuery.isEmpty
        ? filteredByStatus
        : _filteredDeals.where((d) => d.status == _tab).toList();
    final operatorReviewsCount = _getReviewsFromOperatorsToFarmer().length;

    final bg = isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF6F3EE);

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: bg,
        body: Directionality(
          textDirection: _isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: Column(
            children: [
              // ── Search bar ───────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF2A2A2D) : Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: VoiceTextField(
                    controller: _searchController,
                    onChanged: (value) {
                      _searchQuery = value;
                      _filterDeals();
                    },
                    textAlign: _isUrdu ? TextAlign.right : TextAlign.left,
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                    decoration: InputDecoration(
                      hintText: _t(
                        'Search by operator name or phone...',
                        'آپریٹر کے نام یا فون سے تلاش کریں...',
                        'Operator ke naam ya phone se talash karein...',
                      ),
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[400],
                        fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: _orange,
                        size: 22,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                Icons.clear_rounded,
                                color: Colors.grey[400],
                                size: 20,
                              ),
                              onPressed: () {
                                _searchController.clear();
                                _searchQuery = '';
                                _filterDeals();
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
              ),

              // ── Tab bar + reviews button ─────────────────
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    _buildTab(
                      'pending',
                      _t('Pending', 'زیر التواء', 'Pending'),
                      _deals.where((d) => d.status == 'pending').length,
                      isDark,
                    ),
                    const SizedBox(width: 6),
                    _buildTab(
                      'accepted',
                      _t('Accepted', 'منظور', 'Accepted'),
                      _deals.where((d) => d.status == 'accepted').length,
                      isDark,
                    ),
                    const SizedBox(width: 6),
                    _buildTab(
                      'rejected',
                      _t('Rejected', 'مسترد', 'Rejected'),
                      _deals.where((d) => d.status == 'rejected').length,
                      isDark,
                    ),
                    const SizedBox(width: 6),
                    // Reviews button
                    GestureDetector(
                      onTap: _showOperatorReviewsForFarmer,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [_green, _green.withValues(alpha: 0.8)],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: _green.withValues(alpha: 0.2),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.star_rate_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                            if (operatorReviewsCount > 0) ...[
                              const SizedBox(height: 2),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '$operatorReviewsCount',
                                  style: const TextStyle(
                                    fontSize: 9,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Deal list ────────────────────────────────
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _load,
                  color: _orange,
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : dealsToShow.isEmpty
                      ? _buildEmptyState()
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: dealsToShow.length,
                          itemBuilder: (context, index) =>
                              _buildDealCard(dealsToShow[index], isDark),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Empty state ───────────────────────────────────────────
  Widget _buildEmptyState() {
    final icon = _tab == 'pending'
        ? Icons.hourglass_empty_rounded
        : _tab == 'accepted'
        ? Icons.check_circle_outline_rounded
        : Icons.cancel_outlined;
    final label = _tab == 'pending'
        ? _t(
            'No pending deals',
            'کوئی زیر التواء سودا نہیں',
            'Koi pending deal nahi',
          )
        : _tab == 'accepted'
        ? _t(
            'No accepted deals',
            'کوئی منظور شدہ سودا نہیں',
            'Koi accepted deal nahi',
          )
        : _t(
            'No rejected deals',
            'کوئی مسترد شدہ سودا نہیں',
            'Koi rejected deal nahi',
          );

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _orange.withValues(alpha: 0.06),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 52, color: _orange.withValues(alpha: 0.35)),
          ),
          const SizedBox(height: 16),
          Text(
            label,
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey[500],
              fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Deal card ─────────────────────────────────────────────
  Widget _buildDealCard(Deal deal, bool isDark) {
    final statusColor = deal.status == 'accepted'
        ? _green
        : deal.status == 'rejected'
        ? _red
        : _orange;
    final allReviews = _getAllReviewsAboutOperator(deal.operatorPhone);
    final hasReviewed = _hasFarmerReviewedOperator(deal.operatorPhone);
    final farmerReview = _getFarmerReviewForOperator(deal.operatorPhone);
    final cropName = _getCropNameForDeal(deal.fasalInfoId);
    final isCropDeleted = cropName.contains('Deleted');
    final operatorName =
        _operatorNames[deal.operatorPhone] ??
        _t('Operator', 'آپریٹر', 'Operator');
    final operatorPic = _operatorProfilePics[deal.operatorPhone];
    final price = deal.offerPrice > 0
        ? deal.offerPrice.toStringAsFixed(0)
        : _parsePriceFromNotes(deal.notes);

    return Dismissible(
      key: Key(deal.id.toString()),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: _red,
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.delete_rounded, color: Colors.white, size: 26),
            const SizedBox(height: 4),
            Text(
              _t('Delete', 'حذف', 'Delete'),
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ],
        ),
      ),
      confirmDismiss: (_) async {
        _deleteDeal(deal);
        return false;
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: statusColor.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
          border: Border.all(
            color: statusColor.withValues(alpha: 0.2),
            width: 1.2,
          ),
        ),
        child: Column(
          children: [
            // ── Colored top strip ────────────────────────
            Container(
              height: 4,
              decoration: BoxDecoration(
                color: statusColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Operator row ─────────────────────────
                  Row(
                    children: [
                      // Avatar
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: statusColor.withValues(alpha: 0.25),
                            width: 1.5,
                          ),
                        ),
                        child: ClipOval(
                          child: operatorPic != null
                              ? (operatorPic.startsWith('http://') ||
                                        operatorPic.startsWith('https://')
                                    ? Image.network(
                                        operatorPic,
                                        fit: BoxFit.cover,
                                        width: 52,
                                        height: 52,
                                      )
                                    : Image.file(
                                        File(operatorPic),
                                        fit: BoxFit.cover,
                                        width: 52,
                                        height: 52,
                                      ))
                              : Icon(
                                  Icons.person_rounded,
                                  size: 28,
                                  color: statusColor,
                                ),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Name + phone + time
                      Expanded(
                        child: Column(
                          crossAxisAlignment: _isUrdu
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          children: [
                            Text(
                              operatorName,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: isDark ? Colors.white : Colors.black,
                                fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Row(
                                mainAxisAlignment: _isUrdu
                                    ? MainAxisAlignment.end
                                    : MainAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.phone_rounded,
                                    size: 11,
                                    color: Colors.grey[400],
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    deal.operatorPhone.getDisplayPhone(),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[500],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              mainAxisAlignment: _isUrdu
                                  ? MainAxisAlignment.end
                                  : MainAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.access_time_rounded,
                                  size: 11,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  _formatDate(deal.createdAt),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey[400],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Status badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: statusColor.withValues(alpha: 0.3),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          deal.status == 'accepted'
                              ? _t('Accepted', 'منظور', 'Accepted')
                              : deal.status == 'rejected'
                              ? _t('Rejected', 'مسترد', 'Rejected')
                              : _t('Pending', 'زیر التواء', 'Pending'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: statusColor,
                            fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),
                  Divider(height: 1, color: Colors.grey.withValues(alpha: 0.1)),
                  const SizedBox(height: 10),

                  // ── Crop + Price tags ────────────────────
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: _isUrdu
                        ? WrapAlignment.end
                        : WrapAlignment.start,
                    children: [
                      _cropTag(cropName, isCropDeleted),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _green.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _green.withValues(alpha: 0.25),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Rs ',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: _green,
                              ),
                            ),
                            Text(
                              price,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: _green,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  if (deal.message.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _orange.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _orange.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.message_rounded, size: 14, color: _orange),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              deal.message,
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? Colors.white : Colors.black87,
                                fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  
                  if (deal.voiceNotePath != null && deal.voiceNotePath!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: _isUrdu ? Alignment.centerRight : Alignment.centerLeft,
                      child: VoiceNotePlayer(
                        audioPath: deal.voiceNotePath!,
                        isDark: isDark,
                      ),
                    ),
                  ],

                  // Stars preview for accepted
                  if (deal.status == 'accepted' && allReviews.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: _isUrdu
                          ? MainAxisAlignment.end
                          : MainAxisAlignment.start,
                      children: [
                        _buildStars(
                          allReviews.fold(0.0, (s, r) => s + r.rating) /
                              allReviews.length,
                          size: 13,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '(${allReviews.length})',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  ],

                  // ── Action buttons ───────────────────────
                  if (deal.status == 'pending') ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _update(deal.id, 'rejected'),
                            icon: Icon(
                              Icons.close_rounded,
                              size: 16,
                              color: _red,
                            ),
                            label: Text(
                              _t('Reject', 'مسترد', 'Reject'),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _red,
                                fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: _red, width: 1.2),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _update(deal.id, 'accepted'),
                            icon: const Icon(Icons.check_rounded, size: 16),
                            label: Text(
                              _t('Accept', 'قبول', 'Accept'),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _showCounterOfferDialog(deal),
                            icon: Icon(
                              Icons.handshake_rounded,
                              size: 16,
                              color: _orange,
                            ),
                            label: Text(
                              _t('Counter Offer', 'جوابی پیشکش', 'Counter Offer'),
                              style: TextStyle(
                                color: _orange,
                                fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: _orange, width: 1.2),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.push(context, MaterialPageRoute(
                                builder: (_) => ChatScreen(
                                  currentPhone: widget.farmerPhone,
                                  otherPhone: deal.operatorPhone,
                                  otherName: operatorName,
                                ),
                              ));
                            },
                            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16, color: Colors.blue),
                            label: Text(
                              _t('Chat', 'چیٹ', 'Chat'),
                              style: TextStyle(
                                color: Colors.blue,
                                fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.blue, width: 1.2),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],

                  if (deal.status == 'accepted') ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                _showOperatorReviews(deal.operatorPhone),
                            icon: Icon(
                              Icons.list_alt_rounded,
                              size: 15,
                              color: const Color(0xFF1976D2),
                            ),
                            label: Text(
                              '${_t('Reviews', 'جائزے', 'Reviews')} (${allReviews.length})',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF1976D2),
                                fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Color(0xFF1976D2)),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: hasReviewed
                              ? OutlinedButton.icon(
                                  onPressed: () => _showGiveReviewDialog(deal),
                                  icon: Icon(
                                    Icons.edit_rounded,
                                    size: 15,
                                    color: _amber,
                                  ),
                                  label: Text(
                                    _t('Edit', 'ترمیم', 'Edit'),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: _amber,
                                      fontFamily: _isUrdu
                                          ? 'NotoNastaliqUrdu'
                                          : null,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(color: _amber),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                )
                              : ElevatedButton.icon(
                                  onPressed: () => _showGiveReviewDialog(deal),
                                  icon: const Icon(
                                    Icons.star_rate_rounded,
                                    size: 15,
                                  ),
                                  label: Text(
                                    _t(
                                      'Give Review',
                                      'جائزہ دیں',
                                      'Review Dein',
                                    ),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      fontFamily: _isUrdu
                                          ? 'NotoNastaliqUrdu'
                                          : null,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _amber,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    elevation: 0,
                                  ),
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.push(context, MaterialPageRoute(
                            builder: (_) => ChatScreen(
                              currentPhone: widget.farmerPhone,
                              otherPhone: deal.operatorPhone,
                              otherName: operatorName,
                            ),
                          ));
                        },
                        icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16, color: Colors.blue),
                        label: Text(
                          _t('Chat', 'چیٹ', 'Chat'),
                          style: TextStyle(
                            color: Colors.blue,
                            fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.blue, width: 1.2),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),

                    // Track Operator Button
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => LiveTrackingScreen(
                                operatorPhone: deal.operatorPhone,
                                operatorName: operatorName,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.location_on, size: 16),
                        label: Text(
                          _t(
                            'Track Operator',
                            'آپریٹر کو ٹریک کریں',
                            'Operator Track Karein',
                          ),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                      ),
                    ),

                    // Farmer's own review preview
                    if (hasReviewed &&
                        farmerReview != null &&
                        farmerReview.comment.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () => _showFarmerInfo(
                          widget.farmerPhone,
                          _getFarmerNameByPhone(widget.farmerPhone),
                          _getCropDetails(deal.fasalInfoId),
                          _widgetProfilePicPath,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: _amber.withValues(alpha: 0.07),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _amber.withValues(alpha: 0.2),
                              width: 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: _isUrdu
                                ? CrossAxisAlignment.end
                                : CrossAxisAlignment.start,
                            children: [
                              Text(
                                farmerReview.comment,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark ? Colors.white : Colors.black87,
                                  fontFamily: _isUrdu
                                      ? 'NotoNastaliqUrdu'
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment: _isUrdu
                                    ? MainAxisAlignment.start
                                    : MainAxisAlignment.end,
                                children: [
                                  Icon(
                                    Icons.access_time_rounded,
                                    size: 10,
                                    color: Colors.grey[400],
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    _formatDate(farmerReview.createdAt),
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.grey[400],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],

                  if (deal.status == 'rejected') ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: _red.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _red.withValues(alpha: 0.15),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: _isUrdu
                            ? [
                                Expanded(
                                  child: Text(
                                    _t(
                                      'This deal was rejected',
                                      'یہ سودا مسترد کر دیا گیا تھا',
                                      'Yeh deal reject kar di gayi thi',
                                    ),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: _red,
                                      fontFamily: 'NotoNastaliqUrdu',
                                    ),
                                    textAlign: TextAlign.right,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.info_outline_rounded,
                                  size: 14,
                                  color: _red,
                                ),
                              ]
                            : [
                                Icon(
                                  Icons.info_outline_rounded,
                                  size: 14,
                                  color: _red,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _t(
                                      'This deal was rejected',
                                      'یہ سودا مسترد کر دیا گیا تھا',
                                      'Yeh deal reject kar di gayi thi',
                                    ),
                                    style: TextStyle(fontSize: 12, color: _red),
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
    );
  }

  // ─── Tab button ────────────────────────────────────────────
  Widget _buildTab(String tabValue, String label, int count, bool isDark) {
    final isSelected = _tab == tabValue;
    final color = tabValue == 'accepted'
        ? _green
        : tabValue == 'rejected'
        ? _red
        : _orange;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = tabValue),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? color.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? color : Colors.grey.withValues(alpha: 0.25),
              width: 1.2,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isSelected ? color : Colors.grey[500],
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  fontSize: 12,
                  fontFamily: _isUrdu ? 'NotoNastaliqUrdu' : null,
                ),
              ),
              if (count > 0) ...[
                const SizedBox(height: 3),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? color : Colors.grey[400],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
