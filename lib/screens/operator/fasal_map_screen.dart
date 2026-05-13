import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:drift/drift.dart' show Value;
import '../../db/database_instance.dart';
import '../../db/database.dart';
import '../../utils/language_manager.dart';

class FasalMapScreen extends StatefulWidget {
  const FasalMapScreen({super.key});

  @override
  State<FasalMapScreen> createState() => _FasalMapScreenState();
}

class _FasalMapScreenState extends State<FasalMapScreen>
    with TickerProviderStateMixin {
  // Language & Data
  String _selectedLang = 'en';
  String _operatorPhone = '';
  String _selectedCropFilter = 'All';
  List<FasalInfoData> _allFasals = [];
  List<FasalInfoData> _filteredFasals = [];
  List<Review> _allReviews = [];
  List<Deal> _allDeals = [];
  bool _isLoading = true;
  bool _isRefreshing = false;

  // Undo delete for DEALS only (not crops)
  Deal? _lastDeletedDeal;
  Timer? _undoTimer;

  // ==================== HELPER METHODS ====================

  List<String> get _cropFilters {
    if (_selectedLang == 'ur') {
      return ['سب', 'گندم', 'چاول', 'کپاس', 'گنا', 'مکئی', 'سورج مکھی'];
    } else if (_selectedLang == 'roman_ur') {
      return ['Sab', 'Gandum', 'Chawal', 'Kapas', 'Ganna', 'Makai', 'Suraj Mukhi'];
    }
    return ['All', 'Wheat', 'Rice', 'Cotton', 'Sugarcane', 'Corn', 'Sunflower'];
  }

  String _getEnglishCropForFilter(String displayCrop) {
    final Map<String, String> cropMap = {
      'گندم': 'Wheat', 'چاول': 'Rice', 'کپاس': 'Cotton', 'گنا': 'Sugarcane',
      'مکئی': 'Corn', 'سورج مکھی': 'Sunflower', 'سب': 'All',
      'Gandum': 'Wheat', 'Chawal': 'Rice', 'Kapas': 'Cotton', 'Ganna': 'Sugarcane',
      'Makai': 'Corn', 'Suraj Mukhi': 'Sunflower', 'Sab': 'All',
    };
    return cropMap[displayCrop] ?? displayCrop;
  }

  String _getDisplayCrop(String englishCrop) {
    if (_selectedLang == 'ur') {
      switch (englishCrop) {
        case 'Wheat': return 'گندم';
        case 'Rice': return 'چاول';
        case 'Cotton': return 'کپاس';
        case 'Sugarcane': return 'گنا';
        case 'Corn': return 'مکئی';
        case 'Sunflower': return 'سورج مکھی';
        default: return englishCrop;
      }
    } else if (_selectedLang == 'roman_ur') {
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

  String _t(String en, String ur, String roman) {
    if (_selectedLang == 'ur') return ur;
    if (_selectedLang == 'roman_ur') return roman;
    return en;
  }

  bool get isUrdu => _selectedLang == 'ur';

  Color _getReadyColor(double percent) {
    if (percent < 40) return Colors.red;
    if (percent < 70) return const Color(0xFFF57C00); // Orange
    return Colors.green;
  }

  String _formatDateTime(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (_selectedLang == 'ur') {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} سال پہلے';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} مہینے پہلے';
      if (diff.inDays > 0) return '${diff.inDays} دن پہلے';
      if (diff.inHours > 0) return '${diff.inHours} گھنٹے پہلے';
      if (diff.inMinutes > 0) return '${diff.inMinutes} منٹ پہلے';
      return 'ابھی ابھی';
    } else if (_selectedLang == 'roman_ur') {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} saal pehle';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} mahine pehle';
      if (diff.inDays > 0) return '${diff.inDays} din pehle';
      if (diff.inHours > 0) return '${diff.inHours} ghante pehle';
      if (diff.inMinutes > 0) return '${diff.inMinutes} minute pehle';
      return 'abhi abhi';
    } else {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} years ago';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} months ago';
      if (diff.inDays > 0) return '${diff.inDays} days ago';
      if (diff.inHours > 0) return '${diff.inHours} hours ago';
      if (diff.inMinutes > 0) return '${diff.inMinutes} minutes ago';
      return 'Just now';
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

  // ==================== DATA METHODS ====================

  Future<void> _loadLanguage() async {
    final lang = await LanguageManager.getSavedLanguage();
    if (mounted) setState(() => _selectedLang = lang);
  }

  Future<void> _loadOperatorPhone() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => _operatorPhone = prefs.getString('phone') ?? '');
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final allFasals = await appDatabase.getAllFasalInfo();
      final allReviews = await appDatabase.getAllReviews();
      final allDeals = await appDatabase.getAllDeals();

      if (mounted) {
        setState(() {
          _allFasals = allFasals.where((f) => f.isAvailable == true && f.isDeleted == false).toList();
          _allReviews = allReviews;
          _allDeals = allDeals;
        });
        _filterFasals();
      }
    } catch (e) {
      debugPrint('Error loading data: $e');
      if (mounted) _showSnackBar(_t('Error loading data', 'ڈیٹا لوڈ کرنے میں خرابی', 'Data load karne mein error'), Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _refreshData() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    await _loadData();
    if (mounted) setState(() => _isRefreshing = false);
  }

  void _filterFasals() {
    if (_selectedCropFilter == 'All' || _selectedCropFilter == 'سب' || _selectedCropFilter == 'Sab') {
      setState(() => _filteredFasals = _allFasals);
    } else {
      final englishCrop = _getEnglishCropForFilter(_selectedCropFilter);
      setState(() {
        _filteredFasals = _allFasals.where((f) => f.cropType == englishCrop).toList();
      });
    }
  }

  void _showSnackBar(String message, Color color, {int duration = 2}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, textDirection: TextDirection.ltr),
        backgroundColor: color,
        duration: Duration(seconds: duration),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ==================== DEAL METHODS (SEND, EDIT, DELETE, UNDO) ====================

  Future<void> _sendDeal(FasalInfoData fasal) async {
    final priceController = TextEditingController();
    final notesController = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final greenColor = Colors.green.shade700;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          titlePadding: const EdgeInsets.all(16),
          title: Row(
            children: [
              Icon(Icons.handshake_rounded, color: greenColor, size: 24),
              const SizedBox(width: 8),
              Text(
                _t('Send Deal Request', 'سودا بھیجیں', 'Deal Bhejein'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: greenColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      _buildFarmerInfoRow(Icons.person_rounded, _t('Farmer', 'کسان', 'Kisan'), fasal.farmerName, isDark),
                      const SizedBox(height: 6),
                      _buildFarmerInfoRow(Icons.phone_rounded, _t('Phone', 'فون', 'Phone'), '+92 ${fasal.farmerPhone}', isDark),
                      const SizedBox(height: 6),
                      _buildFarmerInfoRow(Icons.grass_rounded, _t('Crop', 'فصل', 'Fasal'), _getDisplayCrop(fasal.cropType), isDark),
                      const SizedBox(height: 6),
                      _buildFarmerInfoRow(Icons.crop_square_rounded, _t('Acres', 'ایکڑ', 'Acre'), fasal.acres.toStringAsFixed(1), isDark),
                      const SizedBox(height: 6),
                      _buildFarmerInfoRow(Icons.location_on_rounded, _t('Location', 'مقام', 'Muqam'), fasal.location, isDark),
                      const SizedBox(height: 6),
                      _buildFarmerInfoRow(Icons.percent_rounded, _t('Ready %', 'تیاری %', 'Tayari %'), '${fasal.readyPercent.toInt()}%', isDark),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: _t('Offer Price (PKR)', 'قیمت (روپے)', 'Qeemat (Rupees)'),
                    hintText: 'e.g. 250000',
                    prefixText: 'PKR ',
                    prefixStyle: const TextStyle(fontWeight: FontWeight.bold),
                    prefixIcon: const Icon(Icons.currency_rupee_rounded, size: 18),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesController,
                  maxLines: 2,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: _t('Notes (optional)', 'نوٹس (اختیاری)', 'Notes (optional)'),
                    hintText: _t('e.g., Ready for harvest next week', 'مثلاً اگلے ہفتے کٹائی کے لیے تیار', 'e.g., Harvest ready next week'),
                    prefixIcon: const Icon(Icons.note_rounded, size: 18),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(_t('Cancel', 'منسوخ', 'Cancel')),
            ),
            ElevatedButton(
              onPressed: () {
                if (priceController.text.trim().isNotEmpty) {
                  Navigator.pop(context, true);
                } else {
                  _showSnackBar(_t('Please enter price', 'قیمت درج کریں', 'Price darj karein'), Colors.red);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: greenColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(_t('Send', 'بھیجیں', 'Bhejein')),
            ),
          ],
        ),
      ),
    );

    if (result == true && priceController.text.trim().isNotEmpty) {
      try {
        await appDatabase.insertDeal(DealsCompanion(
          operatorPhone: Value(_operatorPhone),
          farmerPhone: Value(fasal.farmerPhone),
          fasalInfoId: Value(fasal.id),
          status: const Value('pending'),
          notes: Value(
              '💰 Price: PKR ${priceController.text.trim()}\n'
                  '🌾 Crop: ${_getDisplayCrop(fasal.cropType)}\n'
                  '📏 Acres: ${fasal.acres}\n'
                  '📍 Location: ${fasal.location}\n'
                  '📊 Ready: ${fasal.readyPercent.toInt()}%\n'
                  '👨‍🌾 Farmer: ${fasal.farmerName}\n'
                  '📞 Phone: +92 ${fasal.farmerPhone}\n'
                  '📝 Notes: ${notesController.text.trim()}'
          ),
        ));
        await _loadData();
        _showSnackBar(_t('✅ Deal sent!', '✅ سودا بھیج دیا!', '✅ Deal bhej diya!'), Colors.green);
      } catch (e) {
        _showSnackBar(_t('Error sending deal', 'سودا بھیجنے میں خرابی', 'Deal bhejne mein error'), Colors.red);
      }
    }
  }

  Future<void> _editDeal(Deal deal, FasalInfoData fasal) async {
    // Parse existing price from notes
    String existingPrice = '';
    String existingNotes = '';
    final priceMatch = RegExp(r'Price: PKR (\d+)').firstMatch(deal.notes);
    if (priceMatch != null) {
      existingPrice = priceMatch.group(1)!;
    }
    final notesMatch = RegExp(r'📝 Notes: (.+)$', multiLine: true).firstMatch(deal.notes);
    if (notesMatch != null) {
      existingNotes = notesMatch.group(1)!;
    }

    final priceController = TextEditingController(text: existingPrice);
    final notesController = TextEditingController(text: existingNotes);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final greenColor = Colors.green.shade700;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          titlePadding: const EdgeInsets.all(16),
          title: Row(
            children: [
              Icon(Icons.edit_rounded, color: Colors.blue, size: 24),
              const SizedBox(width: 8),
              Text(
                _t('Edit Deal', 'سودا ترمیم کریں', 'Deal Edit Karein'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: priceController,
                keyboardType: TextInputType.number,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  labelText: _t('Offer Price (PKR)', 'قیمت (روپے)', 'Qeemat (Rupees)'),
                  prefixText: 'PKR ',
                  prefixIcon: const Icon(Icons.currency_rupee_rounded, size: 18),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesController,
                maxLines: 2,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  labelText: _t('Notes (optional)', 'نوٹس (اختیاری)', 'Notes (optional)'),
                  prefixIcon: const Icon(Icons.note_rounded, size: 18),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(_t('Cancel', 'منسوخ', 'Cancel')),
            ),
            ElevatedButton(
              onPressed: () async {
                if (priceController.text.trim().isNotEmpty) {
                  // Update deal
                  final updatedNotes = deal.notes
                      .replaceAll(RegExp(r'💰 Price: PKR \d+'), '💰 Price: PKR ${priceController.text.trim()}')
                      .replaceAll(RegExp(r'📝 Notes: .*$', multiLine: true), '📝 Notes: ${notesController.text.trim()}');

                  await appDatabase.updateDeal(DealsCompanion(
                    id: Value(deal.id),
                    operatorPhone: Value(deal.operatorPhone),
                    farmerPhone: Value(deal.farmerPhone),
                    fasalInfoId: Value(deal.fasalInfoId),
                    status: Value(deal.status),
                    notes: Value(updatedNotes),
                    createdAt: Value(deal.createdAt),
                  ));
                  await _loadData();
                  Navigator.pop(context, true);
                  _showSnackBar(_t('✅ Deal updated!', '✅ سودا اپڈیٹ!', '✅ Deal update!'), Colors.green);
                } else {
                  _showSnackBar(_t('Please enter price', 'قیمت درج کریں', 'Price darj karein'), Colors.red);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
              child: Text(_t('Update', 'اپڈیٹ', 'Update')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteDealWithUndo(Deal deal) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_t('Delete Deal', 'سودا حذف کریں', 'Deal Hatao')),
        content: Text(_t('Are you sure?', 'کیا آپ یقین رکھتے ہیں؟', 'Kya aap sure hain?')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_t('Cancel', 'منسوخ', 'Cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: Text(_t('Delete', 'حذف', 'Delete')),
          ),
        ],
      ),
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
                onPressed: () => _undoDeleteDeal(),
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
        if (mounted) _showSnackBar(_t('Error', 'خرابی', 'Error'), Colors.red);
      }
    }
  }

  Future<void> _undoDeleteDeal() async {
    if (_lastDeletedDeal == null) return;
    try {
      await appDatabase.insertDeal(DealsCompanion(
        operatorPhone: Value(_lastDeletedDeal!.operatorPhone),
        farmerPhone: Value(_lastDeletedDeal!.farmerPhone),
        fasalInfoId: Value(_lastDeletedDeal!.fasalInfoId),
        status: Value(_lastDeletedDeal!.status),
        notes: Value(_lastDeletedDeal!.notes),
        createdAt: Value(_lastDeletedDeal!.createdAt),
      ));
      await _loadData();
      if (mounted) _showSnackBar(_t('Deal restored!', 'سودا واپس آ گیا!', 'Deal wapas aa gaya!'), Colors.green);
    } catch (e) {
      if (mounted) _showSnackBar(_t('Error', 'خرابی', 'Error'), Colors.red);
    } finally {
      _lastDeletedDeal = null;
      _undoTimer?.cancel();
    }
  }

  Widget _buildFarmerInfoRow(IconData icon, String label, String value, bool isDark) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.grey[600]),
        const SizedBox(width: 8),
        SizedBox(
          width: 60,
          child: Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[500])),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  // ==================== FARMER REVIEWS METHODS ====================

  List<Review> _getFarmerReviews(String farmerPhone) {
    return _allReviews.where((r) => r.toPhone == farmerPhone && r.fromRole == 'operator').toList();
  }

  double _getFarmerAverageRating(String farmerPhone) {
    final reviews = _getFarmerReviews(farmerPhone);
    if (reviews.isEmpty) return 0;
    return reviews.fold(0.0, (s, r) => s + r.rating) / reviews.length;
  }

  Future<void> _deleteReview(Review review) async {
    try {
      await appDatabase.deleteReview(review.id);
      await _loadData();
      _showSnackBar(_t('Review deleted', 'جائزہ حذف', 'Review delete'), Colors.orange);
    } catch (e) {
      _showSnackBar(_t('Error deleting review', 'حذف کرنے میں خرابی', 'Delete karne mein error'), Colors.red);
    }
  }

  void _showFarmerReviews(String farmerName, String farmerPhone) {
    final reviews = _getFarmerReviews(farmerPhone);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    double avgRating = _getFarmerAverageRating(farmerPhone);
    final greenColor = Colors.green.shade700;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.8,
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
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 50,
                  height: 5,
                  decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(3)),
                ),
                const SizedBox(height: 20),
                Text(
                  _t('Farmer Reviews', 'کسان کے جائزے', 'Kisan Ke Reviews'),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  farmerName,
                  style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                ),
                if (avgRating > 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ...List.generate(avgRating.floor(), (i) => const Icon(Icons.star, size: 18, color: Color(0xFFF9A825))),
                        if (avgRating % 1 > 0) const Icon(Icons.star_half, size: 18, color: Color(0xFFF9A825)),
                        const SizedBox(width: 10),
                        Text(
                          '${avgRating.toStringAsFixed(1)} (${reviews.length})',
                          style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                const Divider(thickness: 1, height: 20),
                Expanded(
                  child: reviews.isEmpty
                      ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.star_outline, size: 60, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          _t('No reviews yet', 'ابھی کوئی جائزہ نہیں', 'Abhi koi review nahi'),
                          style: TextStyle(fontSize: 16, color: Colors.grey[500]),
                        ),
                      ],
                    ),
                  )
                      : ListView.builder(
                    controller: sc,
                    padding: const EdgeInsets.all(16),
                    itemCount: reviews.length,
                    itemBuilder: (context, index) {
                      final rev = reviews[index];
                      return Dismissible(
                        key: Key(rev.id.toString()),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.delete_rounded, color: Colors.white, size: 24),
                              const SizedBox(height: 4),
                              Text(
                                _t('Delete', 'حذف', 'Delete'),
                                style: const TextStyle(color: Colors.white, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        confirmDismiss: (_) async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: Text(_t('Delete Review', 'جائزہ حذف کریں', 'Review Hatayein')),
                              content: Text(_t('Are you sure?', 'کیا آپ یقین رکھتے ہیں؟', 'Kya aap sure hain?')),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context, false),
                                  child: Text(_t('No', 'نہیں', 'No')),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: Text(_t('Yes', 'ہاں', 'Yes'), style: const TextStyle(color: Colors.red)),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            await _deleteReview(rev);
                          }
                          return false;
                        },
                        child: Container(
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
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: greenColor.withValues(alpha: 0.12),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.agriculture_rounded, size: 24, color: Colors.green),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _t('Operator', 'آپریٹر', 'Operator'),
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                            color: isDark ? Colors.white : Colors.black,
                                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                          ),
                                        ),
                                        Text(
                                          '+92 ${rev.fromPhone}',
                                          style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        _formatDateTime(rev.createdAt),
                                        style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                                      ),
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
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF9A825).withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      _getRatingText(rev.rating),
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFF9A825)),
                                    ),
                                  ),
                                ],
                              ),
                              if (rev.comment.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: isDark ? Colors.grey[800] : Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.format_quote_rounded, size: 16, color: Colors.grey[400]),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          rev.comment,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontStyle: FontStyle.italic,
                                            color: isDark ? Colors.grey[300] : Colors.grey[700],
                                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==================== CROP DETAILS (FULL INFO VIEW) ====================

  Future<bool> _checkFileExists(String path) async {
    try {
      return await File(path).exists();
    } catch (e) {
      return false;
    }
  }

  List<String> _getPhotoPaths(FasalInfoData fasal) {
    if (fasal.photoPath == null || fasal.photoPath!.isEmpty) return [];
    try {
      return List<String>.from(jsonDecode(fasal.photoPath!));
    } catch (e) {
      return [fasal.photoPath!];
    }
  }

  void _showFullScreenImage(String imagePath) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          children: [
            Center(
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: InteractiveViewer(
                  panEnabled: true,
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: Image.file(
                    File(imagePath),
                    fit: BoxFit.contain,
                    width: double.infinity,
                    height: double.infinity,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 40,
              right: 20,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close_rounded, color: Colors.white, size: 24),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCropDetails(FasalInfoData fasal) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final greenColor = Colors.green.shade700;
    final displayCrop = _getDisplayCrop(fasal.cropType);
    final readyColor = _getReadyColor(fasal.readyPercent);
    final farmerReviews = _getFarmerReviews(fasal.farmerPhone);
    final avgRating = _getFarmerAverageRating(fasal.farmerPhone);
    final photoPaths = _getPhotoPaths(fasal);

    // Get deals for this crop
    final cropDeals = _allDeals.where((d) => d.fasalInfoId == fasal.id).toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, scrollController) => Directionality(
          textDirection: TextDirection.ltr,
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 50,
                  height: 5,
                  decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(3)),
                ),
                const SizedBox(height: 20),
                Text(
                  _t('Complete Crop Details', 'مکمل فصل کی تفصیلات', 'Mukammal Fasal Ki Tafseelat'),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                ),
                const Divider(thickness: 1),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.all(20),
                    children: [
                      // Crop Photos Gallery
                      if (photoPaths.isNotEmpty) ...[
                        SizedBox(
                          height: 220,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: photoPaths.length,
                            itemBuilder: (context, index) => FutureBuilder<bool>(
                              future: _checkFileExists(photoPaths[index]),
                              builder: (context, snapshot) {
                                if (snapshot.hasData && snapshot.data == true) {
                                  return GestureDetector(
                                    onTap: () => _showFullScreenImage(photoPaths[index]),
                                    child: Container(
                                      margin: const EdgeInsets.only(right: 12),
                                      width: 200,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(20),
                                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 8)],
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(20),
                                        child: Image.file(
                                          File(photoPaths[index]),
                                          width: 200,
                                          height: 220,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                  );
                                }
                                return Container(
                                  width: 200,
                                  height: 220,
                                  margin: const EdgeInsets.only(right: 12),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.image_not_supported, size: 48, color: Colors.grey[400]),
                                        const SizedBox(height: 8),
                                        Text(
                                          _t('Image not found', 'تصویر نہیں ملی', 'Image nahi mili'),
                                          style: TextStyle(color: Colors.grey[500]),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],

                      // Farmer Information Section
                      _buildDetailSection(
                        title: _t('Farmer Information', 'کسان کی معلومات', 'Kisan Ki Maloomat'),
                        icon: Icons.person_rounded,
                        color: greenColor,
                        isDark: isDark,
                        children: [
                          _buildDetailRow(Icons.person_rounded, _t('Name', 'نام', 'Naam'), fasal.farmerName, isDark),
                          _buildDetailRow(Icons.phone_rounded, _t('Phone', 'فون', 'Phone'), '+92 ${fasal.farmerPhone}', isDark),
                          _buildDetailRow(Icons.location_on_rounded, _t('Address', 'پتہ', 'Pata'), fasal.location, isDark),
                          if (farmerReviews.isNotEmpty)
                            _buildDetailRow(
                              Icons.star_rounded,
                              _t('Rating', 'ریٹنگ', 'Rating'),
                              '${avgRating.toStringAsFixed(1)} (${farmerReviews.length} ${_t('reviews', 'جائزے', 'reviews')})',
                              isDark,
                              valueColor: const Color(0xFFF9A825),
                            ),
                          const SizedBox(height: 12),
                          GestureDetector(
                            onTap: () => _showFarmerReviews(fasal.farmerName, fasal.farmerPhone),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: greenColor,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: Text(
                                  _t('View Farmer Reviews', 'کسان کے جائزے دیکھیں', 'Kisan Ke Reviews Dekhein'),
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Crop Information Section
                      _buildDetailSection(
                        title: _t('Crop Information', 'فصل کی معلومات', 'Fasal Ki Maloomat'),
                        icon: Icons.grass_rounded,
                        color: const Color(0xFFF57C00), // Orange color for crop bar
                        isDark: isDark,
                        children: [
                          _buildDetailRow(Icons.grass_rounded, _t('Crop Type', 'فصل کی قسم', 'Fasal Ki Qisam'), displayCrop, isDark),
                          _buildDetailRow(Icons.crop_square_rounded, _t('Total Acres', 'کل ایکڑ', 'Kul Acre'), '${fasal.acres.toStringAsFixed(1)} ${_t('acres', 'ایکڑ', 'acres')}', isDark),
                          _buildDetailRow(Icons.percent_rounded, _t('Ready %', 'تیاری %', 'Tayari %'), '${fasal.readyPercent.toInt()}%', isDark, valueColor: readyColor),
                          const SizedBox(height: 8),
                          Container(
                            height: 8,
                            decoration: BoxDecoration(
                              color: Colors.grey.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: FractionallySizedBox(
                              widthFactor: fasal.readyPercent / 100,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: readyColor,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      if (fasal.notes.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        _buildDetailSection(
                          title: _t('Additional Notes', 'اضافی نوٹس', 'Extra Notes'),
                          icon: Icons.note_rounded,
                          color: Colors.blue,
                          isDark: isDark,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                fasal.notes,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isDark ? Colors.white70 : Colors.grey[700],
                                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],

                      // Deals Section
                      if (cropDeals.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        _buildDetailSection(
                          title: _t('Your Deals', 'آپ کے سودے', 'Aap Ke Deals'),
                          icon: Icons.handshake_rounded,
                          color: Colors.purple,
                          isDark: isDark,
                          children: [
                            ...cropDeals.map((deal) => _buildDealCard(deal, fasal, isDark)),
                          ],
                        ),
                      ],

                      const SizedBox(height: 24),

                      // Send Deal Button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            _sendDeal(fasal);
                          },
                          icon: const Icon(Icons.handshake_rounded, size: 20),
                          label: Text(
                            _t('Send New Deal Request', 'نیا سودا بھیجیں', 'Naya Deal Bhejein'),
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: greenColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDealCard(Deal deal, FasalInfoData fasal, bool isDark) {
    // Parse price from notes
    String price = '';
    final priceMatch = RegExp(r'Price: PKR (\d+)').firstMatch(deal.notes);
    if (priceMatch != null) {
      price = priceMatch.group(1)!;
    }

    // Parse status
    String status = deal.status;
    Color statusColor = Colors.orange;
    if (status == 'accepted') {
      statusColor = Colors.green;
    } else if (status == 'rejected') {
      statusColor = Colors.red;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.currency_rupee_rounded, size: 16, color: Colors.green),
                  const SizedBox(width: 4),
                  Text(
                    'PKR $price',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  status.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _formatDateTime(deal.createdAt),
            style: TextStyle(fontSize: 10, color: Colors.grey[500]),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _editDeal(deal, fasal),
                  icon: const Icon(Icons.edit_rounded, size: 16),
                  label: Text(_t('Edit', 'ترمیم', 'Edit')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.blue,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _deleteDealWithUndo(deal),
                  icon: const Icon(Icons.delete_rounded, size: 16),
                  label: Text(_t('Delete', 'حذف', 'Delete')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailSection({
    required String title,
    required IconData icon,
    required Color color,
    required bool isDark,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 10),
            Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...children,
      ],
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value, bool isDark, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(width: 28, child: Icon(icon, size: 16, color: Colors.grey[500])),
          const SizedBox(width: 10),
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.grey[600]),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: valueColor ?? (isDark ? Colors.white : Colors.black),
                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== INIT & DISPOSE ====================

  @override
  void initState() {
    super.initState();
    _loadLanguage();
    _loadOperatorPhone();
    _loadData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadLanguage();
  }

  @override
  void dispose() {
    _undoTimer?.cancel();
    super.dispose();
  }

  // ==================== BUILD ====================

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final greenColor = Colors.green.shade700;
    final cropFilters = _cropFilters;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _t('Fasal Map', 'فصل کا نقشہ', 'Fasal Ka Naqsha'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
          ),
          centerTitle: true,
          elevation: 0,
          backgroundColor: greenColor,
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.home_rounded),
            onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false),
            tooltip: _t('Home', 'ہوم', 'Home'),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(50),
            child: Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: cropFilters.length,
                itemBuilder: (context, index) {
                  final filter = cropFilters[index];
                  final isSelected = _selectedCropFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: FilterChip(
                      label: Text(filter, style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                      selected: isSelected,
                      onSelected: (selected) {
                        if (selected) {
                          setState(() => _selectedCropFilter = filter);
                          _filterFasals();
                        }
                      },
                      backgroundColor: isDark ? const Color(0xFF2A2A2A) : Colors.grey[100],
                      selectedColor: greenColor.withValues(alpha: 0.2),
                      checkmarkColor: greenColor,
                      labelStyle: TextStyle(color: isSelected ? greenColor : (isDark ? Colors.white70 : Colors.grey[700])),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        body: _operatorPhone.isEmpty || _isLoading
            ? Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                _t('Loading...', 'لوڈ ہو رہا ہے...', 'Loading...'),
                style: TextStyle(color: Colors.grey[500]),
              ),
            ],
          ),
        )
            : _filteredFasals.isEmpty
            ? Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.grass_outlined, size: 70, color: Colors.grey.withValues(alpha: 0.4)),
              const SizedBox(height: 16),
              Text(
                _t('No crops available', 'کوئی فصل دستیاب نہیں', 'Koi fasal dastiyab nahi'),
                style: TextStyle(fontSize: 15, color: Colors.grey[500]),
              ),
              const SizedBox(height: 8),
              Text(
                _t('Farmers will upload their crops here', 'کسان اپنی فصلیں یہاں اپ لوڈ کریں گے', 'Kisan apni fasalein yahan upload karein ge'),
                style: TextStyle(fontSize: 12, color: Colors.grey[400]),
              ),
            ],
          ),
        )
            : RefreshIndicator(
          onRefresh: _refreshData,
          color: greenColor,
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: _filteredFasals.length,
            itemBuilder: (context, index) {
              final fasal = _filteredFasals[index];
              final avgRating = _getFarmerAverageRating(fasal.farmerPhone);
              final reviewCount = _getFarmerReviews(fasal.farmerPhone).length;
              final photoPaths = _getPhotoPaths(fasal);
              final firstPhoto = photoPaths.isNotEmpty ? photoPaths.first : null;

              return TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: 300 + (index * 80)),
                curve: Curves.easeOut,
                builder: (context, value, child) => Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, 20 * (1 - value)),
                    child: child,
                  ),
                ),
                child: GestureDetector(
                  onTap: () => _showCropDetails(fasal),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Crop Image
                        if (firstPhoto != null)
                          FutureBuilder<bool>(
                            future: _checkFileExists(firstPhoto),
                            builder: (context, snapshot) {
                              if (snapshot.hasData && snapshot.data == true) {
                                return GestureDetector(
                                  onTap: () => _showFullScreenImage(firstPhoto),
                                  child: ClipRRect(
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                                    child: Image.file(
                                      File(firstPhoto),
                                      height: 160,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                );
                              }
                              return Container(
                                height: 140,
                                color: Colors.grey.withValues(alpha: 0.1),
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.image_not_supported_rounded, size: 40, color: Colors.grey[400]),
                                      const SizedBox(height: 8),
                                      Text(
                                        _t('No photo', 'کوئی تصویر نہیں', 'Koi photo nahi'),
                                        style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 50,
                                    height: 50,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF57C00).withValues(alpha: 0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(Icons.grass_rounded, color: const Color(0xFFF57C00), size: 28),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _getDisplayCrop(fasal.cropType),
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: isDark ? Colors.white : Colors.black,
                                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                          ),
                                        ),
                                        Text(
                                          '${_t('Farmer', 'کسان', 'Kisan')}: ${fasal.farmerName}',
                                          style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                        ),
                                        if (reviewCount > 0)
                                          Row(
                                            children: [
                                              ...List.generate(
                                                avgRating.floor(),
                                                    (i) => const Icon(Icons.star, size: 10, color: Color(0xFFF9A825)),
                                              ),
                                              if (avgRating % 1 > 0)
                                                const Icon(Icons.star_half, size: 10, color: Color(0xFFF9A825)),
                                              const SizedBox(width: 4),
                                              Text(
                                                '($reviewCount)',
                                                style: TextStyle(fontSize: 9, color: Colors.grey[500]),
                                              ),
                                            ],
                                          ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: _getReadyColor(fasal.readyPercent).withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '${fasal.readyPercent.toInt()}%',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: _getReadyColor(fasal.readyPercent),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  _buildInfoChip(
                                    Icons.crop_square_rounded,
                                    '${fasal.acres.toStringAsFixed(1)} ${_t('acres', 'ایکڑ', 'acres')}',
                                    isDark,
                                  ),
                                  const SizedBox(width: 8),
                                  _buildInfoChip(
                                    Icons.location_on_rounded,
                                    fasal.location,
                                    isDark,
                                    maxWidth: 100,
                                  ),
                                  const Spacer(),
                                  SizedBox(
                                    width: 90,
                                    height: 36,
                                    child: ElevatedButton.icon(
                                      onPressed: () => _sendDeal(fasal),
                                      icon: const Icon(Icons.handshake_rounded, size: 14),
                                      label: Text(
                                        _t('Deal', 'سودا', 'Deal'),
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: greenColor,
                                        foregroundColor: Colors.white,
                                        padding: EdgeInsets.zero,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Container(
                                height: 4,
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: Colors.grey.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                                child: FractionallySizedBox(
                                  widthFactor: (fasal.readyPercent / 100).clamp(0.0, 1.0),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: _getReadyColor(fasal.readyPercent),
                                      borderRadius: BorderRadius.circular(2),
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
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String text, bool isDark, {double maxWidth = 120}) {
    return Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: Colors.grey[500]),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}