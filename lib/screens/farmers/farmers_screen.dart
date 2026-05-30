import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart' show Value;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../db/database.dart';
import '../../utils/language_manager.dart';
import '../../utils/data_sync_notifier.dart';
import '../../main.dart';
import '../../db/database_instance.dart';
import 'qr_scanner_screen.dart';

class FarmersScreen extends StatefulWidget {
  const FarmersScreen({super.key});

  @override
  State<FarmersScreen> createState() => _FarmersScreenState();
}

class _FarmersScreenState extends State<FarmersScreen>
    with TickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedLang = 'en';
  String _userPhone = '';
  late AnimationController _fabController;
  late Animation<double> _fabAnim;

  Farmer? _lastDeletedFarmer;
  List<Job>? _lastDeletedJobs;
  List<FarmerPayment>? _lastDeletedPayments;
  Timer? _undoTimer;

  @override
  void initState() {
    super.initState();
    _loadLanguage();
    _loadUserPhone();
    languageNotifier.addListener(_onLanguageChange);
    _fabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _fabAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _fabController, curve: Curves.easeOut),
    );
    _fabController.forward();
  }

  void _onLanguageChange() {
    if (mounted) {
      setState(() {
        _selectedLang = languageNotifier.value;
      });
    }
  }

  Future<void> _loadUserPhone() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() => _userPhone = prefs.getString('phone') ?? '');
    }
  }

  Future<void> _loadLanguage() async {
    final lang = await LanguageManager.getSavedLanguage();
    if (mounted) {
      setState(() => _selectedLang = lang);
    }
  }

  String _t(String en, String ur, String roman) {
    if (_selectedLang == 'ur') return ur;
    if (_selectedLang == 'roman') return roman;
    return en;
  }

  bool get isUrdu => _selectedLang == 'ur';
  bool get isRoman => _selectedLang == 'roman';

  @override
  void dispose() {
    languageNotifier.removeListener(_onLanguageChange);
    _fabController.dispose();
    _searchController.dispose();
    _undoTimer?.cancel();
    super.dispose();
  }

  String _formatPhoneForDisplay(String phone) {
    String cleaned = phone.replaceAll(RegExp(r'^\+?92'), '');
    if (cleaned.startsWith('0')) {
      cleaned = cleaned.substring(1);
    }
    return cleaned;
  }

  String _getFullPhoneNumber(String phoneWithoutCode) {
    String cleaned = phoneWithoutCode.replaceAll(RegExp(r'[^\d]'), '');
    if (cleaned.startsWith('0')) {
      cleaned = cleaned.substring(1);
    }
    if (cleaned.startsWith('92')) {
      cleaned = cleaned.substring(2);
    }
    return cleaned;
  }

  void _copyToClipboard(String text, String message) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ==================== WHATSAPP LINK DIRECT OPEN (NEW) ====================
  Future<void> _openWhatsAppLinkDirect(String link) async {
    if (link.isEmpty) {
      _showSnackBar(_t('No link provided', 'کوئی لنک نہیں', 'Koi link nahi'), Colors.red);
      return;
    }

    String finalUrl = link;

    // Check if it's already a WhatsApp link
    if (link.contains('wa.me') || link.contains('whatsapp.com')) {
      if (!link.startsWith('http')) {
        finalUrl = 'https://$link';
      }
    }
    // If it's just a number, convert to WhatsApp link
    else if (RegExp(r'^[\d\s\+\(\)\-]+$').hasMatch(link)) {
      String cleanNumber = link.replaceAll(RegExp(r'[^\d]'), '');
      if (cleanNumber.startsWith('0')) cleanNumber = cleanNumber.substring(1);
      if (!cleanNumber.startsWith('92')) cleanNumber = '92$cleanNumber';
      finalUrl = 'https://wa.me/$cleanNumber';
    }
    // If it's some text with numbers, extract number
    else {
      final match = RegExp(r'\d+').firstMatch(link);
      if (match != null) {
        String cleanNumber = match.group(0)!;
        if (cleanNumber.startsWith('0')) cleanNumber = cleanNumber.substring(1);
        if (!cleanNumber.startsWith('92')) cleanNumber = '92$cleanNumber';
        finalUrl = 'https://wa.me/$cleanNumber';
      }
    }

    // Open the link directly
    try {
      final Uri uri = Uri.parse(finalUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        _showSnackBar(_t('Opening WhatsApp...', 'واٹس ایپ کھل رہا ہے...', 'WhatsApp khul raha hai...'), Colors.green);
      } else {
        _showSnackBar(_t('Cannot open link', 'لنک نہیں کھل سکا', 'Link nahi khul saka'), Colors.red);
      }
    } catch (e) {
      _showSnackBar(_t('Error opening link', 'لنک کھولنے میں خرابی', 'Link kholne mein kharabi'), Colors.red);
    }
  }

  // ==================== WHATSAPP OPEN FOR PHONE NUMBER (CALL) ====================
  Future<void> _openWhatsAppForCall(String phoneNumber) async {
    if (phoneNumber.isEmpty) {
      _showSnackBar(_t('No number available', 'کوئی نمبر نہیں', 'Koi number nahi'), Colors.red);
      return;
    }

    String cleanNumber = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');
    if (cleanNumber.isEmpty) {
      _showSnackBar(_t('Invalid number', 'غلط نمبر', 'Ghalat number'), Colors.red);
      return;
    }

    if (cleanNumber.startsWith('0')) {
      cleanNumber = cleanNumber.substring(1);
    }
    if (!cleanNumber.startsWith('92')) {
      cleanNumber = '92$cleanNumber';
    }

    final Uri url = Uri.parse('https://wa.me/$cleanNumber');
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
        _showSnackBar(_t('Opening WhatsApp...', 'واٹس ایپ کھل رہا ہے...', 'WhatsApp khul raha hai...'), Colors.green);
      } else {
        _showSnackBar(_t('Cannot open WhatsApp', 'واٹس ایپ نہیں کھل سکا', 'WhatsApp nahi khul saka'), Colors.red);
      }
    } catch (e) {
      _showSnackBar(_t('Error opening WhatsApp', 'واٹس ایپ کھولنے میں خرابی', 'WhatsApp kholne mein kharabi'), Colors.red);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<double> _getTotalDue(int farmerId) async {
    final jobs = await appDatabase.getAllJobs(_userPhone);
    double total = 0;
    for (final job in jobs) {
      if (job.farmerId == farmerId) {
        total += job.totalIncome;
      }
    }
    return total;
  }

  Future<double> _getTotalPaid(int farmerId) async {
    final payments = await appDatabase.getFarmerPayments(farmerId);
    double total = 0;
    for (final payment in payments) {
      total += payment.paidAmount;
    }
    return total;
  }

  Future<Map<String, dynamic>> _getFarmerRelatedData(int farmerId) async {
    final jobs = await appDatabase.getAllJobs(_userPhone);
    final farmerJobs = jobs.where((j) => j.farmerId == farmerId).toList();
    final payments = await appDatabase.getFarmerPayments(farmerId);
    return {'jobs': farmerJobs, 'payments': payments};
  }

  // ==================== ADD/EDIT FARMER DIALOG ====================
  void _showAddFarmerDialog({Farmer? farmer}) {
    final nameController = TextEditingController(text: farmer?.name ?? '');
    String initialPhone = farmer?.phone ?? '';
    String displayPhone = _formatPhoneForDisplay(initialPhone);
    final phoneController = TextEditingController(text: displayPhone);

    String initialWhatsApp = farmer?.whatsapp ?? '';
    String displayWhatsApp = initialWhatsApp; // Don't format, keep as is for links
    final whatsappController = TextEditingController(text: displayWhatsApp);

    final addressController = TextEditingController(text: farmer?.address ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final primary = const Color(0xFF2E7D32);

        return StatefulBuilder(
          builder: (context, setStateBottomSheet) {
            return Directionality(
              textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
              child: Container(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                  top: 20,
                  left: 20,
                  right: 20,
                ),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 50,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        farmer == null
                            ? _t('Add Farmer', 'کسان شامل کریں', 'Kisan Shamil Karein')
                            : _t('Edit Farmer', 'کسان تبدیل کریں', 'Kisan Tabdeel Karein'),
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // 1. NAME FIELD
                      TextField(
                        controller: nameController,
                        textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                        decoration: InputDecoration(
                          labelText: _t('Full Name', 'پورا نام', 'Pura Naam'),
                          labelStyle: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                          prefixIcon: isUrdu ? null : const Icon(Icons.person),
                          suffixIcon: isUrdu ? const Icon(Icons.person) : null,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: primary, width: 2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 2. PHONE FIELD with QR
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Directionality(
                              textDirection: TextDirection.ltr,
                              child: TextField(
                                controller: phoneController,
                                keyboardType: TextInputType.phone,
                                textAlign: TextAlign.left,
                                decoration: InputDecoration(
                                  labelText: _t('Phone Number', 'فون نمبر', 'Phone Number'),
                                  labelStyle: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                                  prefixIcon: const Icon(Icons.phone),
                                  prefixText: '+92 ',
                                  prefixStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                                  hintText: '3XX XXXXXXX',
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide(color: primary, width: 2),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // QR SCAN BUTTON
                          Container(
                            height: 56,
                            width: 56,
                            decoration: BoxDecoration(color: primary, borderRadius: BorderRadius.circular(14)),
                            child: IconButton(
                              onPressed: () async {
                                final result = await Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => const QRScannerScreen()),
                                );

                                if (result != null && result is Map<String, dynamic>) {
                                  if (result.containsKey('link') && result['link'] != null) {
                                    String link = result['link'].toString();
                                    setStateBottomSheet(() {
                                      whatsappController.text = link;
                                    });
                                    // Directly open the link
                                    _openWhatsAppLinkDirect(link);
                                    _showSnackBar(
                                        _t('Opening WhatsApp link...', 'واٹس ایپ لنک کھل رہا ہے...', 'WhatsApp link khul raha hai...'),
                                        Colors.green
                                    );
                                  } else if (result.containsKey('text')) {
                                    String scannedText = result['text'].toString();

                                    // Check if it contains WhatsApp link or number
                                    if (scannedText.contains('wa.me') ||
                                        scannedText.contains('whatsapp') ||
                                        RegExp(r'^[\d\s\+\(\)\-]{10,}$').hasMatch(scannedText)) {
                                      setStateBottomSheet(() {
                                        whatsappController.text = scannedText;
                                      });
                                      _openWhatsAppLinkDirect(scannedText);
                                      _showSnackBar(_t('Opening WhatsApp...', 'واٹس ایپ کھل رہا ہے...', 'WhatsApp khul raha hai...'), Colors.green);
                                    } else {
                                      setStateBottomSheet(() {
                                        nameController.text = scannedText;
                                      });
                                      _showSnackBar(_t('Text added to name field', 'نام میں متن شامل کر دیا گیا', 'Name mein text include kar diya gaya'), Colors.orange);
                                    }
                                  }
                                }
                              },
                              icon: const Icon(Icons.qr_code_scanner, color: Colors.white, size: 28),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // 3. WHATSAPP FIELD with Open Button
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: TextField(
                              controller: whatsappController,
                              keyboardType: TextInputType.text,
                              textAlign: TextAlign.left,
                              maxLines: 2,
                              decoration: InputDecoration(
                                labelText: _t('WhatsApp Link / Number', 'واٹس ایپ لنک / نمبر', 'WhatsApp Link / Number'),
                                labelStyle: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                                prefixIcon: const Icon(Icons.link, color: Colors.green),
                                hintText: _t('Paste WhatsApp link or number', 'واٹس ایپ لنک یا نمبر پیسٹ کریں', 'WhatsApp link ya number paste karein'),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide(color: Colors.green, width: 2),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          // Open WhatsApp Button
                          if (whatsappController.text.isNotEmpty)
                            Container(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  String linkOrNumber = whatsappController.text.trim();
                                  _openWhatsAppLinkDirect(linkOrNumber);
                                },
                                icon: const Icon(Icons.message, size: 18),
                                label: Text(
                                  _t('Open WhatsApp Link', 'واٹس ایپ لنک کھولیں', 'WhatsApp Link Kholain'),
                                  style: const TextStyle(fontSize: 14),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // 4. ADDRESS FIELD
                      TextField(
                        controller: addressController,
                        textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                        decoration: InputDecoration(
                          labelText: _t('Address/Village', 'پتہ/گاؤں', 'Pata/Gaon'),
                          labelStyle: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                          prefixIcon: isUrdu ? null : const Icon(Icons.location_on),
                          suffixIcon: isUrdu ? const Icon(Icons.location_on) : null,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(color: primary, width: 2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // SAVE BUTTON
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: () async {
                            if (nameController.text.trim().isEmpty) {
                              _showSnackBar(_t('Name is required', 'نام ضروری ہے', 'Naam zaroori hai'), Colors.red);
                              return;
                            }

                            String fullPhone = _getFullPhoneNumber(phoneController.text.trim());
                            String whatsAppValue = whatsappController.text.trim();

                            if (whatsAppValue.isEmpty) {
                              whatsAppValue = fullPhone;
                            }

                            if (farmer == null) {
                              await appDatabase.insertFarmer(
                                FarmersCompanion(
                                  userPhone: Value(_userPhone),
                                  name: Value(nameController.text.trim()),
                                  phone: Value(fullPhone),
                                  whatsapp: Value(whatsAppValue),
                                  address: Value(addressController.text.trim()),
                                ),
                              );
                            } else {
                              await appDatabase.updateFarmer(
                                FarmersCompanion(
                                  id: Value(farmer.id),
                                  userPhone: Value(_userPhone),
                                  name: Value(nameController.text.trim()),
                                  phone: Value(fullPhone),
                                  whatsapp: Value(whatsAppValue),
                                  address: Value(addressController.text.trim()),
                                  totalCredit: Value(farmer.totalCredit),
                                  totalDebit: Value(farmer.totalDebit),
                                ),
                              );
                            }
                            if (mounted) {
                              Navigator.pop(context);
                              _showSnackBar(_t('Farmer saved!', 'کسان محفوظ ہو گیا!', 'Kisan save ho gaya!'), Colors.green);
                              dataSyncNotifier.notifyDataChanged(screenName: 'FarmersScreen');
                              setState(() {});
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 0,
                          ),
                          child: Text(_t('Save', 'محفوظ کریں', 'Save Karein'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ==================== FARMER DETAILS SCREEN ====================
  void _showFarmerDetails(Farmer farmer, double totalDue, double totalPaid, double remaining) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = const Color(0xFF2E7D32);
    String displayPhone = _formatPhoneForDisplay(farmer.phone);
    String displayWhatsApp = farmer.whatsapp != null && farmer.whatsapp!.isNotEmpty
        ? farmer.whatsapp!
        : displayPhone;

    final jobs = await appDatabase.getAllJobs(_userPhone);
    final farmerJobs = jobs.where((j) => j.farmerId == farmer.id).toList();
    final payments = await appDatabase.getFarmerPayments(farmer.id);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Directionality(
          textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: Container(
            height: MediaQuery.of(context).size.height * 0.85,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 50, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
                const SizedBox(height: 20),

                // Profile Section
                Container(
                  width: 85, height: 85,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [primary, primary.withOpacity(0.7)]),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [BoxShadow(color: primary.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))],
                  ),
                  child: Center(
                    child: Text(
                      farmer.name.isNotEmpty ? farmer.name[0].toUpperCase() : '?',
                      style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Name with Copy
                GestureDetector(
                  onTap: () => _copyToClipboard(farmer.name, _t('Name copied', 'نام کاپی ہو گیا', 'Naam copy ho gaya')),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: primary.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            farmer.name,
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primary, fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(Icons.copy_rounded, size: 16, color: primary),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // WhatsApp Button - Direct Link Open
                GestureDetector(
                  onTap: () => _openWhatsAppLinkDirect(displayWhatsApp),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(color: Colors.green, width: 1),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.message, size: 20, color: Colors.green),
                        const SizedBox(width: 10),
                        Text(
                          _t('Open WhatsApp Link', 'واٹس ایپ لنک کھولیں', 'WhatsApp Link Kholain'),
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.green),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward, size: 16, color: Colors.green),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Phone Number (for WhatsApp chat)
                GestureDetector(
                  onTap: () => _openWhatsAppForCall(displayPhone),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.call, size: 14, color: Colors.blue),
                          const SizedBox(width: 6),
                          Text('+92 $displayPhone'),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () => _copyToClipboard('+92$displayPhone', _t('Phone copied', 'فون کاپی ہو گیا', 'Phone copy ho gaya')),
                            child: Icon(Icons.copy_rounded, size: 12, color: Colors.grey[500]),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                if (farmer.address.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () => _copyToClipboard(farmer.address, _t('Address copied', 'پتہ کاپی ہو گیا', 'Pata copy ho gaya')),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(16)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.copy_rounded, size: 14, color: Colors.grey[500]),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              farmer.address,
                              style: TextStyle(fontSize: 12, color: Colors.grey[600], fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 20),
                Divider(color: Colors.grey.withOpacity(0.2)),
                const SizedBox(height: 16),

                // Summary Cards
                Row(
                  children: [
                    Expanded(child: _buildSummaryCard(_t('Total Due', 'کل واجب', 'Total Due'), 'Rs ${totalDue.toStringAsFixed(0)}', const Color(0xFF2196F3), isDark)),
                    const SizedBox(width: 10),
                    Expanded(child: _buildSummaryCard(_t('Total Paid', 'کل ادائیگی', 'Total Paid'), 'Rs ${totalPaid.toStringAsFixed(0)}', const Color(0xFF4CAF50), isDark)),
                    const SizedBox(width: 10),
                    Expanded(child: _buildSummaryCard(_t('Remaining', 'باقی', 'Baqi'), 'Rs ${remaining.toStringAsFixed(0)}', remaining > 0 ? const Color(0xFFFF9800) : const Color(0xFF4CAF50), isDark)),
                  ],
                ),
                const SizedBox(height: 16),

                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (farmerJobs.isNotEmpty) ...[
                          Row(
                            children: [
                              Icon(Icons.agriculture_rounded, size: 16, color: primary),
                              const SizedBox(width: 8),
                              Text(_t('Jobs', 'کام', 'Kaam'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: isDark ? Colors.white : Colors.black87)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: farmerJobs.length > 3 ? 3 : farmerJobs.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 6),
                            itemBuilder: (context, index) {
                              final job = farmerJobs[index];
                              return Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(12)),
                                child: Row(
                                  children: [
                                    Container(width: 32, height: 32, decoration: BoxDecoration(color: primary.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: Icon(Icons.agriculture_rounded, color: primary, size: 16)),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(_getCropName(job.cropType), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13), overflow: TextOverflow.ellipsis),
                                          Text('Rs ${job.totalIncome.toStringAsFixed(0)}', style: const TextStyle(fontSize: 11, color: Colors.green), overflow: TextOverflow.ellipsis),
                                        ],
                                      ),
                                    ),
                                    if (farmerJobs.length > 3 && index == 2)
                                      Text('+${farmerJobs.length - 3} more', style: TextStyle(fontSize: 10, color: Colors.grey[500])),
                                  ],
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (payments.isNotEmpty) ...[
                          Row(
                            children: [
                              Icon(Icons.payment_rounded, size: 16, color: primary),
                              const SizedBox(width: 8),
                              Text(_t('Recent Payments', 'حالیہ ادائیگیاں', 'Haliya Adaiygiyan'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: isDark ? Colors.white : Colors.black87)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: payments.length > 3 ? 3 : payments.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 6),
                            itemBuilder: (context, index) {
                              final payment = payments[index];
                              return Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(12)),
                                child: Row(
                                  children: [
                                    Container(width: 32, height: 32, decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.payment_rounded, color: Colors.green, size: 16)),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text('Rs ${payment.paidAmount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.green), overflow: TextOverflow.ellipsis),
                                          Text(_formatDate(payment.paymentDate), style: TextStyle(fontSize: 10, color: Colors.grey[500]), overflow: TextOverflow.ellipsis),
                                        ],
                                      ),
                                    ),
                                    if (payments.length > 3 && index == 2)
                                      Text('+${payments.length - 3} more', style: TextStyle(fontSize: 10, color: Colors.grey[500])),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          _showAddFarmerDialog(farmer: farmer);
                        },
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(color: primary),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.edit_rounded, size: 18, color: primary),
                            const SizedBox(width: 8),
                            Text(_t('Edit', 'ترمیم', 'Edit'), style: TextStyle(color: primary)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.close_rounded, size: 18, color: Colors.white),
                            const SizedBox(width: 8),
                            Text(_t('Close', 'بند کریں', 'Close')),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  String _getCropName(String enName) {
    if (_selectedLang == 'ur') {
      switch (enName) {
        case 'Wheat': return 'گندم';
        case 'Rice': return 'چاول';
        case 'Cotton': return 'کپاس';
        case 'Sugarcane': return 'گنا';
        case 'Corn': return 'مکئی';
        case 'Sunflower': return 'سورج مکھی';
        default: return enName;
      }
    } else if (_selectedLang == 'roman') {
      switch (enName) {
        case 'Wheat': return 'Gandum';
        case 'Rice': return 'Chawal';
        case 'Cotton': return 'Kapaas';
        case 'Sugarcane': return 'Ganna';
        case 'Corn': return 'Makai';
        case 'Sunflower': return 'Sooraj Mukhi';
        default: return enName;
      }
    }
    return enName;
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  // ==================== DELETE FARMER WITH UNDO ====================
  void _deleteFarmer(Farmer farmer) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Directionality(
          textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: AlertDialog(
            backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                const SizedBox(width: 10),
                Text(_t('Delete Farmer', 'کسان حذف کریں', 'Kisan Hatao'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_t('Are you sure you want to delete this farmer?', 'کیا آپ واقعی اس کسان کو حذف کرنا چاہتے ہیں؟', 'Kya aap waqai is kisan ko delete karna chahte hain?'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded, size: 16, color: Colors.red),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _t('Warning: All jobs and payments will be deleted!', 'خبردار: تمام کام اور ادائیگیاں حذف ہو جائیں گی!', 'Warning: Tamam kaam aur adaiygaan delete ho jayengi!'),
                          style: const TextStyle(fontSize: 12, color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_t('Cancel', 'منسوخ', 'Cancel'))),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: Text(_t('Delete', 'حذف کریں', 'Delete')),
              ),
            ],
          ),
        );
      },
    );

    if (confirm == true) {
      try {
        _lastDeletedFarmer = farmer;
        final relatedData = await _getFarmerRelatedData(farmer.id);
        _lastDeletedJobs = relatedData['jobs'] as List<Job>?;
        _lastDeletedPayments = relatedData['payments'] as List<FarmerPayment>?;
        await appDatabase.deleteFarmer(farmer.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${_t('Farmer deleted', 'کسان حذف ہو گیا', 'Kisan delete ho gaya')}: ${farmer.name}'),
              backgroundColor: Colors.orange,
              duration: const Duration(seconds: 5),
              action: SnackBarAction(
                label: _t('UNDO', 'واپس', 'UNDO'),
                textColor: Colors.white,
                onPressed: () {
                  _undoFullDelete();
                },
              ),
            ),
          );
          _undoTimer?.cancel();
          _undoTimer = Timer(const Duration(seconds: 5), () {
            if (mounted) {
              _lastDeletedFarmer = null;
              _lastDeletedJobs = null;
              _lastDeletedPayments = null;
            }
          });
        }
      } catch (e) {
        if (mounted) _showSnackBar(_t('Error deleting farmer', 'کسان حذف کرنے میں خرابی', 'Error deleting farmer'), Colors.red);
      }
    }
  }

  void _undoFullDelete() async {
    if (_lastDeletedFarmer == null) return;
    try {
      final newFarmerId = await appDatabase.insertFarmer(
        FarmersCompanion(
          userPhone: Value(_userPhone),
          name: Value(_lastDeletedFarmer!.name),
          phone: Value(_lastDeletedFarmer!.phone),
          whatsapp: Value(_lastDeletedFarmer!.whatsapp ?? ''),
          address: Value(_lastDeletedFarmer!.address),
          totalCredit: Value(_lastDeletedFarmer!.totalCredit),
          totalDebit: Value(_lastDeletedFarmer!.totalDebit),
        ),
      );
      if (_lastDeletedJobs != null && _lastDeletedJobs!.isNotEmpty) {
        for (final job in _lastDeletedJobs!) {
          await appDatabase.insertJob(
            JobsCompanion(
              userPhone: Value(_userPhone),
              farmerId: Value(newFarmerId),
              cropType: Value(job.cropType),
              acres: Value(job.acres),
              ratePerAcre: Value(job.ratePerAcre),
              totalIncome: Value(job.totalIncome),
              fuelLiters: Value(job.fuelLiters),
              fuelPricePerLiter: Value(job.fuelPricePerLiter),
              fuelCost: Value(job.fuelCost),
              workerWages: Value(job.workerWages),
              partsCost: Value(job.partsCost),
              otherExpenses: Value(job.otherExpenses),
              totalExpense: Value(job.totalExpense),
              netProfit: Value(job.netProfit),
              status: Value(job.status),
              photoPath: Value(job.photoPath),
              notes: Value(job.notes),
              jobDate: Value(job.jobDate),
            ),
          );
        }
      }
      if (_lastDeletedPayments != null && _lastDeletedPayments!.isNotEmpty) {
        for (final payment in _lastDeletedPayments!) {
          await appDatabase.insertFarmerPayment(
            FarmerPaymentsCompanion(
              userPhone: Value(_userPhone),
              farmerId: Value(newFarmerId),
              totalAmount: Value(payment.totalAmount),
              paidAmount: Value(payment.paidAmount),
              remainingAmount: Value(payment.remainingAmount),
              note: Value(payment.note),
              paymentDate: Value(payment.paymentDate),
            ),
          );
        }
      }
      if (mounted) _showSnackBar(_t('Farmer restored!', 'کسان واپس آ گیا!', 'Kisan wapas aa gaya!'), Colors.green);
    } catch (e) {
      if (mounted) _showSnackBar(_t('Error restoring farmer', 'کسان واپس لانے میں خرابی', 'Error restoring farmer'), Colors.red);
    } finally {
      _lastDeletedFarmer = null;
      _lastDeletedJobs = null;
      _lastDeletedPayments = null;
      _undoTimer?.cancel();
    }
  }

  Future<void> _refreshData() async {
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = const Color(0xFF2E7D32);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF8F9FA),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        color: primary,
        child: Directionality(
          textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Container(
                  decoration: BoxDecoration(
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
                    textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                    decoration: InputDecoration(
                      hintText: _t('Search farmers...', 'کسان تلاش کریں...', 'Kisan talash karein...'),
                      hintStyle: TextStyle(color: Colors.grey[500]),
                      prefixIcon: isUrdu && _searchQuery.isNotEmpty
                          ? IconButton(icon: const Icon(Icons.clear_rounded), onPressed: () { _searchController.clear(); setState(() => _searchQuery = ''); })
                          : (isUrdu ? null : Icon(Icons.search_rounded, color: primary)),
                      suffixIcon: !isUrdu && _searchQuery.isNotEmpty
                          ? IconButton(icon: const Icon(Icons.clear_rounded), onPressed: () { _searchController.clear(); setState(() => _searchQuery = ''); })
                          : (isUrdu ? Icon(Icons.search_rounded, color: primary) : null),
                      filled: true,
                      fillColor: isDark ? const Color(0xFF2A2A2A) : Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: primary, width: 2)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _userPhone.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : StreamBuilder<List<Farmer>>(
                  stream: appDatabase.watchAllFarmers(_userPhone),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(child: Text('Error: ${snapshot.error}'));
                    }
                    var farmers = snapshot.data ?? [];
                    if (_searchQuery.isNotEmpty) {
                      farmers = farmers.where((f) => f.name.toLowerCase().contains(_searchQuery) || f.phone.toLowerCase().contains(_searchQuery)).toList();
                    }
                    if (farmers.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.people_outline_rounded, size: 80, color: Colors.grey.withOpacity(0.4)),
                            const SizedBox(height: 16),
                            Text(_t('No farmers added yet', 'ابھی کوئی کسان نہیں', 'Abhi koi kisan nahi'), style: TextStyle(fontSize: 16, color: Colors.grey[500], fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                          ],
                        ),
                      );
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: farmers.length,
                      itemBuilder: (context, index) {
                        final farmer = farmers[index];
                        return FutureBuilder<double>(
                          future: _getTotalDue(farmer.id),
                          builder: (context, dueSnap) {
                            return FutureBuilder<double>(
                              future: _getTotalPaid(farmer.id),
                              builder: (context, paidSnap) {
                                final totalDue = dueSnap.data ?? 0;
                                final totalPaid = paidSnap.data ?? 0;
                                final remaining = totalDue - totalPaid;
                                final paidPercentage = totalDue > 0 ? totalPaid / totalDue : 0.0;
                                final displayPhone = _formatPhoneForDisplay(farmer.phone);
                                String displayWhatsApp = farmer.whatsapp != null && farmer.whatsapp!.isNotEmpty
                                    ? farmer.whatsapp!
                                    : displayPhone;
                                final colors = [const Color(0xFF2E7D32), const Color(0xFF1976D2), const Color(0xFF7B1FA2), const Color(0xFFF57C00), const Color(0xFFD32F2F)];
                                final cardColor = colors[index % colors.length];

                                return Dismissible(
                                  key: Key(farmer.id.toString()),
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
                                        Text(_t('Delete', 'حذف', 'Delete'), style: const TextStyle(color: Colors.white, fontSize: 12))
                                      ],
                                    ),
                                  ),
                                  confirmDismiss: (direction) async {
                                    _deleteFarmer(farmer);
                                    return false;
                                  },
                                  child: Card(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                    elevation: 2,
                                    child: InkWell(
                                      onTap: () => _showFarmerDetails(farmer, totalDue, totalPaid, remaining),
                                      borderRadius: BorderRadius.circular(20),
                                      child: Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(20),
                                          gradient: LinearGradient(colors: isDark ? [const Color(0xFF1E1E1E), const Color(0xFF2A2A2A)] : [Colors.white, const Color(0xFFF8F9FA)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Container(
                                                  width: 55, height: 55,
                                                  decoration: BoxDecoration(gradient: LinearGradient(colors: [cardColor, cardColor.withOpacity(0.7)]), shape: BoxShape.circle),
                                                  child: Center(child: Text(farmer.name.isNotEmpty ? farmer.name[0].toUpperCase() : '?', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white))),
                                                ),
                                                const SizedBox(width: 14),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(farmer.name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: isDark ? Colors.white : const Color(0xFF1A1A1A), fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null), overflow: TextOverflow.ellipsis),
                                                      const SizedBox(height: 4),
                                                      // WhatsApp Link Button
                                                      GestureDetector(
                                                        onTap: () => _openWhatsAppLinkDirect(displayWhatsApp),
                                                        child: Container(
                                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                          decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                                                          child: Row(
                                                            mainAxisSize: MainAxisSize.min,
                                                            children: [
                                                              const Icon(Icons.link, size: 14, color: Colors.green),
                                                              const SizedBox(width: 6),
                                                              Text(_t('Open Link', 'لنک کھولیں', 'Link Kholain'), style: TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.w500)),
                                                            ],
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(height: 4),
                                                      // Phone Number Call Button
                                                      GestureDetector(
                                                        onTap: () => _openWhatsAppForCall(displayPhone),
                                                        child: Container(
                                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                          decoration: BoxDecoration(color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF0F0F0), borderRadius: BorderRadius.circular(8)),
                                                          child: Row(
                                                            mainAxisSize: MainAxisSize.min,
                                                            children: [
                                                              const Icon(Icons.call, size: 10, color: Colors.blue),
                                                              const SizedBox(width: 4),
                                                              Text('+92 $displayPhone', style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                                                            ],
                                                          ),
                                                        ),
                                                      ),
                                                      if (farmer.address.isNotEmpty) ...[
                                                        const SizedBox(height: 2),
                                                        GestureDetector(
                                                          onTap: () => _copyToClipboard(farmer.address, _t('Address copied', 'پتہ کاپی ہو گیا', 'Pata copy ho gaya')),
                                                          child: Row(
                                                            children: [
                                                              Icon(Icons.location_on, size: 10, color: Colors.grey[500]),
                                                              const SizedBox(width: 2),
                                                              Expanded(child: Text(farmer.address, style: TextStyle(fontSize: 10, color: Colors.grey[500]), overflow: TextOverflow.ellipsis)),
                                                            ],
                                                          ),
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                ),
                                                IconButton(
                                                  onPressed: () => _showAddFarmerDialog(farmer: farmer),
                                                  icon: Icon(Icons.edit_rounded, color: cardColor, size: 20),
                                                  padding: EdgeInsets.zero,
                                                  constraints: const BoxConstraints(),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 14),
                                            ClipRRect(
                                              borderRadius: BorderRadius.circular(8),
                                              child: LinearProgressIndicator(
                                                value: paidPercentage.clamp(0.0, 1.0),
                                                backgroundColor: Colors.grey.withOpacity(0.2),
                                                valueColor: AlwaysStoppedAnimation(primary),
                                                minHeight: 6,
                                              ),
                                            ),
                                            const SizedBox(height: 12),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 8,
                                              children: [
                                                _buildInfoChip(Icons.currency_rupee_rounded, _t('Due', 'کل', 'Due'), 'Rs ${totalDue.toStringAsFixed(0)}', isDark, color: Colors.blue),
                                                _buildInfoChip(Icons.check_circle_rounded, _t('Paid', 'ادا', 'Paid'), 'Rs ${totalPaid.toStringAsFixed(0)}', isDark, color: Colors.green),
                                                _buildInfoChip(Icons.history_rounded, _t('Remaining', 'باقی', 'Baqi'), 'Rs ${remaining.toStringAsFixed(0)}', isDark, color: remaining > 0 ? Colors.orange : Colors.green),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: ScaleTransition(
        scale: _fabAnim,
        child: FloatingActionButton.extended(
          onPressed: () => _showAddFarmerDialog(),
          backgroundColor: primary,
          foregroundColor: Colors.white,
          icon: isUrdu ? null : const Icon(Icons.person_add_rounded),
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isUrdu) const Icon(Icons.person_add_rounded),
              if (isUrdu) const SizedBox(width: 4),
              Text(_t('Add Farmer', 'کسان شامل کریں', 'Kisan Shamil Karein'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(String title, String value, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: isDark ? [const Color(0xFF1E1E1E), const Color(0xFF2A2A2A)] : [Colors.white, const Color(0xFFF8F9FA)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
        boxShadow: [BoxShadow(color: color.withOpacity(0.1), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Text(title, style: TextStyle(fontSize: 10, color: Colors.grey[500]), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color), overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, maxLines: 1),
        ],
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label, String value, bool isDark, {Color? color}) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 120),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: isDark ? [const Color(0xFF2A2A2A), const Color(0xFF1E1E1E)] : [const Color(0xFFF0F0F0), const Color(0xFFF8F9FA)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: (color ?? Colors.grey).withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color ?? Colors.grey[600]),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 9, color: Colors.grey[500]), overflow: TextOverflow.ellipsis),
          const SizedBox(width: 4),
          Flexible(
            child: Text(value, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color ?? (isDark ? Colors.white : Colors.grey[800])), overflow: TextOverflow.ellipsis, maxLines: 1),
          ),
        ],
      ),
    );
  }
}