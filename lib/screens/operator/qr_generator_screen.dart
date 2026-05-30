import 'dart:io';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:image_picker/image_picker.dart';
import '../../utils/language_manager.dart';

class QRGeneratorScreen extends StatefulWidget {
  final String operatorPhone;
  final String operatorName;
  final File? profilePic;

  const QRGeneratorScreen({
    super.key,
    required this.operatorPhone,
    required this.operatorName,
    this.profilePic,
  });

  @override
  State<QRGeneratorScreen> createState() => _QRGeneratorScreenState();
}

class _QRGeneratorScreenState extends State<QRGeneratorScreen> {
  final TextEditingController _businessName = TextEditingController();
  final TextEditingController _operatorNameController = TextEditingController();
  final TextEditingController _experience = TextEditingController();
  final TextEditingController _location = TextEditingController();
  final TextEditingController _about = TextEditingController();

  File? _businessLogo;
  List<File> _harvestImages = [];
  String? _qrData;
  bool _isGenerated = false;
  bool _isGenerating = false;
  bool _isRefreshing = false;

  String _currentLang = 'en';

  final List<Map<String, dynamic>> _availableServices = [
    {'icon': Icons.agriculture, 'name_en': 'Wheat Harvesting', 'name_ur': 'گندم کی کٹائی', 'name_roman': 'Gandum Ki Katai', 'color': Color(0xFFD4A017), 'emoji': '🌾'},
    {'icon': Icons.grass, 'name_en': 'Rice Harvesting', 'name_ur': 'چاول کی کٹائی', 'name_roman': 'Chawal Ki Katai', 'color': Color(0xFF8FBC8F), 'emoji': '🍚'},
    {'icon': Icons.forest, 'name_en': 'Cotton Harvesting', 'name_ur': 'کپاس کی کٹائی', 'name_roman': 'Kapas Ki Katai', 'color': Color(0xFFF5F5DC), 'emoji': '🌿'},
    {'icon': Icons.crop, 'name_en': 'Corn Harvesting', 'name_ur': 'مکئی کی کٹائی', 'name_roman': 'Makai Ki Katai', 'color': Color(0xFFFFD700), 'emoji': '🌽'},
    {'icon': Icons.directions_car, 'name_en': 'Tractor Service', 'name_ur': 'ٹریکٹر سروس', 'name_roman': 'Tractor Service', 'color': Color(0xFF8B4513), 'emoji': '🚜'},
    {'icon': Icons.agriculture_rounded, 'name_en': 'Plowing Service', 'name_ur': 'ہل چلانے کی سروس', 'name_roman': 'Hal Chalaney Ki Service', 'color': Color(0xFFA0522D), 'emoji': '💧'},
    {'icon': Icons.local_shipping, 'name_en': 'Transport Service', 'name_ur': 'ٹرانسپورٹ سروس', 'name_roman': 'Transport Service', 'color': Color(0xFF4682B4), 'emoji': '📦'},
    {'icon': Icons.build, 'name_en': 'Machine Repair', 'name_ur': 'مشین مرمت', 'name_roman': 'Machine Marammat', 'color': Color(0xFF708090), 'emoji': '🛠️'},
    {'icon': Icons.water_drop, 'name_en': 'Spraying Service', 'name_ur': 'اسپرے سروس', 'name_roman': 'Spray Service', 'color': Color(0xFF00BFFF), 'emoji': '💦'},
    {'icon': Icons.grass_outlined, 'name_en': 'Seed Planting', 'name_ur': 'بیج بونے کی سروس', 'name_roman': 'Beej Bone Ki Service', 'color': Color(0xFF32CD32), 'emoji': '🌱'},
  ];

  List<int> _selectedServiceIndices = [];

  static const Color _primaryGreen = Color(0xFF2E7D32);
  static const Color _lightGreen = Color(0xFF4CAF50);
  static const Color _darkGreen = Color(0xFF1B5E20);
  static const Color _orange = Color(0xFFE87722);

  @override
  void initState() {
    super.initState();
    _currentLang = languageNotifier.value;
    _businessName.text = widget.operatorName;
    _operatorNameController.text = widget.operatorName;
    languageNotifier.addListener(_onLanguageChange);
  }

  void _onLanguageChange() {
    if (mounted) {
      setState(() {
        _currentLang = languageNotifier.value;
      });
    }
  }

  @override
  void dispose() {
    languageNotifier.removeListener(_onLanguageChange);
    super.dispose();
  }

  String _t(String en, String ur, String roman) {
    if (_currentLang == 'ur') return ur;
    if (_currentLang == 'roman') return roman;
    return en;
  }

  Future<void> _pickBusinessLogo() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (image != null) {
      setState(() => _businessLogo = File(image.path));
    }
  }

  Future<void> _addHarvestImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (image != null) {
      setState(() => _harvestImages.add(File(image.path)));
    }
  }

  void _removeHarvestImage(int index) {
    setState(() => _harvestImages.removeAt(index));
  }

  void _toggleService(int index) {
    setState(() {
      if (_selectedServiceIndices.contains(index)) {
        _selectedServiceIndices.remove(index);
      } else {
        _selectedServiceIndices.add(index);
      }
    });
  }

  void _selectAllServices() {
    setState(() {
      if (_selectedServiceIndices.length == _availableServices.length) {
        _selectedServiceIndices.clear();
      } else {
        _selectedServiceIndices = List.generate(_availableServices.length, (i) => i);
      }
    });
  }

  Future<void> _refresh() async {
    setState(() => _isRefreshing = true);
    await Future.delayed(const Duration(milliseconds: 800));
    setState(() => _isRefreshing = false);
    _showSnackBar(_t('Refreshed!', 'ریفریش ہو گیا!', 'Refresh ho gaya!'), _primaryGreen);
  }

  void _generateQR() {
    if (_businessName.text.trim().isEmpty) {
      _showSnackBar(_t('Please enter business name', 'براہ کرم بزنس نام درج کریں', 'Business name daalain'), Colors.red);
      return;
    }

    setState(() => _isGenerating = true);

    final selectedServices = _selectedServiceIndices.map((i) => ({
      'name': _getServiceNameByIndex(i),
      'color': _availableServices[i]['color'].toString(),
      'emoji': _availableServices[i]['emoji'],
    })).toList();

    final qrData = {
      'type': 'business_card',
      'business': _businessName.text.trim(),
      'operator_name': _operatorNameController.text.trim(),
      'owner': widget.operatorName,
      'phone': widget.operatorPhone,
      'services': selectedServices,
      'experience': _experience.text.trim(),
      'location': _location.text.trim(),
      'about': _about.text.trim(),
      'hasLogo': _businessLogo != null,
      'hasHarvestImages': _harvestImages.isNotEmpty,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };

    Future.delayed(const Duration(milliseconds: 500), () {
      setState(() {
        _qrData = qrData.toString();
        _isGenerated = true;
        _isGenerating = false;
      });
      _showSnackBar(_t('QR Code Generated!', 'کیو آر کوڈ بن گیا!', 'QR Code ban gaya!'), _primaryGreen);
    });
  }

  void _shareQR() {
    if (_qrData == null) return;

    final servicesText = _selectedServiceIndices.isEmpty
        ? _t('Not specified', 'واضح نہیں', 'Not specified')
        : _selectedServiceIndices.map((i) => '${_availableServices[i]['emoji']} ${_getServiceNameByIndex(i)}').join('\n');

    final message = '''
╔════════════════════════════════════════╗
║     🌾 HARVESTMATE BUSINESS CARD 🌾     ║
╠════════════════════════════════════════╣
║ 🏢 Business: ${_businessName.text}
║ 👤 Operator: ${_operatorNameController.text}
║ 📞 Phone: +92 ${widget.operatorPhone}
║ ⭐ Experience: ${_experience.text.isEmpty ? 'Not specified' : '${_experience.text} years'}
║ 📍 Location: ${_location.text.isEmpty ? 'Not specified' : _location.text}
╠════════════════════════════════════════╣
║ 🛠️ SERVICES OFFERED:
║ $servicesText
╠════════════════════════════════════════╣
║ 📱 Scan QR to connect on HarvestMate!
╚════════════════════════════════════════╝
''';

    Share.share(message);
    _showSnackBar(_t('Shared successfully!', 'شیئر ہو گیا!', 'Share ho gaya!'), _primaryGreen);
  }

  String _getServiceNameByIndex(int index) {
    final service = _availableServices[index];
    return _t(service['name_en'], service['name_ur'], service['name_roman']);
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontSize: 13)),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF6F3EE);
    final selectedCount = _selectedServiceIndices.length;

    return Directionality(
      textDirection: _currentLang == 'ur' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          title: Text(
            _t('Business QR', 'بزنس کیو آر', 'Business QR'),
            style: TextStyle(fontFamily: _currentLang == 'ur' ? 'NotoNastaliqUrdu' : null),
          ),
          centerTitle: true,
          backgroundColor: _primaryGreen,
          foregroundColor: Colors.white,
        ),
        body: WillPopScope(
          onWillPop: () async {
            Navigator.pop(context);
            return false;
          },
          child: RefreshIndicator(
            onRefresh: _refresh,
            color: _primaryGreen,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),

                  // Profile Card
                  _buildProfileCard(isDark),
                  const SizedBox(height: 20),

                  // Title
                  Center(
                    child: Column(
                      children: [
                        Text(
                          _t('Business QR Code', 'بزنس کیو آر کوڈ', 'Business QR Code'),
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: _primaryGreen,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _t('Create your professional business card', 'اپنا پروفیشنل بزنس کارڈ بنائیں', 'Apna professional business card banayein'),
                          style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Operator Name Field
                  _buildOperatorNameSection(isDark),
                  const SizedBox(height: 16),

                  // Business Info Section
                  _buildBusinessInfoSection(isDark),
                  const SizedBox(height: 16),

                  // About Section
                  _buildAboutSection(isDark),
                  const SizedBox(height: 16),

                  // Harvest Images Section
                  _buildHarvestImagesSection(isDark),
                  const SizedBox(height: 16),

                  // Services Section
                  _buildServicesSection(isDark, selectedCount),
                  const SizedBox(height: 16),

                  // Experience & Location
                  _buildExperienceLocationSection(isDark),
                  const SizedBox(height: 24),

                  // Generate Button
                  _buildGenerateButton(),

                  // QR Code Display with Business Card Preview
                  if (_isGenerated) ...[
                    const SizedBox(height: 24),
                    _buildBusinessCardPreview(isDark),
                    const SizedBox(height: 16),
                    _buildShareButton(),
                  ],

                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileCard(bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_lightGreen, _primaryGreen, _darkGreen],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _primaryGreen.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Stack(
            children: [
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: ClipOval(
                  child: _businessLogo != null
                      ? Image.file(_businessLogo!, fit: BoxFit.cover)
                      : (widget.profilePic != null
                      ? Image.file(widget.profilePic!, fit: BoxFit.cover)
                      : Center(
                    child: Icon(Icons.person, size: 38, color: _primaryGreen),
                  )),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: _pickBusinessLogo,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: _orange,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(Icons.camera_alt, size: 14, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.operatorName,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    '+92 ${widget.operatorPhone}',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    _t('Operator', 'آپریٹر', 'Operator'),
                    style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOperatorNameSection(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2D) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _primaryGreen.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.badge, color: _primaryGreen, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                _t('Operator Display Name', 'آپریٹر کا نام', 'Operator Ka Naam'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _operatorNameController,
            style: TextStyle(fontSize: 15, color: isDark ? Colors.white : Colors.black),
            textAlign: _currentLang == 'ur' ? TextAlign.right : TextAlign.left,
            decoration: InputDecoration(
              hintText: _t('Enter operator name', 'آپریٹر کا نام درج کریں', 'Operator ka naam daalein'),
              hintStyle: TextStyle(fontSize: 13, color: Colors.grey[500]),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF5F5F5),
              contentPadding: const EdgeInsets.all(14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBusinessInfoSection(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2D) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _primaryGreen.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.business_center, color: _primaryGreen, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                _t('Business Name', 'بزنس کا نام', 'Business Ka Naam'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _businessName,
            style: TextStyle(fontSize: 15, color: isDark ? Colors.white : Colors.black),
            textAlign: _currentLang == 'ur' ? TextAlign.right : TextAlign.left,
            decoration: InputDecoration(
              hintText: _t('Enter business name', 'بزنس کا نام درج کریں', 'Business ka naam daalein'),
              hintStyle: TextStyle(fontSize: 13, color: Colors.grey[500]),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF5F5F5),
              contentPadding: const EdgeInsets.all(14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAboutSection(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2D) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _primaryGreen.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.info, color: _primaryGreen, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                _t('About Business', 'بزنس کے بارے میں', 'Business Ke Bare Mein'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _about,
            maxLines: 3,
            style: TextStyle(fontSize: 14, color: isDark ? Colors.white : Colors.black),
            textAlign: _currentLang == 'ur' ? TextAlign.right : TextAlign.left,
            decoration: InputDecoration(
              hintText: _t('Tell about your services...', 'اپنی خدمات کے بارے میں بتائیں...', 'Apni khidmat ke bare mein bataein...'),
              hintStyle: TextStyle(fontSize: 13, color: Colors.grey[500]),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF5F5F5),
              contentPadding: const EdgeInsets.all(14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHarvestImagesSection(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2D) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _primaryGreen.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.photo_library, color: _primaryGreen, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                _t('Harvest Photos', 'فصل کی تصاویر', 'Fasal Ki Tasaveer'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _addHarvestImage,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: _primaryGreen.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _primaryGreen.withOpacity(0.3)),
              ),
              child: Column(
                children: [
                  Icon(Icons.add_photo_alternate, color: _primaryGreen, size: 32),
                  const SizedBox(height: 6),
                  Text(
                    _t('Add harvest photos', 'فصل کی تصاویر شامل کریں', 'Fasal ki tasaveer shamil karein'),
                    style: TextStyle(color: _primaryGreen, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          if (_harvestImages.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 80,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _harvestImages.length,
                itemBuilder: (context, index) => Stack(
                  children: [
                    Container(
                      margin: const EdgeInsets.only(right: 8),
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        image: DecorationImage(
                          image: FileImage(_harvestImages[index]),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 2,
                      right: 10,
                      child: GestureDetector(
                        onTap: () => _removeHarvestImage(index),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close, size: 10, color: Colors.white),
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
    );
  }

  Widget _buildServicesSection(bool isDark, int selectedCount) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2D) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _primaryGreen.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.miscellaneous_services, color: _primaryGreen, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _t('Services Offered', 'خدمات', 'Khidmat'),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _primaryGreen.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  '$selectedCount ${_t('selected', 'منتخب', 'selected')}',
                  style: TextStyle(fontSize: 12, color: _primaryGreen, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_availableServices.isNotEmpty)
            TextButton(
              onPressed: _selectAllServices,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    selectedCount == _availableServices.length
                        ? Icons.check_box
                        : Icons.check_box_outline_blank,
                    size: 18,
                    color: _primaryGreen,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    selectedCount == _availableServices.length
                        ? _t('Clear All', 'سب ہٹائیں', 'Sab Hataein')
                        : _t('Select All', 'سب منتخب کریں', 'Sab Muntakhab Karein'),
                    style: TextStyle(fontSize: 13, color: _primaryGreen),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _availableServices.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final service = _availableServices[index];
              final isSelected = _selectedServiceIndices.contains(index);
              final serviceName = _getServiceNameByIndex(index);
              final serviceColor = service['color'] as Color;
              return GestureDetector(
                onTap: () => _toggleService(index),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? serviceColor.withOpacity(0.1)
                        : (isDark ? const Color(0xFF1E1E1E) : Colors.grey[50]),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? serviceColor : Colors.grey.withOpacity(0.2),
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: serviceColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          service['icon'] as IconData,
                          size: 22,
                          color: serviceColor,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          serviceName,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                            color: isSelected
                                ? serviceColor
                                : (isDark ? Colors.white70 : Colors.black87),
                          ),
                        ),
                      ),
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected ? serviceColor : Colors.transparent,
                          border: Border.all(
                            color: isSelected ? serviceColor : Colors.grey[400]!,
                            width: 2,
                          ),
                        ),
                        child: isSelected
                            ? Icon(Icons.check, size: 14, color: Colors.white)
                            : null,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildExperienceLocationSection(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2D) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _primaryGreen.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.workspace_premium, color: _primaryGreen, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _experience,
                  keyboardType: TextInputType.number,
                  textAlign: _currentLang == 'ur' ? TextAlign.right : TextAlign.left,
                  style: TextStyle(fontSize: 15, color: isDark ? Colors.white : Colors.black),
                  decoration: InputDecoration(
                    hintText: _t('Years of Experience', 'تجربہ (سال)', 'Tajurba (Saal)'),
                    hintStyle: TextStyle(fontSize: 13, color: Colors.grey[500]),
                    suffixText: _t('years', 'سال', 'saal'),
                    suffixStyle: TextStyle(fontSize: 13, color: _primaryGreen),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF5F5F5),
                    contentPadding: const EdgeInsets.all(14),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _primaryGreen.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.location_on, color: _primaryGreen, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _location,
                  textAlign: _currentLang == 'ur' ? TextAlign.right : TextAlign.left,
                  style: TextStyle(fontSize: 15, color: isDark ? Colors.white : Colors.black),
                  decoration: InputDecoration(
                    hintText: _t('Service Location', 'خدمت کا مقام', 'Khidmat Ka Muqam'),
                    hintStyle: TextStyle(fontSize: 13, color: Colors.grey[500]),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: isDark ? const Color(0xFF1E1E1E) : const Color(0xFFF5F5F5),
                    contentPadding: const EdgeInsets.all(14),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGenerateButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _isGenerating ? null : _generateQR,
        style: ElevatedButton.styleFrom(
          backgroundColor: _primaryGreen,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: _isGenerating
            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.qr_code, size: 24),
            const SizedBox(width: 10),
            Text(
              _t('Generate QR Code', 'کیو آر کوڈ بنائیں', 'QR Code Banayein'),
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBusinessCardPreview(bool isDark) {
    final selectedServices = _selectedServiceIndices.map((i) => _availableServices[i]).toList();

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with QR Code and Logo
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [_lightGreen, _primaryGreen, _darkGreen],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
            ),
            child: Row(
              children: [
                // QR Code
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: QrImageView(
                    data: _qrData!,
                    version: QrVersions.auto,
                    size: 80,
                    eyeStyle: const QrEyeStyle(
                      color: Color(0xFF2E7D32),
                      eyeShape: QrEyeShape.circle,
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      color: Color(0xFFE87722),
                      dataModuleShape: QrDataModuleShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                // Logo
                Expanded(
                  child: Container(
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: _businessLogo != null
                          ? ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.file(_businessLogo!, height: 70, width: 70, fit: BoxFit.cover),
                      )
                          : (widget.profilePic != null
                          ? ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.file(widget.profilePic!, height: 70, width: 70, fit: BoxFit.cover),
                      )
                          : Icon(Icons.business, size: 40, color: Colors.white)),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Business Info
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _businessName.text,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: _primaryGreen,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _operatorNameController.text,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 12),
                Divider(color: Colors.grey[300]),
                const SizedBox(height: 12),

                // Services - ALL selected services (not limited)
                if (selectedServices.isNotEmpty) ...[
                  Text(
                    _t('Services', 'خدمات', 'Khidmat'),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _primaryGreen,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: selectedServices.map((service) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: (service['color'] as Color).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: service['color'] as Color),
                        ),
                        child: Text(
                          '${service['emoji']} ${_getServiceNameByIndex(_availableServices.indexOf(service))}',
                          style: TextStyle(
                            fontSize: 12,
                            color: service['color'] as Color,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                ],

                // Location & Experience
                Row(
                  children: [
                    Icon(Icons.location_on, size: 16, color: _primaryGreen),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        _location.text.isEmpty ? _t('Location not specified', 'مقام واضح نہیں', 'Muqam clear nahi') : _location.text,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.workspace_premium, size: 16, color: _primaryGreen),
                    const SizedBox(width: 4),
                    Text(
                      _experience.text.isEmpty
                          ? _t('Experience not specified', 'تجربہ واضح نہیں', 'Tajurba clear nahi')
                          : '${_experience.text} ${_t('years', 'سال', 'saal')}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // About
                if (_about.text.isNotEmpty) ...[
                  Divider(color: Colors.grey[300]),
                  const SizedBox(height: 8),
                  Text(
                    _t('About', 'تعارف', 'Taaruf'),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: _primaryGreen,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _about.text,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                      height: 1.4,
                    ),
                  ),
                ],

                const SizedBox(height: 16),
                Divider(color: Colors.grey[300]),
                const SizedBox(height: 12),

                // Contact Info
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _primaryGreen.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.phone, size: 16, color: _primaryGreen),
                    ),
                    const SizedBox(width: 12),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        '+92 ${widget.operatorPhone}',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Harvest Images
          if (_harvestImages.isNotEmpty) ...[
            Container(
              height: 100,
              margin: const EdgeInsets.only(bottom: 20),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _harvestImages.length,
                itemBuilder: (context, index) => Container(
                  margin: const EdgeInsets.only(right: 10),
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    image: DecorationImage(
                      image: FileImage(_harvestImages[index]),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildShareButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _shareQR,
        icon: Icon(Icons.share, size: 22, color: _primaryGreen),
        label: Text(
          _t('Share Business Card', 'بزنس کارڈ شیئر کریں', 'Business Card Share Karein'),
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _primaryGreen),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: _primaryGreen,
          side: BorderSide(color: _primaryGreen, width: 1.5),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }
}