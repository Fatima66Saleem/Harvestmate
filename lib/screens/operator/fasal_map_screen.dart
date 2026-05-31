import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:drift/drift.dart' show Value;
import '../../db/database_instance.dart';
import '../../db/database.dart';
import '../../utils/language_manager.dart';
import '../../utils/auth_session.dart';
import '../../utils/deal_helper.dart';
import '../../utils/phone_normalize.dart';
import '../../widgets/voice_text_field.dart';

class FasalMapScreen extends StatefulWidget {
  const FasalMapScreen({super.key});

  @override
  State<FasalMapScreen> createState() => _FasalMapScreenState();
}

class _FasalMapScreenState extends State<FasalMapScreen>
    with TickerProviderStateMixin {
  // Data
  String _operatorPhone = '';
  String _selectedCropFilter = 'All';
  List<FasalInfoData> _allFasals = [];
  List<FasalInfoData> _filteredFasals = [];
  List<Review> _allReviews = [];
  List<Deal> _allDeals = [];
  bool _isLoading = true;
  bool _isRefreshing = false;

  // Farmer Profile Pictures Cache
  Map<String, File?> _farmerProfilePics = {};

  // Undo delete for DEALS only (not crops)
  Deal? _lastDeletedDeal;
  Timer? _undoTimer;

  // ==================== HELPER METHODS (Language-aware) ====================

  String get _currentLang => languageNotifier.value;
  bool get isUrdu => _currentLang == 'ur';
  bool get isRoman => _currentLang == 'roman';

  String _t(String en, String ur, String roman) {
    if (_currentLang == 'ur') return ur;
    if (_currentLang == 'roman') return roman;
    return en;
  }

  List<String> get _cropFilters {
    if (_currentLang == 'ur') {
      return ['سب', 'گندم', 'چاول', 'کپاس', 'گنا', 'مکئی', 'سورج مکھی'];
    } else if (_currentLang == 'roman') {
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
    if (_currentLang == 'ur') {
      switch (englishCrop) {
        case 'Wheat': return 'گندم';
        case 'Rice': return 'چاول';
        case 'Cotton': return 'کپاس';
        case 'Sugarcane': return 'گنا';
        case 'Corn': return 'مکئی';
        case 'Sunflower': return 'سورج مکھی';
        default: return englishCrop;
      }
    } else if (_currentLang == 'roman') {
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

  Color _getReadyColor(double percent) {
    if (percent < 40) return Colors.red.shade600;
    if (percent < 70) return const Color(0xFFF57C00);
    return Colors.green.shade700;
  }

  String _formatDateTime(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (_currentLang == 'ur') {
      if (diff.inDays > 365) return '${(diff.inDays / 365).floor()} سال پہلے';
      if (diff.inDays > 30) return '${(diff.inDays / 30).floor()} مہینے پہلے';
      if (diff.inDays > 0) return '${diff.inDays} دن پہلے';
      if (diff.inHours > 0) return '${diff.inHours} گھنٹے پہلے';
      if (diff.inMinutes > 0) return '${diff.inMinutes} منٹ پہلے';
      return 'ابھی ابھی';
    } else if (_currentLang == 'roman') {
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

  // ==================== PROFILE PICTURE METHODS ====================

  Future<File?> _getFarmerProfilePic(String phone) async {
    if (_farmerProfilePics.containsKey(phone)) {
      return _farmerProfilePics[phone];
    }
    final prefs = await SharedPreferences.getInstance();
    final picPath = prefs.getString('profile_pic_$phone');
    File? pic;
    if (picPath != null && File(picPath).existsSync()) {
      pic = File(picPath);
    }
    _farmerProfilePics[phone] = pic;
    return pic;
  }

  Future<void> _loadAllFarmerProfilePics() async {
    final farmerPhones = _allFasals.map((f) => f.farmerPhone).toSet();
    for (final phone in farmerPhones) {
      await _getFarmerProfilePic(phone);
    }
    if (mounted) setState(() {});
  }

  // ==================== DATA METHODS ====================

  Future<void> _loadOperatorPhone() async {
    final phone = await AuthSession.operatorPhoneKey();
    if (mounted) setState(() => _operatorPhone = phone);
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final scopedFasals =
          await appDatabase.getFasalForOperatorFarmers(_operatorPhone);
      final farmerPhones = scopedFasals
          .map((f) => normalizePhone(f.farmerPhone))
          .toSet();
      final allReviews = await appDatabase.getAllReviews();
      final allDeals = await (appDatabase.select(appDatabase.deals)
            ..where((t) => t.operatorPhone.equals(_operatorPhone)))
          .get();

      if (mounted) {
        setState(() {
          _allFasals = scopedFasals
              .where((f) => f.isAvailable == true && f.isDeleted == false)
              .toList();
          _allReviews = allReviews
              .where((r) =>
                  farmerPhones.contains(normalizePhone(r.fromPhone)) ||
                  farmerPhones.contains(normalizePhone(r.toPhone)) ||
                  normalizePhone(r.toPhone) == _operatorPhone)
              .toList();
          _allDeals = allDeals;
        });
        await _loadAllFarmerProfilePics();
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
        content: Text(message, style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
        backgroundColor: color,
        duration: Duration(seconds: duration),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ==================== DEAL METHODS ====================

  Future<void> _sendDeal(FasalInfoData fasal) async {
    final priceController = TextEditingController();
    final notesController = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final greenColor = const Color(0xFF2E7D32);
    final farmerPic = await _getFarmerProfilePic(fasal.farmerPhone);

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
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
                    color: greenColor.withAlpha(25),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 45, height: 45,
                            decoration: BoxDecoration(
                              color: greenColor.withAlpha(25),
                              shape: BoxShape.circle,
                            ),
                            child: ClipOval(
                              child: farmerPic != null
                                  ? Image.file(farmerPic, fit: BoxFit.cover, width: 45, height: 45)
                                  : Icon(Icons.person_rounded, size: 25, color: greenColor),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  fasal.farmerName,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? Colors.white : Colors.black,
                                  ),
                                ),
                                Text(
                                  '+92 ${fasal.farmerPhone}',
                                  style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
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
                VoiceTextField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                  decoration: InputDecoration(
                    labelText: _t('Offer Price (Rs)', 'قیمت (روپے)', 'Qeemat (Rupees)'),
                    hintText: 'e.g. 250000',
                    prefixIcon: isUrdu ? null : const Text('Rs ', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    suffixIcon: isUrdu ? const Text('Rs ', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)) : null,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                ),
                const SizedBox(height: 12),
                VoiceTextField(
                  controller: notesController,
                  maxLines: 2,
                  textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                  decoration: InputDecoration(
                    labelText: _t('Notes (optional)', 'نوٹس (اختیاری)', 'Notes (optional)'),
                    hintText: _t('e.g., Ready for harvest next week', 'مثلاً اگلے ہفتے کٹائی کے لیے تیار', 'e.g., Harvest ready next week'),
                    prefixIcon: isUrdu ? null : const Icon(Icons.note_rounded, size: 18),
                    suffixIcon: isUrdu ? const Icon(Icons.note_rounded, size: 18) : null,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(_t('Send', 'بھیجیں', 'Bhejein')),
            ),
          ],
        ),
      ),
    );

    if (result == true && priceController.text.trim().isNotEmpty) {
      try {
        final pending =
            await appDatabase.getPendingDealsByFasalId(fasal.id);
        if (pending.isNotEmpty) {
          _showSnackBar(
            _t(
              'A pending offer already exists for this crop',
              'اس فصل پر پہلے سے آفر موجود ہے',
              'Is fasal par pehle se offer hai',
            ),
            Colors.orange,
          );
          return;
        }
        await appDatabase.insertDeal(DealsCompanion(
          operatorPhone: Value(_operatorPhone),
          farmerPhone: Value(fasal.farmerPhone),
          fasalInfoId: Value(fasal.id),
          status: const Value('pending'),
          cropType: Value(fasal.cropType),
          acres: Value(fasal.acres),
          location: Value(fasal.location),
          readyPercent: Value(fasal.readyPercent),
          offerPrice: Value(double.tryParse(priceController.text.trim()) ?? 0),
          farmerName: Value(fasal.farmerName),
          message: Value(notesController.text.trim()),
          notes: Value(
            DealHelper.buildLegacyNotes(
              offerPrice: double.tryParse(priceController.text.trim()) ?? 0,
              cropType: fasal.cropType,
              acres: fasal.acres,
              location: fasal.location,
              readyPercent: fasal.readyPercent,
              farmerName: fasal.farmerName,
              farmerPhone: fasal.farmerPhone,
              message: notesController.text.trim(),
            ),
          ),
        ));
        await _loadData();
        _showSnackBar(_t('Deal sent!', 'سودا بھیج دیا!', 'Deal bhej diya!'), Colors.green);
      } catch (e) {
        _showSnackBar(_t('Error sending deal', 'سودا بھیجنے میں خرابی', 'Deal bhejne mein error'), Colors.red);
      }
    }
  }

  Future<void> _editDeal(Deal deal, FasalInfoData fasal) async {
    final info = DealHelper.details(deal, fasal: fasal);
    final existingPrice = info.offerPrice > 0
        ? info.displayPrice
        : (RegExp(r'Price: Rs (\d+)').firstMatch(deal.notes)?.group(1) ?? '');
    final existingNotes = info.message;

    final priceController = TextEditingController(text: existingPrice);
    final notesController = TextEditingController(text: existingNotes);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final greenColor = const Color(0xFF2E7D32);

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => Directionality(
        textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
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
              VoiceTextField(
                controller: priceController,
                keyboardType: TextInputType.number,
                textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                decoration: InputDecoration(
                  labelText: _t('Offer Price (Rs)', 'قیمت (روپے)', 'Qeemat (Rupees)'),
                  prefixIcon: isUrdu ? null : const Text('Rs ', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                  suffixIcon: isUrdu ? const Text('Rs ', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)) : null,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              VoiceTextField(
                controller: notesController,
                maxLines: 2,
                textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                decoration: InputDecoration(
                  labelText: _t('Notes (optional)', 'نوٹس (اختیاری)', 'Notes (optional)'),
                  prefixIcon: isUrdu ? null : const Icon(Icons.note_rounded, size: 18),
                  suffixIcon: isUrdu ? const Icon(Icons.note_rounded, size: 18) : null,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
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
                  final offerPrice =
                      double.tryParse(priceController.text.trim()) ?? 0;
                  final message = notesController.text.trim();
                  final updatedNotes = DealHelper.buildLegacyNotes(
                    offerPrice: offerPrice,
                    cropType: info.cropType.isNotEmpty
                        ? info.cropType
                        : fasal.cropType,
                    acres: info.acres > 0 ? info.acres : fasal.acres,
                    location: info.location.isNotEmpty
                        ? info.location
                        : fasal.location,
                    readyPercent: info.readyPercent > 0
                        ? info.readyPercent
                        : fasal.readyPercent,
                    farmerName: info.farmerName.isNotEmpty
                        ? info.farmerName
                        : fasal.farmerName,
                    farmerPhone: deal.farmerPhone,
                    message: message,
                  );

                  await appDatabase.updateDeal(DealsCompanion(
                    id: Value(deal.id),
                    operatorPhone: Value(deal.operatorPhone),
                    farmerPhone: Value(deal.farmerPhone),
                    fasalInfoId: Value(deal.fasalInfoId),
                    status: Value(deal.status),
                    notes: Value(updatedNotes),
                    offerPrice: Value(offerPrice),
                    message: Value(message),
                    createdAt: Value(deal.createdAt),
                  ));
                  await _loadData();
                  Navigator.pop(context, true);
                  _showSnackBar(_t('Deal updated!', 'سودا اپڈیٹ!', 'Deal update!'), Colors.green);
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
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
      final d = _lastDeletedDeal!;
      await appDatabase.insertDeal(DealsCompanion(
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
          width: isUrdu ? 70 : 60,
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
    final greenColor = const Color(0xFF2E7D32);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.8,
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
                            border: Border.all(color: Colors.grey.withAlpha(25)),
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
                                      color: greenColor.withAlpha(30),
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
                                      color: const Color(0xFFF9A825).withAlpha(25),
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

  // ==================== CROP DETAILS ====================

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
                    color: Colors.black.withAlpha(128),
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

  void _showCropDetails(FasalInfoData fasal) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final greenColor = const Color(0xFF2E7D32);
    final displayCrop = _getDisplayCrop(fasal.cropType);
    final readyColor = _getReadyColor(fasal.readyPercent);
    final farmerReviews = _getFarmerReviews(fasal.farmerPhone);
    final avgRating = _getFarmerAverageRating(fasal.farmerPhone);
    final photoPaths = _getPhotoPaths(fasal);
    final cropDeals = _allDeals.where((d) => d.fasalInfoId == fasal.id).toList();
    final farmerPic = await _getFarmerProfilePic(fasal.farmerPhone);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, scrollController) => Directionality(
          textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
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
                                        boxShadow: [BoxShadow(color: Colors.black.withAlpha(25), blurRadius: 8)],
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
                                    color: Colors.grey.withAlpha(50),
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

                      // Farmer Information Section (WITH PROFILE PICTURE)
                      _buildDetailSection(
                        title: _t('Farmer Information', 'کسان کی معلومات', 'Kisan Ki Maloomat'),
                        icon: Icons.person_rounded,
                        color: greenColor,
                        isDark: isDark,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 55,
                                height: 55,
                                decoration: BoxDecoration(
                                  color: greenColor.withAlpha(25),
                                  shape: BoxShape.circle,
                                ),
                                child: ClipOval(
                                  child: farmerPic != null
                                      ? Image.file(farmerPic, fit: BoxFit.cover, width: 55, height: 55)
                                      : Icon(Icons.person_rounded, size: 30, color: greenColor),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      fasal.farmerName,
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? Colors.white : Colors.black,
                                      ),
                                    ),
                                    Text(
                                      '+92 ${fasal.farmerPhone}',
                                      style: TextStyle(fontSize: 13, color: Colors.grey[500]),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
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
                        color: const Color(0xFFF57C00),
                        isDark: isDark,
                        children: [
                          _buildDetailRow(Icons.grass_rounded, _t('Crop Type', 'فصل کی قسم', 'Fasal Ki Qisam'), displayCrop, isDark),
                          _buildDetailRow(Icons.crop_square_rounded, _t('Total Acres', 'کل ایکڑ', 'Kul Acre'), '${fasal.acres.toStringAsFixed(1)} ${_t('acres', 'ایکڑ', 'acres')}', isDark),
                          _buildDetailRow(Icons.percent_rounded, _t('Ready %', 'تیاری %', 'Tayari %'), '${fasal.readyPercent.toInt()}%', isDark, valueColor: readyColor),
                          const SizedBox(height: 8),
                          Container(
                            height: 8,
                            decoration: BoxDecoration(
                              color: Colors.grey.withAlpha(50),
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
    String price = '';
    final priceMatch = RegExp(r'Price: Rs (\d+)').firstMatch(deal.notes);
    if (priceMatch != null) {
      price = priceMatch.group(1)!;
    }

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
        border: Border.all(color: Colors.grey.withAlpha(50)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Text('Rs ', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green)),
                  Text(
                    price,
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
                  color: statusColor.withAlpha(25),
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
                color: color.withAlpha(25),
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
            width: isUrdu ? 100 : 90,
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

  // ==================== LANGUAGE CHANGE HANDLER ====================

  void _onLanguageChange() {
    if (mounted) {
      setState(() {});
    }
  }

  // ==================== INIT & DISPOSE ====================

  @override
  void initState() {
    super.initState();
    _loadOperatorPhone();
    _loadData();
    languageNotifier.addListener(_onLanguageChange);
  }

  @override
  void dispose() {
    _undoTimer?.cancel();
    languageNotifier.removeListener(_onLanguageChange);
    super.dispose();
  }

  // ==================== BUILD ====================

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = const Color(0xFF2E7D32);

    return Directionality(
      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF8F9FA),
        appBar: AppBar(
          title: Text(
            _t('Fasal Map', 'فصل کا نقشہ', 'Fasal Map'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
          ),
          centerTitle: true,
          backgroundColor: primary,
          foregroundColor: Colors.white,
        ),
        body: Column(
          children: [
            const SizedBox(height: 8),

            // Crop Filters Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: SizedBox(
                height: 42,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _cropFilters.length,
                  itemBuilder: (context, index) {
                    final filter = _cropFilters[index];
                    final isSelected = _selectedCropFilter == filter;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: FilterChip(
                        label: Text(
                          filter,
                          style: TextStyle(
                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                            fontSize: 12,
                          ),
                        ),
                        selected: isSelected,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() => _selectedCropFilter = filter);
                            _filterFasals();
                          }
                        },
                        backgroundColor: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                        selectedColor: primary.withAlpha(25),
                        checkmarkColor: primary,
                        labelStyle: TextStyle(
                          color: isSelected ? primary : (isDark ? Colors.white70 : Colors.grey[700]),
                        ),
                        side: BorderSide(
                          color: isSelected ? primary : (isDark ? Colors.grey.withAlpha(50) : Colors.grey.withAlpha(76)),
                          width: 1,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // Content
            Expanded(
              child: _operatorPhone.isEmpty || _isLoading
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
                    Icon(Icons.grass_outlined, size: 80, color: Colors.grey.withAlpha(100)),
                    const SizedBox(height: 16),
                    Text(
                      _t('No crops available', 'کوئی فصل دستیاب نہیں', 'Koi fasal dastiyab nahi'),
                      style: TextStyle(fontSize: 16, color: Colors.grey[500]),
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
                color: primary,
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _filteredFasals.length,
                  itemBuilder: (context, index) {
                    final fasal = _filteredFasals[index];
                    final avgRating = _getFarmerAverageRating(fasal.farmerPhone);
                    final reviewCount = _getFarmerReviews(fasal.farmerPhone).length;
                    final photoPaths = _getPhotoPaths(fasal);
                    final firstPhoto = photoPaths.isNotEmpty ? photoPaths.first : null;
                    final farmerPicFuture = _getFarmerProfilePic(fasal.farmerPhone);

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
                      child: GestureDetector(
                        onTap: () => _showCropDetails(fasal),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withAlpha(15),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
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
                                      color: Colors.grey.withAlpha(25),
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
                                        FutureBuilder<File?>(
                                          future: farmerPicFuture,
                                          builder: (context, snapshot) {
                                            final farmerPic = snapshot.data;
                                            return Container(
                                              width: 50,
                                              height: 50,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFF57C00).withAlpha(25),
                                                shape: BoxShape.circle,
                                              ),
                                              child: ClipOval(
                                                child: farmerPic != null
                                                    ? Image.file(farmerPic, fit: BoxFit.cover, width: 50, height: 50)
                                                    : Icon(Icons.person_rounded, color: const Color(0xFFF57C00), size: 28),
                                              ),
                                            );
                                          },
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
                                                overflow: TextOverflow.ellipsis,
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
                                            color: _getReadyColor(fasal.readyPercent).withAlpha(25),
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
                                        Expanded(
                                          child: _buildInfoChip(
                                            Icons.location_on_rounded,
                                            fasal.location,
                                            isDark,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        SizedBox(
                                          width: 80,
                                          height: 36,
                                          child: ElevatedButton(
                                            onPressed: () => _sendDeal(fasal),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: primary,
                                              foregroundColor: Colors.white,
                                              padding: EdgeInsets.zero,
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(10),
                                              ),
                                            ),
                                            child: Text(
                                              _t('Deal', 'سودا', 'Deal'),
                                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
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
                                        color: Colors.grey.withAlpha(50),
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
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String text, bool isDark) {
    return Container(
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