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
  bool _isLoading = true;
  late AnimationController _fabController;
  late Animation<double> _fabAnim;

  final List<String> _cropFilters = ['All', 'Wheat', 'Rice', 'Cotton', 'Sugarcane', 'Corn', 'Sunflower'];

  @override
  void initState() {
    super.initState();
    _loadLanguage();
    _loadOperatorPhone();
    _loadFasals();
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

  Future<void> _loadFasals() async {
    setState(() => _isLoading = true);
    try {
      final allFasals = await appDatabase.getAllFasalInfo();
      setState(() {
        _allFasals = allFasals.where((f) => f.isAvailable == true).toList();
        _filteredFasals = _allFasals;
      });
    } catch (e) {
      debugPrint('Error loading fasals: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _filterFasals() {
    if (_selectedCropFilter == 'All') {
      setState(() {
        _filteredFasals = _allFasals;
      });
    } else {
      setState(() {
        _filteredFasals = _allFasals.where((f) => f.cropType == _selectedCropFilter).toList();
      });
    }
  }

  Future<void> _sendDeal(FasalInfoData fasal) async {
    final priceController = TextEditingController();
    final notesController = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    // Calculate total estimated price (acres * ready percent based)
    final estimatedPrice = (fasal.acres * (fasal.readyPercent / 100) * 50000).toInt();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Icon(Icons.handshake_rounded, color: primary, size: 28),
              const SizedBox(width: 10),
              Text(
                _t('Send Deal', 'سودا بھیجیں', 'Deal Bhejein'),
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Farmer Info Card
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: primary.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.person_rounded, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            '${_t('Farmer', 'کسان', 'Kisan')}: ${fasal.farmerName}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.grass_rounded, size: 18),
                          const SizedBox(width: 8),
                          Text('${_t('Crop', 'فصل', 'Fasal')}: ${fasal.cropType}'),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.crop_square_rounded, size: 18),
                          const SizedBox(width: 8),
                          Text('${_t('Acres', 'ایکڑ', 'Acre')}: ${fasal.acres.toStringAsFixed(1)}'),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.location_on_rounded, size: 18),
                          const SizedBox(width: 8),
                          Text('${_t('Location', 'مقام', 'Muqam')}: ${fasal.location}'),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.percent_rounded, size: 18),
                          const SizedBox(width: 8),
                          Text('${_t('Ready', 'تیار', 'Tayyar')}: ${fasal.readyPercent.toInt()}%'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Price Field
                TextField(
                  controller: priceController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: _t('Offer Price (PKR)', 'قیمت (روپے)', 'Qeemat (Rupees)'),
                    hintText: 'e.g. 250000',
                    prefixIcon: const Icon(Icons.currency_rupee_rounded),
                    helperText: _t('Suggested price: Rs ${estimatedPrice.toString()}', 'تجویز کردہ قیمت: ${estimatedPrice} روپے', 'Suggested price: ${estimatedPrice} rupees'),
                    helperStyle: TextStyle(fontSize: 11, color: Colors.grey[500]),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 12),

                // Notes Field
                TextField(
                  controller: notesController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: _t('Notes (optional)', 'نوٹس (اختیاری)', 'Notes (optional)'),
                    hintText: _t('e.g., Ready for harvest next week', 'مثلاً اگلے ہفتے کٹائی کے لیے تیار', 'e.g., Harvest ready next week'),
                    prefixIcon: const Icon(Icons.note_rounded),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              child: Text(
                _t('Cancel', 'منسوخ', 'Cancel'),
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                if (priceController.text.isNotEmpty) {
                  Navigator.pop(context, true);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(_t('Please enter price', 'قیمت درج کریں', 'Price darj karein')),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: Text(_t('Send Deal', 'سودا بھیجیں', 'Deal Bhejein')),
            ),
          ],
        );
      },
    );

    if (result == true && priceController.text.isNotEmpty) {
      await appDatabase.insertDeal(
        DealsCompanion(
          operatorPhone: Value(_operatorPhone),
          farmerPhone: Value(fasal.farmerPhone),
          fasalInfoId: Value(fasal.id),
          status: const Value('pending'),
          notes: Value('Price: PKR ${priceController.text}\nCrop: ${fasal.cropType}\nAcres: ${fasal.acres}\nLocation: ${fasal.location}\nNotes: ${notesController.text}'),
        ),
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_t('✅ Deal sent to farmer!', '✅ سودا کسان کو بھیج دیا گیا!', '✅ Deal farmer ko bhej di gayi!')),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  String _t(String en, String ur, String roman) {
    if (_selectedLang == 'ur') return ur;
    if (_selectedLang == 'roman_ur') return roman;
    return en;
  }

  bool get isUrdu => _selectedLang == 'ur';

  @override
  void dispose() {
    _fabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _t('Fasal Map', 'فصل کا نقشہ', 'Fasal Ka Naqsha'),
          style: TextStyle(
            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list_rounded),
            onSelected: (value) {
              setState(() {
                _selectedCropFilter = value;
                _filterFasals();
              });
            },
            itemBuilder: (context) => _cropFilters.map((crop) {
              return PopupMenuItem(
                value: crop,
                child: Row(
                  children: [
                    Icon(Icons.grass_rounded, color: crop == _selectedCropFilter ? primary : null, size: 18),
                    const SizedBox(width: 8),
                    Text(crop),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
      body: _operatorPhone.isEmpty || _isLoading
          ? Center(child: CircularProgressIndicator(color: primary))
          : _filteredFasals.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.grass_outlined, size: 80, color: Colors.grey.withValues(alpha: 0.4)),
            const SizedBox(height: 16),
            Text(
              _t('No crops available', 'کوئی فصل دستیاب نہیں', 'Koi fasal dastiyab nahi'),
              style: TextStyle(fontSize: 16, color: Colors.grey[500]),
            ),
            const SizedBox(height: 8),
            Text(
              _t('Farmers will upload their crops here', 'کسان اپنی فصلیں یہاں اپ لوڈ کریں گے', 'Kisan apni fasalein yahan upload karein ge'),
              style: TextStyle(fontSize: 13, color: Colors.grey[400]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _loadFasals,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _filteredFasals.length,
          itemBuilder: (context, index) {
            final fasal = _filteredFasals[index];
            return TweenAnimationBuilder<double>(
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
              child: _buildFasalCard(fasal, isDark, primary, index),
            );
          },
        ),
      ),
      floatingActionButton: ScaleTransition(
        scale: _fabAnim,
        child: FloatingActionButton.extended(
          onPressed: _loadFasals,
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

  Widget _buildFasalCard(FasalInfoData fasal, bool isDark, Color primary, int index) {
    final colors = [
      const Color(0xFF2E7D32),
      const Color(0xFF1976D2),
      const Color(0xFF7B1FA2),
      const Color(0xFFF57C00),
      const Color(0xFFD32F2F),
    ];
    final cardColor = colors[index % colors.length];
    final readyColor = _getReadyColor(fasal.readyPercent);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
          // Photo if exists
          if (fasal.photoPath != null && fasal.photoPath!.isNotEmpty)
            FutureBuilder<bool>(
              future: _checkFileExists(fasal.photoPath!),
              builder: (context, snapshot) {
                if (snapshot.hasData && snapshot.data == true) {
                  return ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                    child: Image.file(
                      File(fasal.photoPath!),
                      height: 150,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          height: 150,
                          color: Colors.grey.withValues(alpha: 0.2),
                          child: const Center(child: Icon(Icons.broken_image, size: 40, color: Colors.grey)),
                        );
                      },
                    ),
                  );
                }
                return Container(
                  height: 150,
                  width: double.infinity,
                  color: Colors.grey.withValues(alpha: 0.1),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.image_not_supported_rounded, size: 40, color: Colors.grey[400]),
                        const SizedBox(height: 8),
                        Text(
                          _t('No photo', 'کوئی تصویر نہیں', 'Koi photo nahi'),
                          style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header row
                Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: cardColor.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          fasal.cropType.isNotEmpty ? fasal.cropType[0].toUpperCase() : '🌾',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: cardColor),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fasal.cropType,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_t('Farmer', 'کسان', 'Kisan')}: ${fasal.farmerName}',
                            style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                          ),
                          Text(
                            '${_t('Location', 'مقام', 'Muqam')}: ${fasal.location}',
                            style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                          ),
                        ],
                      ),
                    ),
                    // Ready percent badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: readyColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${fasal.readyPercent.toInt()}%',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: readyColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Stats row
                Row(
                  children: [
                    _infoChip(
                      Icons.crop_square_rounded,
                      _t('Acres', 'ایکڑ', 'Acre'),
                      '${fasal.acres.toStringAsFixed(1)}',
                      isDark,
                    ),
                    const SizedBox(width: 8),
                    _infoChip(
                      Icons.location_on_rounded,
                      _t('Location', 'مقام', 'Muqam'),
                      fasal.location,
                      isDark,
                      maxWidth: 100,
                    ),
                    const Spacer(),
                    // Deal button
                    SizedBox(
                      width: 90,
                      height: 36,
                      child: ElevatedButton.icon(
                        onPressed: () => _sendDeal(fasal),
                        icon: const Icon(Icons.handshake_rounded, size: 16),
                        label: Text(_t('Deal', 'سودا', 'Deal')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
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

                const SizedBox(height: 12),

                // Progress bar for ready percentage
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _t('Harvest Readiness', 'کٹائی کی تیاری', 'Katai ki tayari'),
                      style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: FractionallySizedBox(
                        widthFactor: (fasal.readyPercent / 100).clamp(0.0, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            color: readyColor,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.grey[500]),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              value,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: isDark ? Colors.white : Colors.black),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Color _getReadyColor(double percent) {
    if (percent < 40) return Colors.red;
    if (percent < 70) return Colors.orange;
    return Colors.green;
  }
}