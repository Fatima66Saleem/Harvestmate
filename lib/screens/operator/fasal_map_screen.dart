import 'package:flutter/material.dart';
import 'dart:io';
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
  String _selectedLang = 'en';
  String _operatorPhone = '';
  String _selectedCropFilter = 'All';
  List<FasalInfoData> _allFasals = [];
  List<FasalInfoData> _filteredFasals = [];
  List<Review> _allReviews = [];
  List<Deal> _allDeals = [];
  bool _isLoading = true;
  late AnimationController _fabController;
  late Animation<double> _fabAnim;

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
      final allFasals = await appDatabase.getAllFasalInfo();
      final allReviews = await appDatabase.getAllReviews();
      final allDeals = await appDatabase.getAllDeals();
      setState(() {
        _allFasals = allFasals.where((f) => f.isAvailable == true).toList();
        _filteredFasals = _allFasals;
        _allReviews = allReviews;
        _allDeals = allDeals;
      });
    } catch (e) {
      debugPrint('Error loading data: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _filterFasals() {
    if (_selectedCropFilter == 'All' || _selectedCropFilter == 'سب' || _selectedCropFilter == 'Sab') {
      setState(() {
        _filteredFasals = _allFasals;
      });
    } else {
      final englishCrop = _getEnglishCropForFilter(_selectedCropFilter);
      setState(() {
        _filteredFasals = _allFasals.where((f) => f.cropType == englishCrop).toList();
      });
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

  String _getFarmerNameByPhone(String phone) {
    final fasal = _allFasals.firstWhere(
          (f) => f.farmerPhone == phone,
      orElse: () => FasalInfoData(
        id: 0, farmerPhone: '', farmerName: _t('Unknown', 'نامعلوم', 'Unknown'),
        cropType: '', acres: 0, readyPercent: 0, location: '',
        photoPath: null, notes: '', isAvailable: false,
        isDeleted: false, deletedAt: null,  // ✅ Add these two lines
        updatedAt: DateTime.now(),
      ),
    );
    return fasal.farmerName;
  }

  String _getCropNameForDeal(String farmerPhone, String operatorPhone) {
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
          id: 0, farmerPhone: '', farmerName: '', cropType: _t('Unknown', 'نامعلوم', 'Unknown'),
          acres: 0, readyPercent: 0, location: '',
          photoPath: null, notes: '', isAvailable: false,
          isDeleted: false, deletedAt: null,  // ✅ Add these two lines
          updatedAt: DateTime.now(),
        ),
      );
      return _getDisplayCrop(fasal.cropType);
    }
    return _t('General', 'عام', 'General');
  }
  // Get reviews about farmer (for operator to see farmer's reputation)
  List<Review> _getFarmerReviews(String farmerPhone) {
    return _allReviews.where((r) => r.toPhone == farmerPhone).toList();
  }

  double _getFarmerAverageRating(String farmerPhone) {
    final reviews = _getFarmerReviews(farmerPhone);
    if (reviews.isEmpty) return 0;
    return reviews.fold(0.0, (s, r) => s + r.rating) / reviews.length;
  }

  // Show farmer reviews
  void _showFarmerReviews(String farmerName, String farmerPhone) {
    final reviews = _getFarmerReviews(farmerPhone);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    double avgRating = _getFarmerAverageRating(farmerPhone);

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
                      Text('${avgRating.toStringAsFixed(1)} (${reviews.length})',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(fontSize: 13, color: Colors.grey[600])),
                    ]),
                  ),
                const Divider(thickness: 1, height: 20),
                Expanded(child: reviews.isEmpty
                    ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.star_outline, size: 60, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(_t('No reviews yet', 'ابھی کوئی جائزہ نہیں', 'Abhi koi review nahi'),
                      textDirection: TextDirection.ltr,
                      style: TextStyle(fontSize: 16, color: Colors.grey[500])),
                ]))
                    : ListView.builder(controller: sc, padding: const EdgeInsets.all(16), itemCount: reviews.length,
                    itemBuilder: (context, index) {
                      final rev = reviews[index];
                      final reviewerName = _getFarmerNameByPhone(rev.fromPhone);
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
                                    decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.12), shape: BoxShape.circle),
                                    child: const Icon(Icons.agriculture_rounded, size: 24, color: Colors.orange)),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(_t('Operator', 'آپریٹر', 'Operator'),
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
                                    Text(_formatDateTime(rev.createdAt),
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

  void _showCropDetails(FasalInfoData fasal, bool isDark, Color primary) {
    final displayCrop = _getDisplayCrop(fasal.cropType);
    final readyColor = _getReadyColor(fasal.readyPercent);
    final farmerReviews = _getFarmerReviews(fasal.farmerPhone);
    final avgRating = _getFarmerAverageRating(fasal.farmerPhone);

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
                Container(margin: const EdgeInsets.only(top: 12), width: 50, height: 5,
                    decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(3))),
                const SizedBox(height: 20),
                Text(_t('Crop Details', 'فصل کی تفصیلات', 'Fasal Ki Tafseelat'),
                    textDirection: TextDirection.ltr,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black,
                        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                const Divider(thickness: 1),

                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.all(20),
                    children: [
                      // Crop Photo
                      if (fasal.photoPath != null && fasal.photoPath!.isNotEmpty)
                        FutureBuilder<bool>(
                          future: _checkFileExists(fasal.photoPath!),
                          builder: (context, snapshot) {
                            if (snapshot.hasData && snapshot.data == true) {
                              return ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: Image.file(File(fasal.photoPath!), height: 220, width: double.infinity, fit: BoxFit.cover),
                              );
                            }
                            return Container(
                              height: 180,
                              decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20)),
                              child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                Icon(Icons.image_not_supported, size: 48, color: Colors.grey[400]),
                                const SizedBox(height: 8),
                                Text(_t('No photo available', 'کوئی تصویر دستیاب نہیں', 'Koi photo available nahi'),
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(color: Colors.grey[500])),
                              ])),
                            );
                          },
                        ),

                      const SizedBox(height: 20),

                      // Farmer Information Section
                      _detailSection(
                        title: _t('Farmer Information', 'کسان کی معلومات', 'Kisan Ki Maloomat'),
                        icon: Icons.person_rounded,
                        color: primary,
                        children: [
                          _detailRow(Icons.person_rounded, _t('Name', 'نام', 'Naam'), fasal.farmerName, isDark),
                          _detailRow(Icons.phone_rounded, _t('Phone', 'فون', 'Phone'), '+92 ${fasal.farmerPhone}', isDark),
                          if (farmerReviews.isNotEmpty) ...[
                            _detailRow(Icons.star_rounded, _t('Farmer Rating', 'کسان کی ریٹنگ', 'Kisan Ki Rating'),
                                '${avgRating.toStringAsFixed(1)} (${farmerReviews.length} ${_t('reviews', 'جائزے', 'reviews')})', isDark),
                          ],
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: () => _showFarmerReviews(fasal.farmerName, fasal.farmerPhone),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: Colors.green,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: Text(_t('View Farmer Reviews', 'کسان کے جائزے دیکھیں', 'Kisan Ke Reviews Dekhein'),
                                    textDirection: TextDirection.ltr,
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Crop Information Section
                      _detailSection(
                        title: _t('Crop Information', 'فصل کی معلومات', 'Fasal Ki Maloomat'),
                        icon: Icons.grass_rounded,
                        color: const Color(0xFF2E7D32),
                        children: [
                          _detailRow(Icons.grass_rounded, _t('Crop Type', 'فصل کی قسم', 'Fasal Ki Qisam'), displayCrop, isDark),
                          _detailRow(Icons.crop_square_rounded, _t('Total Acres', 'کل ایکڑ', 'Kul Acre'),
                              '${fasal.acres.toStringAsFixed(1)} ${_t('acres', 'ایکڑ', 'acres')}', isDark),
                          _detailRow(Icons.location_on_rounded, _t('Location', 'مقام', 'Muqam'), fasal.location, isDark),
                          _detailRow(Icons.percent_rounded, _t('Ready %', 'تیاری %', 'Tayari %'),
                              '${fasal.readyPercent.toInt()}%', isDark, valueColor: readyColor),
                        ],
                      ),

                      if (fasal.notes.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _detailSection(
                          title: _t('Additional Notes', 'اضافی نوٹس', 'Extra Notes'),
                          icon: Icons.note_rounded,
                          color: Colors.orange,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(12)),
                              child: Text(fasal.notes,
                                  textDirection: TextDirection.ltr,
                                  style: TextStyle(fontSize: 13, color: isDark ? Colors.white70 : Colors.grey[700],
                                      fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                            ),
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
                          label: Text(_t('Send Deal Request', 'سودا بھیجیں', 'Deal Bhejein'),
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primary,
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

  Widget _detailSection({required String title, required IconData icon, required Color color, required List<Widget> children}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: color, size: 18)),
            const SizedBox(width: 10),
            Text(title, textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
        const SizedBox(height: 10),
        ...children,
      ],
    );
  }

  Widget _detailRow(IconData icon, String label, String value, bool isDark, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(width: 28, child: Icon(icon, size: 16, color: Colors.grey[500])),
          const SizedBox(width: 10),
          SizedBox(width: 100,
            child: Text(label, textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.grey[600],
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(value, textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                    color: valueColor ?? (isDark ? Colors.white : Colors.black),
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
          ),
        ],
      ),
    );
  }

  Future<void> _sendDeal(FasalInfoData fasal) async {
    final priceController = TextEditingController();
    final notesController = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final estimatedPrice = (fasal.acres * (fasal.readyPercent / 100) * 50000).toInt();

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
              Icon(Icons.handshake_rounded, color: primary, size: 24),
              const SizedBox(width: 8),
              Text(_t('Send Deal', 'سودا بھیجیں', 'Deal Bhejein'),
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    children: [
                      _detailRow(Icons.person_rounded, _t('Farmer', 'کسان', 'Kisan'), fasal.farmerName, isDark),
                      _detailRow(Icons.phone_rounded, _t('Phone', 'فون', 'Phone'), '+92 ${fasal.farmerPhone}', isDark),
                      _detailRow(Icons.grass_rounded, _t('Crop', 'فصل', 'Fasal'), _getDisplayCrop(fasal.cropType), isDark),
                      _detailRow(Icons.crop_square_rounded, _t('Acres', 'ایکڑ', 'Acre'), fasal.acres.toStringAsFixed(1), isDark),
                      _detailRow(Icons.location_on_rounded, _t('Location', 'مقام', 'Muqam'), fasal.location, isDark),
                      _detailRow(Icons.percent_rounded, _t('Ready', 'تیار', 'Tayyar'), '${fasal.readyPercent.toInt()}%', isDark),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: _t('Offer Price (PKR)', 'قیمت (روپے)', 'Qeemat (Rupees)'),
                    hintText: 'e.g. 250000',
                    hintTextDirection: TextDirection.ltr,
                    prefixIcon: const Icon(Icons.currency_rupee_rounded, size: 18),
                    helperText: _t('Suggested: Rs ${estimatedPrice.toString()}', 'تجویز: ${estimatedPrice} روپے', 'Suggested: ${estimatedPrice} rupees'),
                    helperStyle: TextStyle(fontSize: 10, color: Colors.grey[500]),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesController,
                  maxLines: 2,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: _t('Notes (optional)', 'نوٹس (اختیاری)', 'Notes (optional)'),
                    hintText: _t('e.g., Ready for harvest next week', 'مثلاً اگلے ہفتے کٹائی کے لیے تیار', 'e.g., Harvest ready next week'),
                    hintTextDirection: TextDirection.ltr,
                    prefixIcon: const Icon(Icons.note_rounded, size: 18),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false),
                child: Text(_t('Cancel', 'منسوخ', 'Cancel'), textDirection: TextDirection.ltr)),
            ElevatedButton(
              onPressed: () {
                if (priceController.text.isNotEmpty) {
                  Navigator.pop(context, true);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(_t('Please enter price', 'قیمت درج کریں', 'Price darj karein'),
                        textDirection: TextDirection.ltr), backgroundColor: Colors.red),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: primary, foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              child: Text(_t('Send Deal', 'سودا بھیجیں', 'Deal Bhejein'), textDirection: TextDirection.ltr),
            ),
          ],
        ),
      ),
    );

    if (result == true && priceController.text.isNotEmpty) {
      await appDatabase.insertDeal(DealsCompanion(
        operatorPhone: Value(_operatorPhone),
        farmerPhone: Value(fasal.farmerPhone),
        fasalInfoId: Value(fasal.id),
        status: const Value('pending'),
        notes: Value(
            '💰 Price: PKR ${priceController.text}\n'
                '🌾 Crop: ${fasal.cropType}\n'
                '📏 Acres: ${fasal.acres}\n'
                '📍 Location: ${fasal.location}\n'
                '📊 Ready: ${fasal.readyPercent.toInt()}%\n'
                '👨‍🌾 Farmer: ${fasal.farmerName}\n'
                '📞 Phone: +92 ${fasal.farmerPhone}\n'
                '📝 Notes: ${notesController.text}'
        ),
      ));

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_t('✅ Deal sent to farmer!', '✅ سودا کسان کو بھیج دیا گیا!', '✅ Deal farmer ko bhej di gayi!'),
              textDirection: TextDirection.ltr),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  void dispose() {
    _fabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final cropFilters = _cropFilters;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_t('Fasal Map', 'فصل کا نقشہ', 'Fasal Ka Naqsha'),
              style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
          centerTitle: true,
        ),
        body: _operatorPhone.isEmpty || _isLoading
            ? Center(child: CircularProgressIndicator(color: primary))
            : _filteredFasals.isEmpty
            ? Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.grass_outlined, size: 70, color: Colors.grey.withValues(alpha: 0.4)),
              const SizedBox(height: 16),
              Text(_t('No crops available', 'کوئی فصل دستیاب نہیں', 'Koi fasal dastiyab nahi'),
                  textDirection: TextDirection.ltr,
                  style: TextStyle(fontSize: 15, color: Colors.grey[500])),
              const SizedBox(height: 8),
              Text(_t('Farmers will upload their crops here', 'کسان اپنی فصلیں یہاں اپ لوڈ کریں گے', 'Kisan apni fasalein yahan upload karein ge'),
                  textDirection: TextDirection.ltr,
                  style: TextStyle(fontSize: 12, color: Colors.grey[400]),
                  textAlign: TextAlign.center),
            ],
          ),
        )
            : RefreshIndicator(
          onRefresh: _loadData,
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: _filteredFasals.length,
            itemBuilder: (context, index) {
              final fasal = _filteredFasals[index];
              final avgRating = _getFarmerAverageRating(fasal.farmerPhone);
              final reviewCount = _getFarmerReviews(fasal.farmerPhone).length;

              return TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: 300 + (index * 80)),
                curve: Curves.easeOut,
                builder: (context, value, child) => Opacity(opacity: value,
                    child: Transform.translate(offset: Offset(0, 20 * (1 - value)), child: child)),
                child: GestureDetector(
                  onTap: () => _showCropDetails(fasal, isDark, primary),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, 4))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (fasal.photoPath != null && fasal.photoPath!.isNotEmpty)
                          FutureBuilder<bool>(
                            future: _checkFileExists(fasal.photoPath!),
                            builder: (context, snapshot) {
                              if (snapshot.hasData && snapshot.data == true) {
                                return ClipRRect(
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                                  child: Image.file(File(fasal.photoPath!), height: 140, width: double.infinity, fit: BoxFit.cover),
                                );
                              }
                              return Container(
                                height: 140,
                                color: Colors.grey.withValues(alpha: 0.1),
                                child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                  Icon(Icons.image_not_supported_rounded, size: 40, color: Colors.grey[400]),
                                  const SizedBox(height: 8),
                                  Text(_t('No photo', 'کوئی تصویر نہیں', 'Koi photo nahi'),
                                      textDirection: TextDirection.ltr,
                                      style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                                ])),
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
                                    width: 50, height: 50,
                                    decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.1), shape: BoxShape.circle),
                                    child: Icon(Icons.grass_rounded, color: Colors.green, size: 28),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(_getDisplayCrop(fasal.cropType),
                                            textDirection: TextDirection.ltr,
                                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold,
                                                color: isDark ? Colors.white : Colors.black,
                                                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                                        Text('${_t('Farmer', 'کسان', 'Kisan')}: ${fasal.farmerName}',
                                            textDirection: TextDirection.ltr,
                                            style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                                        if (reviewCount > 0)
                                          Row(
                                            children: [
                                              ...List.generate(avgRating.floor(), (i) => const Icon(Icons.star, size: 10, color: Color(0xFFF9A825))),
                                              if (avgRating % 1 > 0) const Icon(Icons.star_half, size: 10, color: Color(0xFFF9A825)),
                                              const SizedBox(width: 4),
                                              Text('($reviewCount)', textDirection: TextDirection.ltr,
                                                  style: TextStyle(fontSize: 9, color: Colors.grey[500])),
                                            ],
                                          ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(color: _getReadyColor(fasal.readyPercent).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                                    child: Text('${fasal.readyPercent.toInt()}%',
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _getReadyColor(fasal.readyPercent))),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  _infoChip(Icons.crop_square_rounded, _t('Acres', 'ایکڑ', 'Acre'), '${fasal.acres.toStringAsFixed(1)}', isDark),
                                  const SizedBox(width: 8),
                                  _infoChip(Icons.location_on_rounded, _t('Location', 'مقام', 'Muqam'), fasal.location, isDark, maxWidth: 100),
                                  const Spacer(),
                                  SizedBox(
                                    width: 85, height: 34,
                                    child: ElevatedButton.icon(
                                      onPressed: () => _sendDeal(fasal),
                                      icon: const Icon(Icons.handshake_rounded, size: 14),
                                      label: Text(_t('Deal', 'سودا', 'Deal'), textDirection: TextDirection.ltr,
                                          style: const TextStyle(fontSize: 12)),
                                      style: ElevatedButton.styleFrom(
                                          backgroundColor: primary, foregroundColor: Colors.white,
                                          padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Container(height: 4, width: double.infinity,
                                decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(2)),
                                child: FractionallySizedBox(
                                  widthFactor: (fasal.readyPercent / 100).clamp(0.0, 1.0),
                                  child: Container(decoration: BoxDecoration(color: _getReadyColor(fasal.readyPercent), borderRadius: BorderRadius.circular(2))),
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

  Future<bool> _checkFileExists(String path) async {
    try {
      return await File(path).exists();
    } catch (e) {
      return false;
    }
  }

  Widget _infoChip(IconData icon, String label, String value, bool isDark, {double maxWidth = 120}) {
    return Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(8)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 10, color: Colors.grey[500]),
        const SizedBox(width: 3),
        Flexible(child: Text(value, textDirection: TextDirection.ltr,
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black),
            overflow: TextOverflow.ellipsis)),
      ]),
    );
  }

  Color _getReadyColor(double percent) {
    if (percent < 40) return Colors.red;
    if (percent < 70) return Colors.orange;
    return Colors.green;
  }
}