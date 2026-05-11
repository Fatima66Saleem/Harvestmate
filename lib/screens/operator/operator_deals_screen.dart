import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../db/database_instance.dart';
import '../../db/database.dart';
import 'package:drift/drift.dart' show Value;
import '../../utils/language_manager.dart';

class OperatorDealsScreen extends StatefulWidget {
  const OperatorDealsScreen({super.key});

  @override
  State<OperatorDealsScreen> createState() => _OperatorDealsScreenState();
}

class _OperatorDealsScreenState extends State<OperatorDealsScreen>
    with TickerProviderStateMixin {
  String _selectedLang = 'en';
  String _operatorPhone = '';
  String _selectedTab = 'all';
  List<Deal> _allDeals = [];
  List<FasalInfoData> _allFasals = [];
  List<Review> _allReviews = [];
  bool _isLoading = true;
  late AnimationController _fabController;
  late Animation<double> _fabAnim;

  Deal? _lastDeletedDeal;
  Timer? _undoTimer;

  @override
  void initState() {
    super.initState();
    _loadLanguage();
    _loadOperatorPhone();
    _loadData();
    _fabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _fabAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _fabController, curve: Curves.easeOut),
    );
    _fabController.forward();
  }

  Future<void> _loadLanguage() async {
    final lang = await LanguageManager.getSavedLanguage();
    setState(() => _selectedLang = lang);
  }

  Future<void> _loadOperatorPhone() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _operatorPhone = prefs.getString('phone') ?? '');
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final allDeals = await appDatabase.getAllDeals();
      final allFasals = await appDatabase.getAllFasalInfo();
      final allReviews = await appDatabase.getAllReviews();

      setState(() {
        _allDeals = allDeals.where((d) => d.operatorPhone == _operatorPhone).toList();
        _allFasals = allFasals;
        _allReviews = allReviews;
      });
    } catch (e) {
      debugPrint('Error loading deals: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  List<Deal> get _filteredDeals {
    if (_selectedTab == 'all') {
      return _allDeals;
    } else if (_selectedTab == 'pending') {
      return _allDeals.where((d) => d.status == 'pending').toList();
    } else if (_selectedTab == 'accepted') {
      return _allDeals.where((d) => d.status == 'accepted').toList();
    } else if (_selectedTab == 'cancelled') {
      return _allDeals.where((d) => d.status == 'cancelled').toList();
    } else {
      return _allDeals.where((d) => d.status == 'rejected').toList();
    }
  }

  String _t(String en, String ur, String roman) {
    if (_selectedLang == 'ur') return ur;
    if (_selectedLang == 'roman_ur') return roman;
    return en;
  }

  bool get isUrdu => _selectedLang == 'ur';

  String _formatDateTime(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (_selectedLang == 'ur') {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} سال پہلے';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} مہینے پہلے';
      if (diff.inDays > 0) return '$diff دن پہلے';
      if (diff.inHours > 0) return '${diff.inHours} گھنٹے پہلے';
      if (diff.inMinutes > 0) return '${diff.inMinutes} منٹ پہلے';
      return 'ابھی ابھی';
    } else if (_selectedLang == 'roman_ur') {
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

  String _getStatusText(String status) {
    if (status == 'accepted') return _t('Accepted', 'منظور', 'Accepted');
    if (status == 'rejected') return _t('Rejected', 'مسترد', 'Rejected');
    if (status == 'cancelled') return _t('Cancelled', 'منسوخ', 'Cancelled');
    return _t('Pending', 'زیر التواء', 'Pending');
  }

  Color _getStatusColor(String status) {
    if (status == 'accepted') return Colors.green;
    if (status == 'rejected') return Colors.red;
    if (status == 'cancelled') return Colors.grey;
    return Colors.orange;
  }

  String _getRatingText(double rating) {
    if (_selectedLang == 'ur') {
      if (rating <= 1.5) return 'بری';
      if (rating <= 2.5) return 'ٹھیک';
      if (rating <= 3.5) return 'اچھا';
      if (rating <= 4.5) return 'بہت اچھا';
      return 'شاندار';
    } else if (_selectedLang == 'roman_ur') {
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

  // ✅ Check if crop is deleted
  bool _isCropDeleted(int fasalInfoId) {
    final fasal = _allFasals.firstWhere(
          (f) => f.id == fasalInfoId,
      orElse: () => FasalInfoData(
        id: 0, farmerPhone: '', farmerName: '', cropType: '',
        acres: 0, readyPercent: 0, location: '',
        photoPath: null, notes: '', isAvailable: false,
        isDeleted: true, deletedAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
    return fasal.isDeleted;
  }

  // ✅ Get crop name with delete handling
  String _getCropName(int fasalInfoId) {
    final fasal = _allFasals.firstWhere(
          (f) => f.id == fasalInfoId,
      orElse: () => FasalInfoData(
        id: 0, farmerPhone: '', farmerName: '', cropType: _t('Deleted Crop', 'حذف شدہ فصل', 'Deleted Fasal'),
        acres: 0, readyPercent: 0, location: '', photoPath: null, notes: '',
        isAvailable: false, isDeleted: true, deletedAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
    if (fasal.isDeleted) {
      return _t('Deleted Crop', 'حذف شدہ فصل', 'Deleted Fasal');
    }
    return fasal.cropType;
  }

  // ✅ Get farmer name
  String _getFarmerName(int fasalInfoId) {
    final fasal = _allFasals.firstWhere(
          (f) => f.id == fasalInfoId,
      orElse: () => FasalInfoData(
        id: 0, farmerPhone: '', farmerName: _t('Unknown', 'نامعلوم', 'Unknown'),
        cropType: '', acres: 0, readyPercent: 0, location: '',
        photoPath: null, notes: '', isAvailable: false,
        isDeleted: false, deletedAt: null,
        updatedAt: DateTime.now(),
      ),
    );
    return fasal.farmerName;
  }

  String _parsePriceFromNotes(String notes) {
    final regex = RegExp(r'Price: PKR (\d+)');
    final match = regex.firstMatch(notes);
    if (match != null) return match.group(1)!;
    return '0';
  }

  // ✅ Get display crop with delete handling
  String _getDisplayCrop(String englishCrop, {bool isDeleted = false}) {
    if (isDeleted) {
      return _t('Deleted Crop', 'حذف شدہ فصل', 'Deleted Fasal');
    }
    if (_selectedLang == 'ur') {
      switch(englishCrop) {
        case 'Wheat': return 'گندم';
        case 'Rice': return 'چاول';
        case 'Cotton': return 'کپاس';
        case 'Sugarcane': return 'گنا';
        case 'Corn': return 'مکئی';
        case 'Sunflower': return 'سورج مکھی';
        default: return englishCrop;
      }
    } else if (_selectedLang == 'roman_ur') {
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

  // Get operator's own review for farmer
  Review? _getOperatorReviewForFarmer(String farmerPhone) {
    try {
      return _allReviews.firstWhere(
              (r) => r.fromPhone == _operatorPhone && r.toPhone == farmerPhone
      );
    } catch (e) {
      return null;
    }
  }

  // Get all reviews about farmer
  List<Review> _getAllReviewsAboutFarmer(String farmerPhone) {
    return _allReviews.where((r) => r.toPhone == farmerPhone).toList();
  }

  // Get operator's own reviews (jo farmers ne operator ko diye)
  List<Review> _getMyReviews() {
    return _allReviews.where((r) => r.toPhone == _operatorPhone).toList();
  }

  double _getMyAverageRating() {
    final reviews = _getMyReviews();
    if (reviews.isEmpty) return 0;
    return reviews.fold(0.0, (s, r) => s + r.rating) / reviews.length;
  }

  String _getFarmerNameByPhone(String phone) {
    final fasal = _allFasals.firstWhere(
          (f) => f.farmerPhone == phone,
      orElse: () => FasalInfoData(
        id: 0, farmerPhone: '', farmerName: _t('Unknown', 'نامعلوم', 'Unknown'),
        cropType: '', acres: 0, readyPercent: 0, location: '',
        photoPath: null, notes: '', isAvailable: false,
        isDeleted: false, deletedAt: null,
        updatedAt: DateTime.now(),
      ),
    );
    return fasal.farmerName;
  }

  // ✅ Get crop name for review with delete handling
  String _getCropNameForReview(String farmerPhone, String operatorPhone) {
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
          id: 0, farmerPhone: '', farmerName: '', cropType: _t('Deleted Crop', 'حذف شدہ فصل', 'Deleted Fasal'),
          acres: 0, readyPercent: 0, location: '',
          photoPath: null, notes: '', isAvailable: false,
          isDeleted: true, deletedAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );
      if (fasal.isDeleted) {
        return _t('Deleted Crop', 'حذف شدہ فصل', 'Deleted Fasal');
      }
      return _getDisplayCrop(fasal.cropType);
    }
    return _t('General', 'عام', 'General');
  }

  // ✅ Show My Reviews modal
  void _showMyReviews() {
    final myReviews = _getMyReviews();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    double avgRating = _getMyAverageRating();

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
                Text(_t('My Reviews from Farmers', 'کسانوں کے دیے ہوئے میرے جائزے', 'Kisano ke diye hue mere reviews'),
                    textDirection: TextDirection.ltr,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black,
                        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                const SizedBox(height: 8),
                Text('+92 $_operatorPhone', textDirection: TextDirection.ltr,
                    style: TextStyle(fontSize: 14, color: Colors.grey[500])),
                if (avgRating > 0)
                  Padding(padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      ...List.generate(avgRating.floor(), (i) => const Icon(Icons.star, size: 18, color: Color(0xFFF9A825))),
                      if (avgRating % 1 > 0) const Icon(Icons.star_half, size: 18, color: Color(0xFFF9A825)),
                      const SizedBox(width: 10),
                      Text('${avgRating.toStringAsFixed(1)} (${myReviews.length})',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(fontSize: 13, color: Colors.grey[600])),
                    ]),
                  ),
                const Divider(thickness: 1, height: 20),
                Expanded(child: myReviews.isEmpty
                    ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.star_outline, size: 60, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(_t('No reviews yet', 'ابھی کوئی جائزہ نہیں', 'Abhi koi review nahi'),
                      textDirection: TextDirection.ltr,
                      style: TextStyle(fontSize: 16, color: Colors.grey[500])),
                ]))
                    : ListView.builder(controller: sc, padding: const EdgeInsets.all(16), itemCount: myReviews.length,
                    itemBuilder: (context, index) {
                      final rev = myReviews[index];
                      final farmerName = _getFarmerNameByPhone(rev.fromPhone);
                      final cropName = _getCropNameForReview(rev.fromPhone, _operatorPhone);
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
                                Container(width: 48, height: 48,
                                    decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.12), shape: BoxShape.circle),
                                    child: Icon(Icons.person_rounded, size: 24, color: Colors.green[700])),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(farmerName,
                                          textDirection: TextDirection.ltr,
                                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16,
                                              color: isDark ? Colors.white : Colors.black,
                                              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                                      Text('+92 ${rev.fromPhone}', textDirection: TextDirection.ltr,
                                          style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(_getFullDateTime(rev.createdAt),
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(fontSize: 10, color: Colors.grey[500])),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(16)),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                Icon(Icons.grass_rounded, size: 14, color: Colors.green[600]),
                                const SizedBox(width: 6),
                                Text(cropName,
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.green[700])),
                              ]),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                ...List.generate(rev.rating.toInt(), (i) => const Icon(Icons.star, size: 16, color: Color(0xFFF9A825))),
                                if (rev.rating % 1 > 0) const Icon(Icons.star_half, size: 16, color: Color(0xFFF9A825)),
                                const SizedBox(width: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(color: Color(0xFFF9A825).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                                  child: Text(_getRatingText(rev.rating),
                                      textDirection: TextDirection.ltr,
                                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFF9A825))),
                                ),
                              ],
                            ),
                            if (rev.comment.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(color: isDark ? Colors.grey[800] : Colors.white, borderRadius: BorderRadius.circular(14)),
                                child: Row(
                                  children: [
                                    Icon(Icons.format_quote_rounded, size: 16, color: Colors.grey[400]),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(rev.comment,
                                          textDirection: TextDirection.ltr,
                                          style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic,
                                              color: isDark ? Colors.grey[300] : Colors.grey[700],
                                              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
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

  // Delete operator's own review
  Future<void> _deleteReview(Review review) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(_t('Delete Review', 'جائزہ حذف کریں', 'Review Hatao')),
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
      await appDatabase.deleteReview(review.id);
      await _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_t('Review deleted', 'جائزہ حذف ہو گیا', 'Review delete ho gaya')),
              backgroundColor: Colors.red, duration: const Duration(seconds: 2)),
        );
      }
    }
  }

  void _deleteDeal(Deal deal) async {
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
        await appDatabase.deleteDeal(deal.id);
        await _loadData();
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

  void _undoDelete() async {
    if (_lastDeletedDeal == null) return;
    try {
      await appDatabase.insertDeal(DealsCompanion(
        operatorPhone: Value(_operatorPhone),
        farmerPhone: Value(_lastDeletedDeal!.farmerPhone),
        fasalInfoId: Value(_lastDeletedDeal!.fasalInfoId),
        status: Value(_lastDeletedDeal!.status),
        notes: Value(_lastDeletedDeal!.notes),
      ));
      await _loadData();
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

  void _viewAllReviewsAboutFarmer(String farmerName, String farmerPhone, List<Review> allReviews) {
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
                Text(_t('Farmer Reviews', 'کسان کے جائزے', 'Kisan Ke Reviews'),
                    textDirection: TextDirection.ltr,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black,
                        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                const SizedBox(height: 8),
                Text(farmerName, textDirection: TextDirection.ltr,
                    style: TextStyle(fontSize: 14, color: Colors.grey[500])),
                if (avgRating > 0)
                  Padding(padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      ...List.generate(avgRating.floor(), (i) => const Icon(Icons.star, size: 18, color: Color(0xFFF9A825))),
                      if (avgRating % 1 > 0) const Icon(Icons.star_half, size: 18, color: Color(0xFFF9A825)),
                      const SizedBox(width: 10),
                      Text('${avgRating.toStringAsFixed(1)} (${allReviews.length})',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(fontSize: 13, color: Colors.grey[600])),
                    ]),
                  ),
                const Divider(thickness: 1, height: 20),
                Expanded(child: allReviews.isEmpty
                    ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.star_outline, size: 60, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(_t('No reviews yet', 'ابھی کوئی جائزہ نہیں', 'Abhi koi review nahi'),
                      textDirection: TextDirection.ltr,
                      style: TextStyle(fontSize: 16, color: Colors.grey[500])),
                ]))
                    : ListView.builder(controller: sc, padding: const EdgeInsets.all(16), itemCount: allReviews.length,
                    itemBuilder: (context, index) {
                      final rev = allReviews[index];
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
                                Container(width: 48, height: 48,
                                  decoration: BoxDecoration(
                                    color: rev.fromRole == 'farmer' ? Colors.green.withValues(alpha: 0.12) : Colors.orange.withValues(alpha: 0.12),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    rev.fromRole == 'farmer' ? Icons.person_rounded : Icons.agriculture_rounded,
                                    size: 24,
                                    color: rev.fromRole == 'farmer' ? Colors.green[700] : Colors.orange[700],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                          rev.fromRole == 'farmer' ? _t('Farmer', 'کسان', 'Kisan') : _t('Operator', 'آپریٹر', 'Operator'),
                                          textDirection: TextDirection.ltr,
                                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16,
                                              color: isDark ? Colors.white : Colors.black,
                                              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                                      Text('+92 ${rev.fromPhone}',
                                          textDirection: TextDirection.ltr,
                                          style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(_getFullDateTime(rev.createdAt),
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(fontSize: 10, color: Colors.grey[500])),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                ...List.generate(rev.rating.toInt(), (i) => const Icon(Icons.star, size: 16, color: Color(0xFFF9A825))),
                                if (rev.rating % 1 > 0) const Icon(Icons.star_half, size: 16, color: Color(0xFFF9A825)),
                                const SizedBox(width: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(color: Color(0xFFF9A825).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                                  child: Text(_getRatingText(rev.rating),
                                      textDirection: TextDirection.ltr,
                                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFF9A825))),
                                ),
                              ],
                            ),
                            if (rev.comment.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(color: isDark ? Colors.grey[800] : Colors.white, borderRadius: BorderRadius.circular(14)),
                                child: Row(
                                  children: [
                                    Icon(Icons.format_quote_rounded, size: 16, color: Colors.grey[400]),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(rev.comment,
                                          textDirection: TextDirection.ltr,
                                          style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic,
                                              color: isDark ? Colors.grey[300] : Colors.grey[700],
                                              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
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

  void _showGiveReviewDialog(Deal deal, String farmerName, String cropName) async {
    String comment = '';
    double rating = 5.0;
    bool isEditing = false;
    int? existingReviewId;

    final existingReview = _getOperatorReviewForFarmer(deal.farmerPhone);
    if (existingReview != null) {
      isEditing = true;
      existingReviewId = existingReview.id;
      rating = existingReview.rating;
      comment = existingReview.comment;
    }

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
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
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
                    Text('$farmerName', textDirection: TextDirection.ltr,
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
                                await appDatabase.updateReview(ReviewsCompanion(
                                  id: Value(existingReviewId),
                                  fromPhone: Value(_operatorPhone),
                                  toPhone: Value(deal.farmerPhone),
                                  fromRole: const Value('operator'),
                                  rating: Value(rating),
                                  comment: Value(comment),
                                  createdAt: Value(DateTime.now()),
                                ));
                              } else {
                                await appDatabase.insertReview(ReviewsCompanion(
                                  fromPhone: Value(_operatorPhone),
                                  toPhone: Value(deal.farmerPhone),
                                  fromRole: const Value('operator'),
                                  rating: Value(rating),
                                  comment: Value(comment),
                                  createdAt: Value(DateTime.now()),
                                ));
                              }
                              await _loadData();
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

  @override
  void dispose() {
    _fabController.dispose();
    _undoTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final filteredDeals = _filteredDeals;
    final myReviewsCount = _getMyReviews().length;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_t('My Deals', 'میرے سودے', 'Mere Saude'),
              style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
          centerTitle: true,
          actions: [
            GestureDetector(
              onTap: _showMyReviews,
              child: Container(
                margin: const EdgeInsets.only(right: 16),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.green.shade500, Colors.green.shade700],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.green.withValues(alpha: 0.3),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.star_rate_rounded, size: 16, color: Colors.white),
                    const SizedBox(width: 6),
                    Text(
                      myReviewsCount > 0
                          ? '${_t('My Reviews', 'میرے جائزے', 'Mere Reviews')} ($myReviewsCount)'
                          : _t('My Reviews', 'میرے جائزے', 'Mere Reviews'),
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        body: _operatorPhone.isEmpty || _isLoading
            ? Center(child: CircularProgressIndicator(color: primary))
            : Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  _buildTabButton('all', _t('All', 'سب', 'All'), primary, isDark),
                  const SizedBox(width: 8),
                  _buildTabButton('pending', _t('Pending', 'زیر التواء', 'Pending'), primary, isDark),
                  const SizedBox(width: 8),
                  _buildTabButton('accepted', _t('Accepted', 'منظور', 'Accepted'), primary, isDark),
                  const SizedBox(width: 8),
                  _buildTabButton('cancelled', _t('Cancelled', 'منسوخ', 'Cancelled'), primary, isDark),
                  const SizedBox(width: 8),
                  _buildTabButton('rejected', _t('Rejected', 'مسترد', 'Rejected'), primary, isDark),
                ],
              ),
            ),
            Expanded(
              child: filteredDeals.isEmpty
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.handshake_outlined, size: 70, color: Colors.grey.withValues(alpha: 0.4)),
                    const SizedBox(height: 16),
                    Text(_t('No deals found', 'کوئی سودا نہیں', 'Koi sauda nahi'),
                        textDirection: TextDirection.ltr,
                        style: TextStyle(fontSize: 15, color: Colors.grey[500])),
                    const SizedBox(height: 8),
                    Text(_t('Send deals from Fasal Map screen', 'فصل نقشے سے سودے بھیجیں', 'Fasal map se sauday bhejein'),
                        textDirection: TextDirection.ltr,
                        style: TextStyle(fontSize: 12, color: Colors.grey[400])),
                  ],
                ),
              )
                  : RefreshIndicator(
                onRefresh: _loadData,
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: filteredDeals.length,
                  itemBuilder: (context, index) {
                    final deal = filteredDeals[index];
                    final price = _parsePriceFromNotes(deal.notes);
                    final cropName = _getCropName(deal.fasalInfoId);
                    final isCropDeleted = _isCropDeleted(deal.fasalInfoId);
                    final displayCrop = _getDisplayCrop(cropName, isDeleted: isCropDeleted);
                    final farmerName = _getFarmerName(deal.fasalInfoId);
                    final operatorReview = _getOperatorReviewForFarmer(deal.farmerPhone);
                    final allReviewsAboutFarmer = _getAllReviewsAboutFarmer(deal.farmerPhone);
                    final totalReviews = allReviewsAboutFarmer.length;
                    final hasOperatorReviewed = operatorReview != null;
                    final avgRating = totalReviews > 0 ? allReviewsAboutFarmer.fold(0.0, (s, r) => s + r.rating) / totalReviews : 0;
                    final statusText = _getStatusText(deal.status);
                    final statusColor = _getStatusColor(deal.status);

                    return Dismissible(
                      key: Key(deal.id.toString()),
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
                            Text(_t('Delete', 'حذف', 'Delete'),
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(color: Colors.white, fontSize: 11)),
                          ],
                        ),
                      ),
                      confirmDismiss: (_) async { _deleteDeal(deal); return false; },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8, offset: const Offset(0, 3))],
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
                                    decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                                    child: Icon(
                                        deal.status == 'accepted' ? Icons.check_circle_rounded
                                            : deal.status == 'cancelled' ? Icons.cancel_rounded
                                            : deal.status == 'rejected' ? Icons.cancel_rounded : Icons.pending_rounded,
                                        color: statusColor, size: 22),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          displayCrop,
                                          textDirection: TextDirection.ltr,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                            color: isCropDeleted ? Colors.red.shade400 : (isDark ? Colors.white : Colors.black),
                                          ),
                                        ),
                                        Text('$farmerName', textDirection: TextDirection.ltr,
                                            style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                                        if (totalReviews > 0)
                                          Row(
                                            children: [
                                              ...List.generate(avgRating.floor(), (i) => const Icon(Icons.star, size: 10, color: Color(0xFFF9A825))),
                                              if (avgRating % 1 > 0) const Icon(Icons.star_half, size: 10, color: Color(0xFFF9A825)),
                                              const SizedBox(width: 4),
                                              Text('($totalReviews)', textDirection: TextDirection.ltr,
                                                  style: TextStyle(fontSize: 9, color: Colors.grey[500])),
                                            ],
                                          ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                                    child: Text(
                                      statusText,
                                      textDirection: TextDirection.ltr,
                                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                                child: Text('PKR $price', textDirection: TextDirection.ltr,
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.green)),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(Icons.access_time_rounded, size: 10, color: Colors.grey[500]),
                                  const SizedBox(width: 4),
                                  Text(_getFullDateTime(deal.createdAt), textDirection: TextDirection.ltr,
                                      style: TextStyle(fontSize: 9, color: Colors.grey[500])),
                                ],
                              ),
                              if (deal.status == 'accepted') ...[
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => _viewAllReviewsAboutFarmer(farmerName, deal.farmerPhone, allReviewsAboutFarmer),
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(vertical: 8),
                                          side: BorderSide(color: Colors.blue[400]!),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                        ),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.list_alt_rounded, size: 14, color: Colors.blue[400]),
                                            const SizedBox(width: 4),
                                            Text(totalReviews > 0 ? '${_t('Reviews', 'جائزے', 'Reviews')} ($totalReviews)' : _t('Reviews', 'جائزے', 'Reviews'),
                                                textDirection: TextDirection.ltr,
                                                style: TextStyle(fontSize: 11, color: Colors.blue[400])),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: hasOperatorReviewed
                                          ? OutlinedButton(
                                        onPressed: () => _showGiveReviewDialog(deal, farmerName, displayCrop),
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(vertical: 8),
                                          side: BorderSide(color: Colors.amber[700]!),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                        ),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.edit_rounded, size: 14, color: Colors.amber[700]),
                                            const SizedBox(width: 4),
                                            Text(_t('Edit', 'ترمیم', 'Edit'),
                                                textDirection: TextDirection.ltr,
                                                style: TextStyle(fontSize: 11, color: Colors.amber[700])),
                                          ],
                                        ),
                                      )
                                          : ElevatedButton(
                                        onPressed: () => _showGiveReviewDialog(deal, farmerName, displayCrop),
                                        style: ElevatedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(vertical: 8),
                                          backgroundColor: Colors.amber,
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                        ),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            const Icon(Icons.star_rate_rounded, size: 14),
                                            const SizedBox(width: 4),
                                            Text(_t('Give', 'دیں', 'Dein'),
                                                textDirection: TextDirection.ltr,
                                                style: TextStyle(fontSize: 11)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (hasOperatorReviewed && operatorReview != null && operatorReview.comment.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(color: Colors.amber.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(operatorReview.comment, textDirection: TextDirection.ltr,
                                            style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                                            maxLines: 2, overflow: TextOverflow.ellipsis),
                                        const SizedBox(height: 6),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.end,
                                          children: [
                                            Icon(Icons.access_time_rounded, size: 10, color: Colors.grey[500]),
                                            const SizedBox(width: 4),
                                            Text(_getFullDateTime(operatorReview.createdAt), textDirection: TextDirection.ltr,
                                                style: TextStyle(fontSize: 9, color: Colors.grey[500])),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton.icon(
                                        onPressed: () => _deleteReview(operatorReview),
                                        icon: Icon(Icons.delete_outline, size: 12, color: Colors.red.shade400),
                                        label: Text(_t('Delete Review', 'جائزہ حذف کریں', 'Review Hatao'),
                                            textDirection: TextDirection.ltr,
                                            style: TextStyle(fontSize: 10, color: Colors.red.shade400)),
                                        style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 0)),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                              if (deal.status == 'cancelled') ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                                  child: Row(
                                    children: [
                                      Icon(Icons.info_outline_rounded, size: 14, color: Colors.grey.shade600),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(_t('This deal was cancelled (crop deleted by farmer)', 'یہ سودا منسوخ کر دیا گیا (فصل کسان نے حذف کر دی)', 'Yeh deal cancel kar di gayi (fasal kisan ne delete kar di)'),
                                            textDirection: TextDirection.ltr,
                                            style: TextStyle(fontSize: 11, color: Colors.grey.shade700)),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              if (deal.status == 'rejected') ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
                                  child: Row(
                                    children: [
                                      Icon(Icons.info_outline_rounded, size: 14, color: Colors.red.shade400),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(_t('This deal was rejected', 'یہ سودا مسترد کر دیا گیا تھا', 'Yeh deal reject kar di gayi thi'),
                                            textDirection: TextDirection.ltr,
                                            style: TextStyle(fontSize: 11, color: Colors.red.shade700)),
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
        floatingActionButton: ScaleTransition(
          scale: _fabAnim,
          child: FloatingActionButton.extended(
            onPressed: _loadData,
            backgroundColor: primary,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(_t('Refresh', 'ریفریش', 'Refresh'),
                textDirection: TextDirection.ltr,
                style: const TextStyle(fontSize: 12)),
          ),
        ),
      ),
    );
  }

  Widget _buildTabButton(String tab, String label, Color primary, bool isDark) {
    final isSelected = _selectedTab == tab;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = tab),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: isSelected ? primary.withValues(alpha: 0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: isSelected ? primary : Colors.grey.withValues(alpha: 0.3), width: 1.5),
          ),
          child: Text(label, textDirection: TextDirection.ltr, textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? primary : Colors.grey[600],
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              fontSize: 12,
              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
            ),
          ),
        ),
      ),
    );
  }
}