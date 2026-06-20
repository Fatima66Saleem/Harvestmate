import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../db/database_instance.dart';
import '../../db/database.dart';
import 'package:drift/drift.dart' show Value;
import '../../utils/language_manager.dart';
import '../../utils/auth_session.dart';
import '../../utils/deal_helper.dart';
import '../../widgets/voice_text_field.dart';
import '../../widgets/voice_note_player.dart';
import '../../utils/data_sync_notifier.dart';
import '../chat/chat_screen.dart';
import '../../utils/profile_pic_manager.dart';
import '../../widgets/language_menu_button.dart';
import '../../utils/person_photo_helper.dart';


// Phone number extension
extension StringExtension on String {
  String getDisplayPhone() {
    String cleaned = replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.length == 10) return '+92 $cleaned';
    if (cleaned.length == 11 && cleaned.startsWith('0')) return '+92 ${cleaned.substring(1)}';
    if (cleaned.length == 12 && cleaned.startsWith('92')) return '+92 ${cleaned.substring(2)}';
    return '+92 $cleaned';
  }
}

class OperatorDealsScreen extends StatefulWidget {
  const OperatorDealsScreen({super.key});

  @override
  State<OperatorDealsScreen> createState() => _OperatorDealsScreenState();
}

class _OperatorDealsScreenState extends State<OperatorDealsScreen>
    with TickerProviderStateMixin {
  String _operatorPhone = '';
  String _operatorName = '';
  String _selectedTab = 'all';
  List<Deal> _allDeals = [];
  List<FasalInfoData> _allFasals = [];
  List<Review> _allReviews = [];
  bool _isLoading = true;

  Deal? _lastDeletedDeal;
  Timer? _undoTimer;

  final Map<String, Future<String?>> _farmerProfilePicFutures = {};
  String? _operatorProfilePicPath;
  Set<int> _dealsWithJobs = {};

  // ==================== LANGUAGE-AWARE GETTERS ====================

  String get _currentLang => languageNotifier.value;
  bool get isUrdu => _currentLang == 'ur';
  bool get isRoman => _currentLang == 'roman';

  String _t(String en, String ur, String roman) {
    if (_currentLang == 'ur') return ur;
    if (_currentLang == 'roman') return roman;
    return en;
  }

  // ==================== OPERATOR PROFILE METHODS ====================

  Future<void> _loadOperatorProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final phone = await AuthSession.operatorPhoneKey();
    final name = prefs.getString('name') ?? '';
    final picPath = await ProfilePicManager.loadPathForRole('operator', phone);

    if (mounted) {
      setState(() {
        _operatorPhone = phone;
        _operatorName = name.isEmpty ? _t('Operator', 'آپریٹر', 'Operator') : name;
        _operatorProfilePicPath = picPath;
      });
    }
  }

  // ==================== FARMER PROFILE PICTURE METHODS ====================

  Future<String?> _getFarmerProfilePic(String phone) {
    if (!_farmerProfilePicFutures.containsKey(phone)) {
      _farmerProfilePicFutures[phone] = ProfilePicManager.loadPathForRole('farmer', phone);
    }
    return _farmerProfilePicFutures[phone]!;
  }

  Future<void> _loadAllFarmerProfilePics() async {
    final farmerPhones = _allFasals.map((f) => f.farmerPhone).toSet();
    for (final phone in farmerPhones) {
      await _getFarmerProfilePic(phone);
    }
    if (mounted) setState(() {});
  }

  // ==================== INIT & DATA METHODS ====================

  @override
  void initState() {
    super.initState();
    _initializeData();
    languageNotifier.addListener(_onLanguageChange);
    dataSyncNotifier.addListener(_onDataSync);
  }

  /// Load operator profile first, THEN load deals (fixes race condition).
  Future<void> _initializeData() async {
    await _loadOperatorProfile();
    await _loadData();
  }

  void _onLanguageChange() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onDataSync() {
    if (mounted) {
      _loadOperatorProfile();
      _loadData();
    }
  }

  @override
  void dispose() {
    _undoTimer?.cancel();
    languageNotifier.removeListener(_onLanguageChange);
    dataSyncNotifier.removeListener(_onDataSync);
    super.dispose();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final allDeals = await appDatabase.getAllDeals();
      final allFasals = await appDatabase.getAllFasalInfo();
      final allReviews = await appDatabase.getAllReviews();
      final operatorJobs = _operatorPhone.isNotEmpty
          ? await appDatabase.getAllJobs(_operatorPhone)
          : <Job>[];

      if (mounted) {
        setState(() {
          _allDeals = allDeals.where((d) => d.operatorPhone == _operatorPhone).toList();
          _allFasals = allFasals;
          _allReviews = allReviews;
          _dealsWithJobs = operatorJobs
              .where((j) => j.dealId != null)
              .map((j) => j.dealId!)
              .toSet();
          _isLoading = false;
        });
        await _loadAllFarmerProfilePics();
      }
    } catch (e) {
      debugPrint('Error loading deals: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<Deal> get _filteredDeals {
    if (_selectedTab == 'pending') return _allDeals.where((d) => d.status == 'pending').toList();
    if (_selectedTab == 'accepted') return _allDeals.where((d) => d.status == 'accepted').toList();
    if (_selectedTab == 'cancelled') return _allDeals.where((d) => d.status == 'cancelled').toList();
    if (_selectedTab == 'rejected') return _allDeals.where((d) => d.status == 'rejected').toList();
    return _allDeals;
  }

  // ==================== HELPER METHODS ====================

  String _getFullDateTime(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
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
    if (_currentLang == 'ur') {
      if (rating <= 1.5) return 'بری';
      if (rating <= 2.5) return 'ٹھیک';
      if (rating <= 3.5) return 'اچھا';
      if (rating <= 4.5) return 'بہت اچھا';
      return 'شاندار';
    } else if (_currentLang == 'roman') {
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

  FasalInfoData? _getFasalInfo(int? fasalInfoId) {
    if (fasalInfoId == null) return null;
    try {
      return _allFasals.firstWhere((f) => f.id == fasalInfoId);
    } catch (e) {
      return null;
    }
  }

  String _getCropDisplayText(int? fasalInfoId) {
    final fasal = _getFasalInfo(fasalInfoId);
    if (fasal == null || fasal.isDeleted) {
      return _t('Deleted Crop', 'حذف شدہ فصل', 'Deleted Fasal');
    }
    String cropName = fasal.cropType;
    if (_currentLang == 'ur') {
      switch (cropName) {
        case 'Wheat': return 'گندم';
        case 'Rice': return 'چاول';
        case 'Cotton': return 'کپاس';
        case 'Sugarcane': return 'گنا';
        case 'Corn': return 'مکئی';
        case 'Sunflower': return 'سورج مکھی';
        default: return cropName;
      }
    } else if (_currentLang == 'roman') {
      switch (cropName) {
        case 'Wheat': return 'Gandum';
        case 'Rice': return 'Chawal';
        case 'Cotton': return 'Kapas';
        case 'Sugarcane': return 'Ganna';
        case 'Corn': return 'Makai';
        case 'Sunflower': return 'Suraj Mukhi';
        default: return cropName;
      }
    }
    return cropName;
  }

  String _getFarmerNameFromDeal(Deal deal) {
    final fasal = _getFasalInfo(deal.fasalInfoId);
    if (fasal != null && !fasal.isDeleted) {
      return fasal.farmerName;
    }
    final regex = RegExp(r'👨‍🌾 Farmer: (.+?)(?:\n|$)');
    final match = regex.firstMatch(deal.notes);
    if (match != null) {
      return match.group(1)!;
    }
    return _t('Unknown Farmer', 'نامعلوم کسان', 'Unknown Kisan');
  }

  String _getFarmerPhoneFromDeal(Deal deal) {
    final fasal = _getFasalInfo(deal.fasalInfoId);
    if (fasal != null && !fasal.isDeleted) {
      return fasal.farmerPhone;
    }
    final regex = RegExp(r'📞 Phone: \+92 (\d+)');
    final match = regex.firstMatch(deal.notes);
    if (match != null) {
      return match.group(1)!;
    }
    return deal.farmerPhone;
  }

  String _dealPrice(Deal deal) {
    if (deal.offerPrice > 0) return deal.offerPrice.toStringAsFixed(0);
    final fasal = _getFasalInfo(deal.fasalInfoId);
    return DealHelper.details(deal, fasal: fasal).displayPrice;
  }

  Future<void> _createJobFromDeal(Deal deal) async {
    try {
      final jobId = await DealHelper.createJobFromDeal(deal);
      if (!mounted) return;
      if (jobId != null) {
        await _loadData();
        if (!mounted) return;
        dataSyncNotifier.notifyDataChanged(screenName: 'OperatorDealsScreen');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_t('Job created from deal!', 'سودے سے کام بن گیا!', 'Deal se kaam ban gaya!')),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_t('Could not create job', 'کام نہیں بن سکا', 'Kaam nahi ban saka')),
            backgroundColor: Colors.red,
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

  Review? _getOperatorReviewForFarmer(String farmerPhone) {
    try {
      return _allReviews.firstWhere(
              (r) => r.fromPhone == _operatorPhone && r.toPhone == farmerPhone
      );
    } catch (e) {
      return null;
    }
  }

  List<Review> _getAllReviewsAboutFarmer(String farmerPhone) {
    return _allReviews.where((r) => r.toPhone == farmerPhone).toList();
  }

  List<Review> _getMyReviews() {
    return _allReviews.where((r) => r.toPhone == _operatorPhone).toList();
  }

  double _getMyAverageRating() {
    final reviews = _getMyReviews();
    if (reviews.isEmpty) return 0;
    return reviews.fold(0.0, (s, r) => s + r.rating) / reviews.length;
  }

  String _getFarmerNameByPhone(String phone) {
    try {
      final fasal = _allFasals.firstWhere((f) => f.farmerPhone == phone);
      return fasal.farmerName;
    } catch (e) {
      return _t('Unknown', 'نامعلوم', 'Unknown');
    }
  }

  // ==================== REVIEW METHODS ====================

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
          textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    PersonPhotoHelper.avatar(photoPath: _operatorProfilePicPath, name: _operatorName, color: Colors.green[700]!, size: 40, fontSize: 16),
                    const SizedBox(width: 12),
                    Text(
                      _t('My Reviews from Farmers', 'کسانوں کے دیے ہوئے میرے جائزے', 'Kisano ke diye hue mere reviews'),
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black,
                          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(_operatorName,
                    style: TextStyle(fontSize: 14, color: Colors.grey[500])),
                Text('+92 $_operatorPhone',
                    style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                // Premium Reviews Breakdown for Operator
                if (myReviews.isNotEmpty) ...[
                  Builder(
                    builder: (context) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.amber.withAlpha(51)),
                            boxShadow: [
                              BoxShadow(color: Colors.amber.withAlpha(12), blurRadius: 10, offset: const Offset(0, 4)),
                            ],
                          ),
                          child: Row(
                            children: [
                              Column(
                                children: [
                                  Text(avgRating.toStringAsFixed(1), style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Colors.amber)),
                                  Row(
                                    children: [
                                      ...List.generate(avgRating.floor(), (i) => const Icon(Icons.star, size: 14, color: Color(0xFFF9A825))),
                                      if (avgRating % 1 > 0) const Icon(Icons.star_half, size: 14, color: Color(0xFFF9A825)),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text('${myReviews.length} ${_t('Reviews', 'جائزے', 'Reviews')}', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                                ],
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                child: Column(
                                  children: List.generate(5, (index) {
                                    final starCount = 5 - index;
                                    final count = myReviews.where((r) => r.rating.round() == starCount).length;
                                    final percent = myReviews.isEmpty ? 0.0 : count / myReviews.length;
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: Row(
                                        children: [
                                          Text('$starCount', style: TextStyle(fontSize: 12, color: Colors.grey[600], fontWeight: FontWeight.bold)),
                                          const SizedBox(width: 4),
                                          const Icon(Icons.star_rounded, size: 12, color: Colors.amber),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: ClipRRect(
                                              borderRadius: BorderRadius.circular(4),
                                              child: LinearProgressIndicator(
                                                value: percent,
                                                minHeight: 6,
                                                backgroundColor: isDark ? Colors.grey[800] : Colors.grey[200],
                                                valueColor: const AlwaysStoppedAnimation<Color>(Colors.amber),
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
                    }
                  ),
                ],
                const Divider(thickness: 1, height: 20),
                Expanded(child: myReviews.isEmpty
                    ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.star_outline, size: 60, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(_t('No reviews yet', 'ابھی کوئی جائزہ نہیں', 'Abhi koi review nahi'),
                      style: TextStyle(fontSize: 16, color: Colors.grey[500])),
                ]))
                    : ListView.builder(controller: sc, padding: const EdgeInsets.all(16), itemCount: myReviews.length,
                    itemBuilder: (context, index) {
                      final rev = myReviews[index];
                      final farmerName = _getFarmerNameByPhone(rev.fromPhone);
                      final farmerPicFuture = _getFarmerProfilePic(rev.fromPhone);

                      return FutureBuilder<String?>(
                        future: farmerPicFuture,
                        builder: (context, picSnapshot) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF8F9FA),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.grey.withAlpha(25)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    PersonPhotoHelper.avatar(photoPath: picSnapshot.data, name: farmerName, color: Colors.green[700]!, size: 48, fontSize: 16),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(farmerName,
                                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16,
                                                  color: isDark ? Colors.white : Colors.black,
                                                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                                          Text('+92 ${rev.fromPhone}',
                                              style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(_getFullDateTime(rev.createdAt),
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
                                      decoration: BoxDecoration(color: Color(0xFFF9A825).withAlpha(25), borderRadius: BorderRadius.circular(20)),
                                      child: Text(_getRatingText(rev.rating),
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
                        },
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

  // ==================== DEAL METHODS ====================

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
      final d = _lastDeletedDeal!;
      await appDatabase.insertDeal(DealsCompanion(
        id: Value(d.id),
        operatorPhone: Value(d.operatorPhone),
        farmerPhone: Value(d.farmerPhone),
        fasalInfoId: Value(d.fasalInfoId),
        status: Value(d.status),
        notes: Value(d.notes),
        cropType: Value(d.cropType),
        acres: Value(d.acres),
        location: Value(d.location),
        readyPercent: Value(d.readyPercent),
        offerPrice: Value(d.offerPrice),
        farmerName: Value(d.farmerName),
        message: Value(d.message),
        createdAt: Value(d.createdAt),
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

  Future<void> _updateDealStatus(int dealId, String status) async {
    final success = await appDatabase.updateDealStatus(dealId, status);
    if (success) {
      await _loadData();
      dataSyncNotifier.notifyDataChanged(screenName: 'OperatorDealsScreen');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(status == 'accepted' ? _t('Deal accepted!', 'سودا منظور ہو گیا!', 'Deal accepted!') : _t('Deal rejected!', 'سودا مسترد ہو گیا!', 'Deal rejected!')),
            backgroundColor: status == 'accepted' ? Colors.green : Colors.red,
          )
        );
      }
    }
  }

  void _showCounterOfferDialog(Deal deal) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final priceStr = deal.offerPrice > 0 ? deal.offerPrice.toStringAsFixed(0) : _dealPrice(deal);
    final TextEditingController priceCtrl = TextEditingController(text: priceStr);
    final TextEditingController msgCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.handshake_rounded, color: Colors.orange),
              const SizedBox(width: 8),
              Text(_t('Counter Offer', 'جوابی پیشکش', 'Counter Offer'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null, fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: priceCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: _t('New Price (Rs)', 'نئی قیمت (روپے)', 'Nai Qeemat (Rs)'),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.attach_money_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: msgCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: _t('Message to Farmer', 'کسان کے لیے پیغام', 'Kisan ke liye paigham'),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.message_rounded),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(_t('Cancel', 'منسوخ', 'Cancel'), style: const TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () async {
                final newPrice = double.tryParse(priceCtrl.text) ?? deal.offerPrice;
                final newMsg = "${_t('Operator:', 'آپریٹر:', 'Operator:')} ${msgCtrl.text}";
                
                await appDatabase.updateDeal(DealsCompanion(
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
                ));
                await _loadData();
                dataSyncNotifier.notifyDataChanged(screenName: 'OperatorDealsScreen');
                if (!context.mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(_t('Counter offer sent!', 'جوابی پیشکش بھیج دی گئی!', 'Counter offer sent!')),
                      backgroundColor: Colors.green,
                    ),
                  );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(_t('Send', 'بھیجیں', 'Bhejein'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
            ),
          ],
        ),
      ),
    );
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
          textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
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
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black,
                        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                const SizedBox(height: 8),
                Text(farmerName,
                    style: TextStyle(fontSize: 14, color: Colors.grey[500])),
                if (allReviews.isNotEmpty) ...[
                  Builder(
                    builder: (context) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.amber.withAlpha(51)),
                            boxShadow: [
                              BoxShadow(color: Colors.amber.withAlpha(12), blurRadius: 10, offset: const Offset(0, 4)),
                            ],
                          ),
                          child: Row(
                            children: [
                              Column(
                                children: [
                                  Text(avgRating.toStringAsFixed(1), style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Colors.amber)),
                                  Row(
                                    children: [
                                      ...List.generate(avgRating.floor(), (i) => const Icon(Icons.star, size: 14, color: Color(0xFFF9A825))),
                                      if (avgRating % 1 > 0) const Icon(Icons.star_half, size: 14, color: Color(0xFFF9A825)),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text('${allReviews.length} ${_t('Reviews', 'جائزے', 'Reviews')}', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                                ],
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                child: Column(
                                  children: List.generate(5, (index) {
                                    final starCount = 5 - index;
                                    final count = allReviews.where((r) => r.rating.round() == starCount).length;
                                    final percent = allReviews.isEmpty ? 0.0 : count / allReviews.length;
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: Row(
                                        children: [
                                          Text('$starCount', style: TextStyle(fontSize: 12, color: Colors.grey[600], fontWeight: FontWeight.bold)),
                                          const SizedBox(width: 4),
                                          const Icon(Icons.star_rounded, size: 12, color: Colors.amber),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: ClipRRect(
                                              borderRadius: BorderRadius.circular(4),
                                              child: LinearProgressIndicator(
                                                value: percent,
                                                minHeight: 6,
                                                backgroundColor: isDark ? Colors.grey[800] : Colors.grey[200],
                                                valueColor: const AlwaysStoppedAnimation<Color>(Colors.amber),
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
                    }
                  ),
                ],
                const Divider(thickness: 1, height: 20),
                Expanded(child: allReviews.isEmpty
                    ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.star_outline, size: 60, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(_t('No reviews yet', 'ابھی کوئی جائزہ نہیں', 'Abhi koi review nahi'),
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
                          border: Border.all(color: Colors.grey.withAlpha(25)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(width: 48, height: 48,
                                  decoration: BoxDecoration(
                                    color: rev.fromRole == 'farmer' ? Colors.green.withAlpha(30) : Colors.orange.withAlpha(30),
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
                                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16,
                                              color: isDark ? Colors.white : Colors.black,
                                              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                                      Text('+92 ${rev.fromPhone}',
                                          style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(_getFullDateTime(rev.createdAt),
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
                                  decoration: BoxDecoration(color: Color(0xFFF9A825).withAlpha(25), borderRadius: BorderRadius.circular(20)),
                                  child: Text(_getRatingText(rev.rating),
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

  // ==================== GIVE REVIEW DIALOG (FIXED - WITH OPERATOR PICTURE & NAME) ====================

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
    final farmerPhone = _getFarmerPhoneFromDeal(deal);
    final farmerPicPath = await _getFarmerProfilePic(farmerPhone);

    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setS) {
          String ratingText = _getRatingText(rating);
          return Directionality(
            textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
            child: AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              contentPadding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
              title: Row(
                children: [
                  // OPERATOR PICTURE
                  PersonPhotoHelper.avatar(
                    photoPath: _operatorProfilePicPath,
                    name: _operatorName,
                    color: Colors.green[700]!,
                    size: 45,
                    fontSize: 16,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // OPERATOR NAME
                        Text(
                          _operatorName,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black,
                          ),
                        ),
                        // OPERATOR PHONE
                        Text(
                          _operatorPhone.getDisplayPhone(),
                          style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                        ),
                      ],
                    ),
                  ),
                  // EDIT/NEW BADGE
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isEditing ? Colors.blue.withAlpha(25) : Colors.green.withAlpha(25),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      isEditing ? _t('Edit', 'ترمیم', 'Edit') : _t('New', 'نیا', 'New'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: isEditing ? Colors.blue[700] : Colors.green[700],
                      ),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Farmer Profile Picture and Name
                    Row(
                      children: [
                        PersonPhotoHelper.avatar(photoPath: farmerPicPath, name: farmerName, color: Colors.green[700]!, size: 50, fontSize: 16),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(farmerName,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? Colors.white : Colors.black,
                                  )),
                              Text('+92 $farmerPhone',
                                  style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: Colors.green.withAlpha(25), borderRadius: BorderRadius.circular(16)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.grass_rounded, size: 12, color: Colors.green[600]),
                              const SizedBox(width: 4),
                              Text(cropName,
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Colors.green[700])),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(_t('Rating', 'ریٹنگ', 'Rating'),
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
                      decoration: BoxDecoration(color: Colors.amber.withAlpha(25), borderRadius: BorderRadius.circular(20)),
                      child: Text(ratingText,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.amber[800])),
                    ),
                    const SizedBox(height: 16),
                    VoiceTextField(
                      controller: TextEditingController(text: comment),
                      onChanged: (value) => comment = value,
                      maxLines: 2,
                      textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                      decoration: InputDecoration(
                        hintText: _t('Write your review...', 'اپنا جائزہ لکھیں...', 'Apna review likhein...'),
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
                            child: Text(_t('Cancel', 'منسوخ', 'Cancel')),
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
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(isEditing
                                        ? _t('Review updated!', 'جائزہ اپ ڈیٹ!', 'Review updated!')
                                        : _t('Review submitted!', 'جائزہ جمع!', 'Review submitted!')),
                                    backgroundColor: isEditing ? Colors.blue : Colors.green,
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isEditing ? Colors.blue : Colors.green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: Text(isEditing ? _t('Update', 'اپڈیٹ', 'Update') : _t('Submit', 'جمع', 'Submit')),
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

  // ==================== BUILD ====================

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = const Color(0xFF2E7D32);
    final filteredDeals = _filteredDeals;
    final myReviewsCount = _getMyReviews().length;

    return Directionality(
      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF8F9FA),
        appBar: AppBar(
          actions: const [LanguageMenuButton()],
          title: Text(
            _t('My Deals', 'میرے سودے', 'My Deals'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
          ),
          centerTitle: true,
          backgroundColor: primary,
          foregroundColor: Colors.white,
        ),
        body: RefreshIndicator(
          onRefresh: _loadData,
          color: primary,
          child: Column(
            children: [
              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Center(
                  child: GestureDetector(
                    onTap: _showMyReviews,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [primary, primary.withAlpha(204)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: primary.withAlpha(51),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PersonPhotoHelper.avatar(photoPath: _operatorProfilePicPath, name: _operatorName, color: Colors.green[700]!, size: 28, fontSize: 12),
                          const SizedBox(width: 8),
                          Text(
                            myReviewsCount > 0
                                ? '$_operatorName ($myReviewsCount)'
                                : _operatorName,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              Container(
                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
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
                child: _operatorPhone.isEmpty || _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : filteredDeals.isEmpty
                    ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.handshake_outlined, size: 80, color: Colors.grey.withAlpha(100)),
                      const SizedBox(height: 16),
                      Text(_t('No deals found', 'کوئی سودا نہیں', 'Koi sauda nahi'),
                          style: TextStyle(fontSize: 16, color: Colors.grey[500])),
                      const SizedBox(height: 8),
                      Text(_t('Send deals from Fasal Map screen', 'فصل نقشے سے سودے بھیجیں', 'Fasal map se sauday bhejein'),
                          style: TextStyle(fontSize: 12, color: Colors.grey[400])),
                    ],
                  ),
                )
                    : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: filteredDeals.length,
                  itemBuilder: (context, index) {
                    final deal = filteredDeals[index];
                    final price = _dealPrice(deal);
                    final fasal = _getFasalInfo(deal.fasalInfoId);
                    final isDeleted = fasal == null || fasal.isDeleted;
                    final cropDisplay = _getCropDisplayText(deal.fasalInfoId);
                    final farmerName = _getFarmerNameFromDeal(deal);
                    final farmerPhone = _getFarmerPhoneFromDeal(deal);
                    final operatorReview = _getOperatorReviewForFarmer(deal.farmerPhone);
                    final allReviewsAboutFarmer = _getAllReviewsAboutFarmer(deal.farmerPhone);
                    final totalReviews = allReviewsAboutFarmer.length;
                    final hasOperatorReviewed = operatorReview != null;
                    final avgRating = totalReviews > 0 ? allReviewsAboutFarmer.fold(0.0, (s, r) => s + r.rating) / totalReviews : 0;
                    final statusText = _getStatusText(deal.status);
                    final statusColor = _getStatusColor(deal.status);
                    final farmerPicFuture = _getFarmerProfilePic(farmerPhone);

                    return TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: Duration(milliseconds: 300 + (index * 80)),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) => Opacity(
                        opacity: value.clamp(0.0, 1.0),
                        child: Transform.translate(
                          offset: Offset(0, 20 * (1 - value.clamp(0.0, 1.0))),
                          child: child,
                        ),
                      ),
                      child: Dismissible(
                        key: Key(deal.id.toString()),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(20)),
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.delete_rounded, color: Colors.white, size: 28),
                              const SizedBox(height: 4),
                              Text(_t('Delete', 'حذف', 'Delete'),
                                  style: const TextStyle(color: Colors.white, fontSize: 12)),
                            ],
                          ),
                        ),
                        confirmDismiss: (_) async { _deleteDeal(deal); return false; },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: statusColor.withAlpha(isDark ? 30 : 15),
                                blurRadius: 15,
                                offset: const Offset(0, 6),
                              ),
                            ],
                            gradient: LinearGradient(
                              colors: isDark
                                  ? [const Color(0xFF1E1E1E), const Color(0xFF252525)]
                                  : [Colors.white, const Color(0xFFFAFAFA)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            border: Border.all(
                              color: isDark ? Colors.white.withAlpha(15) : statusColor.withAlpha(20),
                              width: 1,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(color: statusColor.withAlpha(25), borderRadius: BorderRadius.circular(12)),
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
                                          Row(
                                            children: [
                                              Text(
                                                cropDisplay,
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 15,
                                                  color: isDeleted ? Colors.red : (isDark ? Colors.white : Colors.black),
                                                ),
                                              ),
                                              if (isDeleted) ...[
                                                const SizedBox(width: 8),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: Colors.red.withAlpha(25),
                                                    borderRadius: BorderRadius.circular(8),
                                                  ),
                                                  child: Text(
                                                    _t('Deleted', 'حذف شدہ', 'Deleted'),
                                                    style: TextStyle(
                                                      fontSize: 9,
                                                      fontWeight: FontWeight.w500,
                                                      color: Colors.red.shade700,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                          Text(farmerName,
                                              style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                                          if (totalReviews > 0)
                                            Row(
                                              children: [
                                                ...List.generate(avgRating.floor(), (i) => const Icon(Icons.star, size: 10, color: Color(0xFFF9A825))),
                                                if (avgRating % 1 > 0) const Icon(Icons.star_half, size: 10, color: Color(0xFFF9A825)),
                                                const SizedBox(width: 4),
                                                Text('($totalReviews)',
                                                    style: TextStyle(fontSize: 9, color: Colors.grey[500])),
                                              ],
                                            ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(color: statusColor.withAlpha(25), borderRadius: BorderRadius.circular(10)),
                                      child: Text(
                                        statusText,
                                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                FutureBuilder<String?>(
                                  future: farmerPicFuture,
                                  builder: (context, snapshot) {
                                    return Row(
                                      children: [
                                        PersonPhotoHelper.avatar(photoPath: snapshot.data, name: farmerName, color: Colors.green[700]!, size: 40, fontSize: 14),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(farmerName,
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w600,
                                                    color: isDark ? Colors.white : Colors.black,
                                                  )),
                                              Text('+92 $farmerPhone',
                                                  style: TextStyle(fontSize: 10, color: Colors.grey[500])),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(color: Colors.green.withAlpha(25), borderRadius: BorderRadius.circular(6)),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Text('Rs ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.green)),
                                              Text(price,
                                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.green)),
                                            ],
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                                const SizedBox(height: 10),
                                // Deal Details Section (Acreage, Location, Readiness, Message)
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: isDark ? const Color(0xFF2A2A2D) : const Color(0xFFF9F9FA),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: Colors.grey.withAlpha(isDark ? 25 : 51)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (deal.acres > 0)
                                        Padding(
                                          padding: const EdgeInsets.only(bottom: 6),
                                          child: Row(
                                            children: [
                                              Icon(Icons.square_foot_rounded, size: 14, color: Colors.grey[500]),
                                              const SizedBox(width: 6),
                                              Text(
                                                '${_t('Acres', 'ایکڑ', 'Acres')}: ${deal.acres.toStringAsFixed(1)}',
                                                style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[300] : Colors.grey[700]),
                                              ),
                                            ],
                                          ),
                                        ),
                                      if (deal.location.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(bottom: 6),
                                          child: Row(
                                            children: [
                                              Icon(Icons.location_on_rounded, size: 14, color: Colors.grey[500]),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  '${_t('Location', 'مقام', 'Location')}: ${deal.location}',
                                                  style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[300] : Colors.grey[700]),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      if (deal.readyPercent > 0)
                                        Padding(
                                          padding: const EdgeInsets.only(bottom: 6),
                                          child: Row(
                                            children: [
                                              Icon(Icons.trending_up_rounded, size: 14, color: Colors.grey[500]),
                                              const SizedBox(width: 6),
                                              Text(
                                                '${_t('Ready Status', 'تیاری کی حالت', 'Tayari ki haalat')}: ${deal.readyPercent.toInt()}%',
                                                style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[300] : Colors.grey[700]),
                                              ),
                                            ],
                                          ),
                                        ),
                                      if (deal.message.isNotEmpty) ...[
                                        const SizedBox(height: 10),
                                        Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: Colors.orange.withAlpha(20),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(color: Colors.orange.withAlpha(51)),
                                          ),
                                          child: Row(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                               const Icon(Icons.message_rounded, size: 14, color: Colors.orange),
                                               const SizedBox(width: 8),
                                               Expanded(
                                                 child: Text(deal.message, style: TextStyle(fontSize: 12, color: isDark ? Colors.white : Colors.black87, fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                                               ),
                                            ],
                                          ),
                                        ),
                                      ],
                                      if (deal.voiceNotePath != null && deal.voiceNotePath!.isNotEmpty) ...[
                                        const SizedBox(height: 10),
                                        Align(
                                          alignment: isUrdu ? Alignment.centerRight : Alignment.centerLeft,
                                          child: VoiceNotePlayer(
                                            audioPath: deal.voiceNotePath!,
                                            isDark: isDark,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Icon(Icons.access_time_rounded, size: 10, color: Colors.grey[500]),
                                    const SizedBox(width: 4),
                                    Text(_getFullDateTime(deal.createdAt),
                                        style: TextStyle(fontSize: 9, color: Colors.grey[500])),
                                  ],
                                ),
                                    if (deal.status == 'pending') ...[
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: OutlinedButton.icon(
                                              onPressed: () => _updateDealStatus(deal.id, 'rejected'),
                                              icon: const Icon(Icons.close_rounded, size: 16, color: Colors.red),
                                              label: Text(_t('Reject', 'مسترد', 'Reject'), style: const TextStyle(fontSize: 12, color: Colors.red)),
                                              style: OutlinedButton.styleFrom(
                                                side: const BorderSide(color: Colors.red),
                                                padding: const EdgeInsets.symmetric(vertical: 8),
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: ElevatedButton.icon(
                                              onPressed: () => _updateDealStatus(deal.id, 'accepted'),
                                              icon: const Icon(Icons.check_rounded, size: 16),
                                              label: Text(_t('Accept', 'قبول', 'Accept'), style: const TextStyle(fontSize: 12)),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: Colors.green,
                                                foregroundColor: Colors.white,
                                                padding: const EdgeInsets.symmetric(vertical: 8),
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: OutlinedButton.icon(
                                              onPressed: () => _showCounterOfferDialog(deal),
                                              icon: const Icon(Icons.handshake_rounded, size: 16, color: Colors.orange),
                                              label: Text(_t('Counter Offer', 'جوابی پیشکش', 'Counter Offer'), style: const TextStyle(fontSize: 12, color: Colors.orange)),
                                              style: OutlinedButton.styleFrom(
                                                side: const BorderSide(color: Colors.orange),
                                                padding: const EdgeInsets.symmetric(vertical: 8),
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: OutlinedButton.icon(
                                              onPressed: () {
                                                Navigator.push(context, MaterialPageRoute(
                                                  builder: (_) => ChatScreen(
                                                    currentPhone: _operatorPhone,
                                                    otherPhone: farmerPhone,
                                                    otherName: farmerName,
                                                  ),
                                                ));
                                              },
                                              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16, color: Colors.blue),
                                              label: Text(_t('Chat', 'چیٹ', 'Chat'), style: const TextStyle(fontSize: 12, color: Colors.blue)),
                                              style: OutlinedButton.styleFrom(
                                                side: const BorderSide(color: Colors.blue),
                                                padding: const EdgeInsets.symmetric(vertical: 8),
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
                                      if (!_dealsWithJobs.contains(deal.id))
                                        Expanded(
                                          child: ElevatedButton.icon(
                                            onPressed: () => _createJobFromDeal(deal),
                                            icon: const Icon(Icons.work_outline_rounded, size: 16),
                                            label: Text(_t('Create Job', 'کام بنائیں', 'Kaam Banayein'),
                                                style: const TextStyle(fontSize: 12)),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: primary,
                                              foregroundColor: Colors.white,
                                              padding: const EdgeInsets.symmetric(vertical: 10),
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                            ),
                                          ),
                                        )
                                      else
                                        Expanded(
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(Icons.check_circle, size: 14, color: Colors.green[600]),
                                              const SizedBox(width: 6),
                                              Text(
                                                _t('Job created', 'کام بن چکا', 'Kaam ban chuka'),
                                                style: TextStyle(fontSize: 11, color: Colors.green[700]),
                                              ),
                                            ],
                                          ),
                                        ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: () {
                                            Navigator.push(context, MaterialPageRoute(
                                              builder: (_) => ChatScreen(
                                                currentPhone: _operatorPhone,
                                                otherPhone: farmerPhone,
                                                otherName: farmerName,
                                              ),
                                            ));
                                          },
                                          icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16, color: Colors.blue),
                                          label: Text(_t('Chat', 'چیٹ', 'Chat'), style: const TextStyle(fontSize: 12, color: Colors.blue)),
                                          style: OutlinedButton.styleFrom(
                                            side: const BorderSide(color: Colors.blue),
                                            padding: const EdgeInsets.symmetric(vertical: 8),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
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
                                                  style: TextStyle(fontSize: 11, color: Colors.blue[400])),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: hasOperatorReviewed
                                            ? OutlinedButton(
                                          onPressed: () => _showGiveReviewDialog(deal, farmerName, cropDisplay),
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
                                                  style: TextStyle(fontSize: 11, color: Colors.amber[700])),
                                            ],
                                          ),
                                        )
                                            : ElevatedButton(
                                          onPressed: () => _showGiveReviewDialog(deal, farmerName, cropDisplay),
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
                                              Text(_t('Rate', 'دیں', 'Rate'),
                                                  style: TextStyle(fontSize: 11)),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (hasOperatorReviewed && operatorReview.comment.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(color: Colors.amber.withAlpha(20), borderRadius: BorderRadius.circular(10)),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(operatorReview.comment,
                                              style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                                              maxLines: 2, overflow: TextOverflow.ellipsis),
                                          const SizedBox(height: 6),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.end,
                                            children: [
                                              Icon(Icons.access_time_rounded, size: 10, color: Colors.grey[500]),
                                              const SizedBox(width: 4),
                                              Text(_getFullDateTime(operatorReview.createdAt),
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
                                              style: TextStyle(fontSize: 10, color: Colors.red.shade400)),
                                          style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 0)),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                                if (deal.status == 'cancelled' || isDeleted) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(color: Colors.grey.withAlpha(25), borderRadius: BorderRadius.circular(10)),
                                    child: Row(
                                      children: [
                                        Icon(Icons.info_outline_rounded, size: 14, color: Colors.grey.shade600),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            isDeleted ? _t('Crop was deleted by farmer', 'فصل کسان نے حذف کر دی', 'Fasal farmer ne delete kar di')
                                                : _t('This deal was cancelled', 'یہ سودا منسوخ کر دیا گیا', 'Yeh deal cancel kar di gayi'),
                                            style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                if (deal.status == 'rejected') ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(color: Colors.red.withAlpha(20), borderRadius: BorderRadius.circular(10)),
                                    child: Row(
                                      children: [
                                        Icon(Icons.info_outline_rounded, size: 14, color: Colors.red.shade400),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(_t('This deal was rejected', 'یہ سودا مسترد کر دیا گیا تھا', 'Yeh deal reject kar di gayi thi'),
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

  Widget _buildTabButton(String tab, String label, Color primary, bool isDark) {
    final isSelected = _selectedTab == tab;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = tab),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: isSelected ? primary.withAlpha(25) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: isSelected ? primary : Colors.grey.withAlpha(76), width: 1.5),
          ),
          child: Text(label, textAlign: TextAlign.center,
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