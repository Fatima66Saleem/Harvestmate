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
    } else {
      return _allDeals.where((d) => d.status == 'rejected').toList();
    }
  }

  bool _hasReviewedFarmer(String farmerPhone) {
    return _allReviews.any(
            (r) => r.fromPhone == _operatorPhone && r.toPhone == farmerPhone
    );
  }

  Review? _getReviewForFarmer(String farmerPhone) {
    try {
      return _allReviews.firstWhere(
              (r) => r.fromPhone == _operatorPhone && r.toPhone == farmerPhone
      );
    } catch (e) {
      return null;
    }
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

  String _getCropName(int fasalInfoId) {
    final fasal = _allFasals.firstWhere(
          (f) => f.id == fasalInfoId,
      orElse: () => FasalInfoData(
        id: 0,
        farmerPhone: '',
        farmerName: '',
        cropType: _t('Unknown', 'نامعلوم', 'Unknown'),
        acres: 0,
        readyPercent: 0,
        location: '',
        photoPath: null,
        notes: '',
        isAvailable: false,
        updatedAt: DateTime.now(),
      ),
    );
    return fasal.cropType;
  }

  String _getFarmerName(int fasalInfoId) {
    final fasal = _allFasals.firstWhere(
          (f) => f.id == fasalInfoId,
      orElse: () => FasalInfoData(
        id: 0,
        farmerPhone: '',
        farmerName: _t('Unknown', 'نامعلوم', 'Unknown'),
        cropType: '',
        acres: 0,
        readyPercent: 0,
        location: '',
        photoPath: null,
        notes: '',
        isAvailable: false,
        updatedAt: DateTime.now(),
      ),
    );
    return fasal.farmerName;
  }

  String _parsePriceFromNotes(String notes) {
    final regex = RegExp(r'Price: PKR (\d+)');
    final match = regex.firstMatch(notes);
    if (match != null) {
      return match.group(1)!;
    }
    return '0';
  }

  String _t(String en, String ur, String roman) {
    if (_selectedLang == 'ur') return ur;
    if (_selectedLang == 'roman_ur') return roman;
    return en;
  }

  bool get isUrdu => _selectedLang == 'ur';

  void _deleteDeal(Deal deal) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(_t('Delete Deal', 'سودا حذف کریں', 'Deal Hatao')),
          content: Text(_t('Are you sure you want to delete this deal?', 'کیا آپ واقعی یہ سودا حذف کرنا چاہتے ہیں؟', 'Kya aap waqai yeh deal delete karna chahte hain?')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_t('Cancel', 'منسوخ', 'Cancel'))),
            ElevatedButton(onPressed: () => Navigator.pop(context, true), style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white), child: Text(_t('Delete', 'حذف کریں', 'Delete'))),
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
            if (mounted) {
              _lastDeletedDeal = null;
            }
          });
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(_t('Error deleting deal', 'سودا حذف کرنے میں خرابی', 'Error deleting deal')), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  void _undoDelete() async {
    if (_lastDeletedDeal == null) return;
    try {
      await appDatabase.insertDeal(
        DealsCompanion(
          operatorPhone: Value(_operatorPhone),
          farmerPhone: Value(_lastDeletedDeal!.farmerPhone),
          fasalInfoId: Value(_lastDeletedDeal!.fasalInfoId),
          status: Value(_lastDeletedDeal!.status),
          notes: Value(_lastDeletedDeal!.notes),
        ),
      );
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
          SnackBar(content: Text(_t('Error restoring deal', 'سودا واپس لانے میں خرابی', 'Error restoring deal')), backgroundColor: Colors.red),
        );
      }
    } finally {
      _lastDeletedDeal = null;
      _undoTimer?.cancel();
    }
  }

  // ✅ REVIEW DIALOG WITH EDIT & RATING TEXT
  void _showReviewDialog(Deal deal, String farmerName, String cropName) async {
    String comment = '';
    double rating = 5.0;
    bool isEditing = false;
    int? existingReviewId;

    // Check if already reviewed
    final existingReview = _getReviewForFarmer(deal.farmerPhone);
    if (existingReview != null) {
      isEditing = true;
      existingReviewId = existingReview.id;
      rating = existingReview.rating;
      comment = existingReview.comment;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            // Update rating text when rating changes
            String ratingText = _getRatingText(rating);

            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              title: Text(
                isEditing
                    ? _t('Edit Review', 'ریویو میں ترمیم کریں', 'Review mein tarmeem karein')
                    : _t('Review Farmer', 'کسان کو ریویو دیں', 'Kisan ko review dein'),
                style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$farmerName - $cropName',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _t('Rating', 'ریٹنگ', 'Rating'),
                      style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        return IconButton(
                          icon: Icon(
                            index < rating ? Icons.star : Icons.star_border,
                            color: Colors.amber,
                            size: 28,
                          ),
                          onPressed: () {
                            setStateDialog(() {
                              rating = index + 1.0;
                              ratingText = _getRatingText(rating);
                            });
                          },
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                        );
                      }),
                    ),
                    const SizedBox(height: 4),
                    // ✅ Rating Text (Bad, Fair, Good, etc.)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        ratingText,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.amber[800],
                          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: TextEditingController(text: comment),
                      onChanged: (value) => comment = value,
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: _t('Write review...', 'ریویو لکھیں...', 'Review likhein...'),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        filled: true,
                        fillColor: isDark ? Colors.grey[800] : Colors.grey[100],
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      style: TextStyle(fontSize: 14, fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(_t('Cancel', 'منسوخ', 'Cancel')),
                ),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    try {
                      if (isEditing && existingReviewId != null) {
                        // Update existing review
                        await appDatabase.updateReview(
                          ReviewsCompanion(
                            id: Value(existingReviewId),
                            fromPhone: Value(_operatorPhone),
                            toPhone: Value(deal.farmerPhone),
                            fromRole: const Value('operator'),
                            rating: Value(rating),
                            comment: Value(comment),
                            createdAt: Value(DateTime.now()),
                          ),
                        );
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(_t('Review updated!', 'ریویو اپڈیٹ ہو گیا!', 'Review update ho gaya!')),
                              backgroundColor: Colors.blue,
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        }
                      } else {
                        // Insert new review
                        await appDatabase.insertReview(
                          ReviewsCompanion(
                            fromPhone: Value(_operatorPhone),
                            toPhone: Value(deal.farmerPhone),
                            fromRole: const Value('operator'),
                            rating: Value(rating),
                            comment: Value(comment),
                            createdAt: Value(DateTime.now()),
                          ),
                        );
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(_t('Review submitted!', 'ریویو جمع ہو گیا!', 'Review submit ho gaya!')),
                              backgroundColor: Colors.green,
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        }
                      }
                      await _loadData();
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(_t('Error submitting review', 'ریویو جمع کرنے میں خرابی', 'Error submitting review')),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isEditing ? Colors.blue : Colors.green,
                  ),
                  child: Text(isEditing
                      ? _t('Update', 'اپڈیٹ کریں', 'Update')
                      : _t('Submit', 'جمع کریں', 'Submit')),
                ),
              ],
            );
          },
        );
      },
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

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _t('My Deals', 'میرے سودے', 'Mere Saude'),
          style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
        ),
      ),
      body: _operatorPhone.isEmpty || _isLoading
          ? Center(child: CircularProgressIndicator(color: primary))
          : Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                _buildTabButton('all', _t('All', 'سب', 'All'), primary, isDark),
                const SizedBox(width: 8),
                _buildTabButton('pending', _t('Pending', 'زیر التواء', 'Pending'), primary, isDark),
                const SizedBox(width: 8),
                _buildTabButton('accepted', _t('Accepted', 'منظور', 'Accepted'), primary, isDark),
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
                  Icon(Icons.handshake_outlined, size: 80, color: Colors.grey.withValues(alpha: 0.4)),
                  const SizedBox(height: 16),
                  Text(
                    _t('No deals found', 'کوئی سودا نہیں', 'Koi sauda nahi'),
                    style: TextStyle(fontSize: 16, color: Colors.grey[500]),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _t('Send deals from Fasal Map screen', 'فصل نقشے سے سودے بھیجیں', 'Fasal map se sauday bhejein'),
                    style: TextStyle(fontSize: 13, color: Colors.grey[400]),
                  ),
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: filteredDeals.length,
                itemBuilder: (context, index) {
                  final deal = filteredDeals[index];
                  final price = _parsePriceFromNotes(deal.notes);
                  final cropName = _getCropName(deal.fasalInfoId);
                  final farmerName = _getFarmerName(deal.fasalInfoId);
                  final hasReviewed = _hasReviewedFarmer(deal.farmerPhone);
                  final existingReview = _getReviewForFarmer(deal.farmerPhone);

                  return Dismissible(
                    key: Key(deal.id.toString()),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.delete_rounded, color: Colors.white, size: 28),
                          Text('Delete', style: TextStyle(color: Colors.white, fontSize: 12)),
                        ],
                      ),
                    ),
                    confirmDismiss: (_) async {
                      _deleteDeal(deal);
                      return false;
                    },
                    child: TweenAnimationBuilder<double>(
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
                            Row(
                              children: [
                                Container(
                                  width: 50,
                                  height: 50,
                                  decoration: BoxDecoration(
                                    color: _getStatusColor(deal.status).withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    deal.status == 'accepted'
                                        ? Icons.check_circle_rounded
                                        : deal.status == 'rejected'
                                        ? Icons.cancel_rounded
                                        : Icons.pending_rounded,
                                    color: _getStatusColor(deal.status),
                                    size: 28,
                                  ),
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
                                          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${_t('Farmer', 'کسان', 'Kisan')}: $farmerName',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.grey[500],
                                          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: _getStatusColor(deal.status).withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    deal.status == 'pending'
                                        ? _t('Pending', 'زیر التواء', 'Pending')
                                        : deal.status == 'accepted'
                                        ? _t('Accepted ✓', 'منظور ✓', 'Accepted ✓')
                                        : _t('Rejected ✗', 'مسترد ✗', 'Rejected ✗'),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: _getStatusColor(deal.status),
                                      fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.green.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'PKR',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.green,
                                      fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    price,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (deal.notes.isNotEmpty)
                              Text(
                                deal.notes.replaceAll(RegExp(r'Price: PKR \d+\n'), ''),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[500],
                                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            const SizedBox(height: 8),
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

                            // ✅ REVIEW BUTTON (with Edit option if already reviewed)
                            if (deal.status == 'accepted') ...[
                              const SizedBox(height: 12),
                              hasReviewed
                                  ? Row(
                                children: [
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                                      decoration: BoxDecoration(
                                        color: Colors.amber.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          ...List.generate(
                                            existingReview?.rating.toInt() ?? 0,
                                                (index) => const Icon(Icons.star, color: Colors.amber, size: 16),
                                          ),
                                          ...List.generate(
                                            5 - (existingReview?.rating.toInt() ?? 0),
                                                (index) => const Icon(Icons.star_border, color: Colors.amber, size: 16),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            existingReview != null
                                                ? _getRatingText(existingReview.rating)
                                                : _t('Reviewed', 'ریویو دیا', 'Review diya'),
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.amber[700],
                                              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  // ✅ Edit Button
                                  IconButton(
                                    onPressed: () => _showReviewDialog(deal, farmerName, cropName),
                                    icon: Icon(Icons.edit, color: Colors.blue[400], size: 20),
                                    tooltip: _t('Edit Review', 'ریویو میں ترمیم', 'Review mein tarmeem'),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                                  ),
                                ],
                              )
                                  : SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: () => _showReviewDialog(deal, farmerName, cropName),
                                  icon: Icon(Icons.star_rate_rounded, color: Colors.amber[700]),
                                  label: Text(
                                    _t('Give Review', 'ریویو دیں', 'Review dein'),
                                    style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.amber[700],
                                    side: BorderSide(color: Colors.amber[700]!),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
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
          icon: const Icon(Icons.refresh_rounded),
          label: Text(
            _t('Refresh', 'ریفریش', 'Refresh'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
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
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? primary.withValues(alpha: 0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? primary : Colors.grey.withValues(alpha: 0.3),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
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

  Color _getStatusColor(String status) {
    if (status == 'accepted') return Colors.green;
    if (status == 'rejected') return Colors.red;
    return Colors.orange;
  }
}