import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:drift/drift.dart' show Value;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../db/database.dart';
import '../../utils/language_manager.dart';
import '../../utils/farmer_balance_helper.dart';
import '../../utils/format_helper.dart';
import '../../utils/data_sync_notifier.dart';
import '../../main.dart';
import '../../db/database_instance.dart';

class FarmerPaymentsScreen extends StatefulWidget {
  const FarmerPaymentsScreen({super.key});

  @override
  State<FarmerPaymentsScreen> createState() => _FarmerPaymentsScreenState();
}

class _FarmerPaymentsScreenState extends State<FarmerPaymentsScreen>
    with TickerProviderStateMixin {
  String _selectedLang = 'en';
  String _userPhone = '';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadLanguage();
    _loadUserPhone();
    languageNotifier.addListener(_onLanguageChange);
  }

  void _onLanguageChange() {
    if (mounted) setState(() => _selectedLang = languageNotifier.value);
  }

  Future<void> _loadUserPhone() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => _userPhone = prefs.getString('phone') ?? '');
  }

  Future<void> _loadLanguage() async {
    final lang = await LanguageManager.getSavedLanguage();
    if (mounted) setState(() => _selectedLang = lang);
  }

  String _t(String en, String ur, String roman) {
    if (_selectedLang == 'ur') return ur;
    if (_selectedLang == 'roman') return roman;
    return en;
  }

  bool get isUrdu => _selectedLang == 'ur';
  bool get isRoman => _selectedLang == 'roman';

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

  String _formatPhoneForDisplay(String phone) {
    String cleaned = phone.replaceAll(RegExp(r'^\+?92'), '');
    return cleaned.isEmpty ? phone : cleaned;
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  String _formatDateTime(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    languageNotifier.removeListener(_onLanguageChange);
    super.dispose();
  }

  Future<List<Job>> _getFarmerJobs(int farmerId) async {
    final jobs = await appDatabase.getAllJobs(_userPhone);
    return jobs.where((j) => j.farmerId == farmerId).toList();
  }

  Future<Map<String, double>> _getFarmerSummary(int farmerId) async {
    final jobs = await _getFarmerJobs(farmerId);
    final payments = await _getFarmerPayments(farmerId);
    return FarmerBalanceHelper.calculate(jobs: jobs, payments: payments).toMap();
  }

  Future<List<FarmerPayment>> _getFarmerPayments(int farmerId) async {
    return await appDatabase.getFarmerPayments(farmerId);
  }

  Future<void> _refreshData() async {
    if (_userPhone.isNotEmpty) {
      await FarmerBalanceHelper.syncOperatorLedger(_userPhone);
    }
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) setState(() {});
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _navigateToFarmerDetails(Farmer farmer, Map<String, double> summary, List<Job> jobs, List<FarmerPayment> payments) {
    if (!mounted) return;
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => FarmerPaymentDetailScreen(
          farmer: farmer,
          summary: summary,
          jobs: jobs,
          payments: payments,
          userPhone: _userPhone,
          selectedLang: _selectedLang,
          onRefresh: _refreshData,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(0.3, 0);
          const end = Offset.zero;
          const curve = Curves.easeInOutCubic;
          var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
          var offsetAnimation = animation.drive(tween);
          return SlideTransition(position: offsetAnimation, child: child);
        },
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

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
            _t('Payments', 'ادائیگیاں', 'Payments'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
          ),
          centerTitle: true,
          backgroundColor: primary,
          foregroundColor: Colors.white,
        ),
        body: _userPhone.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
          onRefresh: _refreshData,
          color: primary,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Container(
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: TextField(
                    onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
                    textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                    decoration: InputDecoration(
                      hintText: _t('Search farmers...', 'کسان تلاش کریں...', 'Kisan talash karein...'),
                      hintStyle: TextStyle(color: Colors.grey[500]),
                      prefixIcon: isUrdu ? null : Icon(Icons.search_rounded, color: primary),
                      suffixIcon: isUrdu
                          ? Icon(Icons.search_rounded, color: primary)
                          : (_searchQuery.isNotEmpty
                          ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () => setState(() => _searchQuery = '')
                      )
                          : null),
                      filled: true,
                      fillColor: isDark ? const Color(0xFF2A2A2A) : Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: primary, width: 2),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: StreamBuilder<List<Farmer>>(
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
                      farmers = farmers.where((f) =>
                      f.name.toLowerCase().contains(_searchQuery) ||
                          f.phone.toLowerCase().contains(_searchQuery)).toList();
                    }
                    if (farmers.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.people_outline_rounded, size: 80, color: Colors.grey.withOpacity(0.4)),
                            const SizedBox(height: 16),
                            Text(
                              _t('No farmers added yet', 'ابھی کوئی کسان نہیں', 'Abhi koi kisan nahi'),
                              style: TextStyle(fontSize: 16, color: Colors.grey[500]),
                            ),
                          ],
                        ),
                      );
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: farmers.length,
                      itemBuilder: (context, index) {
                        final farmer = farmers[index];
                        return FutureBuilder<Map<String, double>>(
                          future: _getFarmerSummary(farmer.id),
                          builder: (context, summarySnap) {
                            if (summarySnap.connectionState == ConnectionState.waiting) {
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Center(child: CircularProgressIndicator()),
                              );
                            }
                            final summary = summarySnap.data ?? {'totalDue': 0, 'totalPaid': 0, 'remaining': 0};
                            final totalDue = summary['totalDue'] ?? 0;
                            final totalPaid = summary['totalPaid'] ?? 0;
                            final remaining = summary['remaining'] ?? 0;
                            final paidPercentage = totalDue > 0 ? totalPaid / totalDue : 0.0;
                            final colors = [const Color(0xFF2E7D32), const Color(0xFF1976D2), const Color(0xFF7B1FA2), const Color(0xFFF57C00), const Color(0xFFD32F2F)];
                            final cardColor = colors[index % colors.length];
                            final displayPhone = _formatPhoneForDisplay(farmer.phone);

                            return GestureDetector(
                              onTap: () async {
                                final jobs = await _getFarmerJobs(farmer.id);
                                final payments = await _getFarmerPayments(farmer.id);
                                _navigateToFarmerDetails(farmer, summary, jobs, payments);
                              },
                              child: Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                elevation: 2,
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20),
                                    gradient: LinearGradient(
                                      colors: isDark
                                          ? [const Color(0xFF1E1E1E), const Color(0xFF2A2A2A)]
                                          : [Colors.white, const Color(0xFFF8F9FA)],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 55,
                                            height: 55,
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [cardColor, cardColor.withOpacity(0.7)],
                                              ),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Center(
                                              child: Text(
                                                farmer.name.isNotEmpty ? farmer.name[0].toUpperCase() : '?',
                                                style: const TextStyle(
                                                  fontSize: 22,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: isUrdu ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  farmer.name,
                                                  style: TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w700,
                                                    color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                                                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                                  ),
                                                  overflow: TextOverflow.ellipsis,
                                                  textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                                                ),
                                                const SizedBox(height: 4),
                                                Directionality(
                                                  textDirection: TextDirection.ltr,
                                                  child: Row(
                                                    children: [
                                                      Icon(Icons.phone, size: 12, color: Colors.grey[500]),
                                                      const SizedBox(width: 4),
                                                      Flexible(
                                                        child: Text(
                                                          '+92 $displayPhone',
                                                          style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                                                          overflow: TextOverflow.ellipsis,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                if (farmer.address.isNotEmpty) ...[
                                                  const SizedBox(height: 2),
                                                  Row(
                                                    children: [
                                                      Icon(Icons.location_on, size: 12, color: Colors.grey[500]),
                                                      const SizedBox(width: 4),
                                                      Expanded(
                                                        child: Text(
                                                          farmer.address,
                                                          style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                                          overflow: TextOverflow.ellipsis,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                          Container(
                                            width: 70,
                                            height: 38,
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(12),
                                              gradient: remaining > 0
                                                  ? LinearGradient(
                                                colors: [primary, primary.withOpacity(0.8)],
                                              )
                                                  : null,
                                              color: remaining <= 0 ? Colors.grey : null,
                                            ),
                                            child: Material(
                                              color: Colors.transparent,
                                              child: InkWell(
                                                onTap: remaining > 0 ? () => _showAddPaymentDialog(farmer, remaining) : null,
                                                borderRadius: BorderRadius.circular(12),
                                                child: Center(
                                                  child: Text(
                                                    _t('Pay', 'ادا', 'Pay'),
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      fontWeight: FontWeight.w600,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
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
                                          _buildChip(Icons.currency_rupee_rounded, _t('Due', 'کل', 'Due'), FormatHelper.rupees(totalDue), isDark, color: Colors.blue),
                                          _buildChip(Icons.check_circle, _t('Paid', 'ادا', 'Paid'), FormatHelper.rupees(totalPaid), isDark, color: Colors.green),
                                          _buildChip(Icons.history, _t('Remaining', 'باقی', 'Baqi'), FormatHelper.rupees(remaining), isDark,
                                              color: remaining > 0 ? Colors.orange : Colors.green),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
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
    );
  }

  void _showAddPaymentDialog(Farmer farmer, double remaining) {
    final amountController = TextEditingController();
    final noteController = TextEditingController();
    final displayPhone = _formatPhoneForDisplay(farmer.phone);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = const Color(0xFF2E7D32);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final amount = double.tryParse(amountController.text) ?? 0;
            final isValid = amount > 0 && amount <= remaining;

            return Directionality(
              textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
              child: Container(
                padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, top: 20, left: 20, right: 20),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 50, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
                    const SizedBox(height: 20),
                    Text(
                      _t('Add Payment', 'ادائیگی شامل کریں', 'Adaiygi Shamil Karein'),
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1A1A1A)),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [primary.withOpacity(0.1), primary.withOpacity(0.05)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 55, height: 55,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: [primary, primary.withOpacity(0.7)]),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                farmer.name.isNotEmpty ? farmer.name[0].toUpperCase() : '?',
                                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: isUrdu ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                              children: [
                                Text(
                                  farmer.name,
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: isDark ? Colors.white : Colors.black),
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                                ),
                                const SizedBox(height: 4),
                                Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: Text('+92 $displayPhone', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: remaining > 0 ? Colors.orange.withOpacity(0.1) : Colors.green.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: remaining > 0 ? Colors.orange.withOpacity(0.3) : Colors.green.withOpacity(0.3)),
                            ),
                            child: Column(
                              children: [
                                Text(_t('Due', 'باقی', 'Baqi'), style: TextStyle(fontSize: 10, color: Colors.grey[500])),
                                Text(
                                  'Rs ${remaining.toStringAsFixed(0)}',
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: remaining > 0 ? Colors.orange : Colors.green),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                      decoration: InputDecoration(
                        labelText: _t('Amount (Rs)', 'رقم', 'Raqam'),
                        prefixIcon: isUrdu ? null : const Icon(Icons.currency_rupee_rounded),
                        suffixIcon: isUrdu ? const Icon(Icons.currency_rupee_rounded) : null,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: primary, width: 2),
                        ),
                      ),
                      onChanged: (_) => setModalState(() {}),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: noteController,
                      textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                      decoration: InputDecoration(
                        labelText: _t('Note (Optional)', 'نوٹ (اختیاری)', 'Note'),
                        hintText: _t('e.g., Harvest payment', 'مثلاً: کٹائی کی ادائیگی', 'Maslan: Katai ki adaiygi'),
                        prefixIcon: isUrdu ? null : const Icon(Icons.note_rounded),
                        suffixIcon: isUrdu ? const Icon(Icons.note_rounded) : null,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: primary, width: 2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: isValid ? () async {
                          final newTotalCredit = farmer.totalCredit + amount;
                          await appDatabase.updateFarmer(
                            FarmersCompanion(
                              id: Value(farmer.id),
                              userPhone: Value(_userPhone),
                              name: Value(farmer.name),
                              phone: Value(farmer.phone),
                              address: Value(farmer.address),
                              cnic: Value(farmer.cnic),
                              totalCredit: Value(newTotalCredit),
                              totalDebit: Value(farmer.totalDebit),
                            ),
                          );
                          await appDatabase.insertFarmerPayment(
                            FarmerPaymentsCompanion(
                              userPhone: Value(_userPhone),
                              farmerId: Value(farmer.id),
                              totalAmount: Value(remaining),
                              paidAmount: Value(amount),
                              remainingAmount: Value(remaining - amount),
                              note: Value(noteController.text),
                            ),
                          );
                          if (mounted) {
                            Navigator.pop(context);
                            _showSnackBar('✅ Rs ${amount.toStringAsFixed(0)} received from ${farmer.name}');
                            dataSyncNotifier.notifyDataChanged(screenName: 'FarmerPaymentsScreen');
                            _refreshData();
                          }
                        } : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        child: Text(
                          _t('Save Payment', 'ادائیگی محفوظ کریں', 'Adaiygi Save Karein'),
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildChip(IconData icon, String label, String value, bool isDark, {Color? color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF2A2A2A), const Color(0xFF1E1E1E)]
              : [const Color(0xFFF0F0F0), const Color(0xFFF8F9FA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: (color ?? Colors.grey).withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color ?? Colors.grey[600]),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 10, color: Colors.grey[500])),
          const SizedBox(width: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color ?? (isDark ? Colors.white : Colors.grey[800]),
            ),
          ),
        ],
      ),
    );
  }
}

// ========== FARMER PAYMENT DETAIL SCREEN ==========
class FarmerPaymentDetailScreen extends StatefulWidget {
  final Farmer farmer;
  final Map<String, double> summary;
  final List<Job> jobs;
  final List<FarmerPayment> payments;
  final String userPhone;
  final String selectedLang;
  final VoidCallback onRefresh;

  const FarmerPaymentDetailScreen({
    super.key,
    required this.farmer,
    required this.summary,
    required this.jobs,
    required this.payments,
    required this.userPhone,
    required this.selectedLang,
    required this.onRefresh,
  });

  @override
  State<FarmerPaymentDetailScreen> createState() => _FarmerPaymentDetailScreenState();
}

class _FarmerPaymentDetailScreenState extends State<FarmerPaymentDetailScreen> {
  late String _selectedLang;
  late String _userPhone;

  FarmerPayment? _lastDeletedPayment;
  Timer? _undoTimer;
  int? _lastDeletedIndex;

  @override
  void initState() {
    super.initState();
    _selectedLang = widget.selectedLang;
    _userPhone = widget.userPhone;
    languageNotifier.addListener(_onLanguageChange);
  }

  void _onLanguageChange() {
    if (mounted) setState(() => _selectedLang = languageNotifier.value);
  }

  @override
  void dispose() {
    languageNotifier.removeListener(_onLanguageChange);
    _undoTimer?.cancel();
    super.dispose();
  }

  String _t(String en, String ur, String roman) {
    if (_selectedLang == 'ur') return ur;
    if (_selectedLang == 'roman') return roman;
    return en;
  }

  bool get isUrdu => _selectedLang == 'ur';
  bool get isRoman => _selectedLang == 'roman';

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

  String _formatDateTime(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _formatPhoneForDisplay(String phone) {
    String cleaned = phone.replaceAll(RegExp(r'^\+?92'), '');
    return cleaned.isEmpty ? phone : cleaned;
  }

  Future<void> _generatePdfReport() async {
    final pdf = pw.Document();
    final displayPhone = _formatPhoneForDisplay(widget.farmer.phone);

    pdf.addPage(
      pw.MultiPage(
        build: (context) => [
          pw.Text('Payment Report - ${widget.farmer.name}', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 10),
          pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
            pw.Text('Phone: +92 $displayPhone'),
            pw.Text('Date: ${_formatDate(DateTime.now())}'),
          ]),
          if (widget.farmer.address.isNotEmpty) pw.Text('Address: ${widget.farmer.address}'),
          pw.SizedBox(height: 10),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(border: pw.Border.all(), borderRadius: pw.BorderRadius.circular(5)),
            child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
              pw.Text('Total Due: Rs ${widget.summary['totalDue']?.toStringAsFixed(0) ?? '0'}'),
              pw.Text('Total Paid: Rs ${widget.summary['totalPaid']?.toStringAsFixed(0) ?? '0'}'),
              pw.Text('Remaining: Rs ${widget.summary['remaining']?.toStringAsFixed(0) ?? '0'}'),
            ]),
          ),
          pw.SizedBox(height: 20),
          pw.Text('Jobs Information', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 10),
          if (widget.jobs.isNotEmpty)
            pw.Table(
              border: pw.TableBorder.all(),
              children: [
                pw.TableRow(children: [pw.Text('Crop'), pw.Text('Start Date'), pw.Text('End Date'), pw.Text('Income (Rs)')]),
                ...widget.jobs.map((job) => pw.TableRow(children: [
                  pw.Text(_getCropName(job.cropType)),
                  pw.Text(job.jobStartDate != null ? _formatDate(job.jobStartDate!) : '-'),
                  pw.Text(job.jobEndDate != null ? _formatDate(job.jobEndDate!) : '-'),
                  pw.Text(job.totalIncome.toStringAsFixed(0)),
                ])),
              ],
            )
          else
            pw.Text('No jobs recorded'),
          pw.SizedBox(height: 20),
          pw.Text('Payment History', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 10),
          if (widget.payments.isNotEmpty)
            pw.Table(
              border: pw.TableBorder.all(),
              children: [
                pw.TableRow(children: [pw.Text('Date'), pw.Text('Amount (Rs)'), pw.Text('Note')]),
                ...widget.payments.map((payment) => pw.TableRow(children: [
                  pw.Text(_formatDateTime(payment.paymentDate)),
                  pw.Text(payment.paidAmount.toStringAsFixed(0)),
                  pw.Text(payment.note.isNotEmpty ? payment.note : '-'),
                ])),
              ],
            )
          else
            pw.Text('No payments recorded'),
          pw.SizedBox(height: 20),
          pw.Text('Report generated on ${DateTime.now().toLocal()}', style: pw.TextStyle(fontSize: 10)),
        ],
      ),
    );
    await Printing.sharePdf(bytes: await pdf.save(), filename: 'payment_report_${widget.farmer.name}.pdf');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PDF Report shared!'), backgroundColor: Colors.green),
      );
    }
  }

  Future<void> _addPayment(double remaining) async {
    final amountController = TextEditingController();
    final noteController = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = const Color(0xFF2E7D32);

    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(
            _t('Add Payment', 'ادائیگی شامل کریں', 'Adaiygi Shamil Karein'),
            textAlign: isUrdu ? TextAlign.right : TextAlign.left,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_t('Remaining', 'باقی', 'Baqi'), style: const TextStyle(fontSize: 13)),
                    Text(
                      'Rs ${remaining.toStringAsFixed(0)}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.orange),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                decoration: InputDecoration(
                  labelText: _t('Amount (Rs)', 'رقم', 'Raqam'),
                  prefixIcon: isUrdu ? null : const Icon(Icons.currency_rupee_rounded),
                  suffixIcon: isUrdu ? const Icon(Icons.currency_rupee_rounded) : null,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteController,
                textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                decoration: InputDecoration(
                  labelText: _t('Note (Optional)', 'نوٹ (اختیاری)', 'Note'),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(_t('Cancel', 'منسوخ', 'Cancel'), textAlign: isUrdu ? TextAlign.right : TextAlign.left),
            ),
            ElevatedButton(
              onPressed: () async {
                final amount = double.tryParse(amountController.text) ?? 0;
                if (amount <= 0 || amount > remaining) return;

                final newTotalCredit = widget.farmer.totalCredit + amount;
                await appDatabase.updateFarmer(
                  FarmersCompanion(
                    id: Value(widget.farmer.id),
                    userPhone: Value(_userPhone),
                    name: Value(widget.farmer.name),
                    phone: Value(widget.farmer.phone),
                    address: Value(widget.farmer.address),
                    totalCredit: Value(newTotalCredit),
                    totalDebit: Value(widget.farmer.totalDebit),
                  ),
                );
                await appDatabase.insertFarmerPayment(
                  FarmerPaymentsCompanion(
                    userPhone: Value(_userPhone),
                    farmerId: Value(widget.farmer.id),
                    totalAmount: Value(remaining),
                    paidAmount: Value(amount),
                    remainingAmount: Value(remaining - amount),
                    note: Value(noteController.text),
                  ),
                );
                if (mounted) {
                  Navigator.pop(context);
                  dataSyncNotifier.notifyDataChanged(screenName: 'FarmerPaymentDetailScreen');
                  widget.onRefresh();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('✅ Rs ${amount.toStringAsFixed(0)} received from ${widget.farmer.name}'),
                      backgroundColor: Colors.green,
                    ),
                  );
                  setState(() {});
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(_t('Pay', 'ادا کریں', 'Pay'), textAlign: isUrdu ? TextAlign.right : TextAlign.left),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editPayment(FarmerPayment payment, int index) async {
    final amountController = TextEditingController(text: payment.paidAmount.toString());
    final noteController = TextEditingController(text: payment.note);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = const Color(0xFF2E7D32);
    final remaining = widget.summary['remaining'] ?? 0;
    final originalAmount = payment.paidAmount;

    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(
            _t('Edit Payment', 'ادائیگی میں ترمیم کریں', 'Adaiygi mein tarmeem karein'),
            textAlign: isUrdu ? TextAlign.right : TextAlign.left,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_t('Current Amount', 'موجودہ رقم', 'Mojuda raqam'), style: const TextStyle(fontSize: 13)),
                    Text(
                      'Rs ${originalAmount.toStringAsFixed(0)}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.orange),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                decoration: InputDecoration(
                  labelText: _t('New Amount (Rs)', 'نیا رقم', 'Naya raqam'),
                  prefixIcon: isUrdu ? null : const Icon(Icons.currency_rupee_rounded),
                  suffixIcon: isUrdu ? const Icon(Icons.currency_rupee_rounded) : null,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteController,
                textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                decoration: InputDecoration(
                  labelText: _t('Note (Optional)', 'نوٹ (اختیاری)', 'Note'),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(_t('Cancel', 'منسوخ', 'Cancel'), textAlign: isUrdu ? TextAlign.right : TextAlign.left),
            ),
            ElevatedButton(
              onPressed: () async {
                final newAmount = double.tryParse(amountController.text) ?? 0;
                if (newAmount <= 0) return;

                final amountDifference = newAmount - originalAmount;
                final newTotalCredit = widget.farmer.totalCredit + amountDifference;
                await appDatabase.updateFarmer(
                  FarmersCompanion(
                    id: Value(widget.farmer.id),
                    userPhone: Value(_userPhone),
                    name: Value(widget.farmer.name),
                    phone: Value(widget.farmer.phone),
                    address: Value(widget.farmer.address),
                    totalCredit: Value(newTotalCredit),
                    totalDebit: Value(widget.farmer.totalDebit),
                  ),
                );

                await appDatabase.updateFarmerPayment(
                  FarmerPaymentsCompanion(
                    id: Value(payment.id),
                    userPhone: Value(_userPhone),
                    farmerId: Value(widget.farmer.id),
                    totalAmount: Value(payment.totalAmount),
                    paidAmount: Value(newAmount),
                    remainingAmount: Value(payment.totalAmount - newAmount),
                    note: Value(noteController.text),
                    paymentDate: Value(payment.paymentDate),
                  ),
                );

                if (mounted) {
                  Navigator.pop(context);
                  dataSyncNotifier.notifyDataChanged(screenName: 'FarmerPaymentDetailScreen');
                  widget.onRefresh();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('✏️ Payment updated from Rs ${originalAmount.toStringAsFixed(0)} to Rs ${newAmount.toStringAsFixed(0)}'),
                      backgroundColor: Colors.blue,
                    ),
                  );
                  setState(() {});
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(_t('Update', 'اپ ڈیٹ', 'Update'), textAlign: isUrdu ? TextAlign.right : TextAlign.left),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deletePayment(FarmerPayment payment, int index) async {
    _lastDeletedPayment = payment;
    _lastDeletedIndex = index;

    final updatedPayments = List<FarmerPayment>.from(widget.payments);
    updatedPayments.removeAt(index);

    setState(() {
      widget.payments.clear();
      widget.payments.addAll(updatedPayments);
    });

    final newTotalCredit = widget.farmer.totalCredit - payment.paidAmount;
    await appDatabase.updateFarmer(
      FarmersCompanion(
        id: Value(widget.farmer.id),
        userPhone: Value(_userPhone),
        name: Value(widget.farmer.name),
        phone: Value(widget.farmer.phone),
        address: Value(widget.farmer.address),
        totalCredit: Value(newTotalCredit),
        totalDebit: Value(widget.farmer.totalDebit),
      ),
    );

    await appDatabase.deleteFarmerPayment(payment.id);

    _undoTimer?.cancel();
    _undoTimer = Timer(const Duration(seconds: 5), () {
      _lastDeletedPayment = null;
      _lastDeletedIndex = null;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _t('Payment deleted', 'ادائیگی حذف کر دی گئی', 'Payment delete kar di gayi'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: _t('UNDO', 'واپس', 'UNDO'),
            textColor: Colors.white,
            onPressed: () => _undoDelete(),
          ),
        ),
      );
    }

    widget.onRefresh();
    dataSyncNotifier.notifyDataChanged(screenName: 'FarmerPaymentDetailScreen');
  }

  Future<void> _undoDelete() async {
    if (_lastDeletedPayment != null) {
      _undoTimer?.cancel();

      await appDatabase.insertFarmerPayment(
        FarmerPaymentsCompanion(
          userPhone: Value(_userPhone),
          farmerId: Value(widget.farmer.id),
          totalAmount: Value(_lastDeletedPayment!.totalAmount),
          paidAmount: Value(_lastDeletedPayment!.paidAmount),
          remainingAmount: Value(_lastDeletedPayment!.remainingAmount),
          note: Value(_lastDeletedPayment!.note),
          paymentDate: Value(_lastDeletedPayment!.paymentDate),
        ),
      );

      final newTotalCredit = widget.farmer.totalCredit + _lastDeletedPayment!.paidAmount;
      await appDatabase.updateFarmer(
        FarmersCompanion(
          id: Value(widget.farmer.id),
          userPhone: Value(_userPhone),
          name: Value(widget.farmer.name),
          phone: Value(widget.farmer.phone),
          address: Value(widget.farmer.address),
          totalCredit: Value(newTotalCredit),
          totalDebit: Value(widget.farmer.totalDebit),
        ),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _t('Payment restored', 'ادائیگی بحال کر دی گئی', 'Payment bahaal kar di gayi'),
              style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }

      _lastDeletedPayment = null;
      _lastDeletedIndex = null;
      widget.onRefresh();
      dataSyncNotifier.notifyDataChanged(screenName: 'FarmerPaymentDetailScreen');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = const Color(0xFF2E7D32);
    final displayPhone = _formatPhoneForDisplay(widget.farmer.phone);
    final remaining = widget.summary['remaining'] ?? 0;
    final totalPaid = widget.summary['totalPaid'] ?? 0;
    final totalDue = widget.summary['totalDue'] ?? 0;

    final monthlyData = List.generate(12, (i) => 0.0);
    for (final payment in widget.payments) {
      final monthIndex = payment.paymentDate.month - 1;
      monthlyData[monthIndex] += payment.paidAmount;
    }
    final maxValue = monthlyData.isEmpty ? 1000 : monthlyData.reduce((a, b) => a > b ? a : b);

    return Directionality(
      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF8F9FA),
        appBar: AppBar(
          title: Text(
            widget.farmer.name,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
            overflow: TextOverflow.ellipsis,
          ),
          centerTitle: true,
          elevation: 0,
          backgroundColor: primary,
          foregroundColor: Colors.white,
          actions: [
            // PDF Icon - Small size
            Container(
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(8),
              ),
              child: IconButton(
                icon: const Icon(Icons.picture_as_pdf, color: Colors.white, size: 20),
                onPressed: _generatePdfReport,
                padding: const EdgeInsets.all(8),
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
              ),
            ),
            if (remaining > 0)
              IconButton(
                icon: const Icon(Icons.add, size: 22),
                onPressed: () => _addPayment(remaining),
              ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: () async {
            widget.onRefresh();
            await Future.delayed(const Duration(milliseconds: 500));
          },
          color: primary,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [primary, primary.withOpacity(0.8)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: primary.withOpacity(0.4),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 75,
                        height: 75,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            widget.farmer.name.isNotEmpty ? widget.farmer.name[0].toUpperCase() : '?',
                            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: isUrdu ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.farmer.name,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                            ),
                            const SizedBox(height: 6),
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Row(
                                children: [
                                  Icon(Icons.phone, size: 14, color: Colors.white.withOpacity(0.8)),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      '+92 $displayPhone',
                                      style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.9)),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (widget.farmer.address.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(Icons.location_on, size: 14, color: Colors.white.withOpacity(0.8)),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      widget.farmer.address,
                                      style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.9)),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                Row(
                  children: [
                    Expanded(child: _buildSummaryCard(_t('Total Due', 'کل واجب', 'Total Due'), FormatHelper.rupees(totalDue), Colors.blue, isDark)),
                    const SizedBox(width: 12),
                    Expanded(child: _buildSummaryCard(_t('Total Paid', 'کل ادائیگی', 'Total Paid'), FormatHelper.rupees(totalPaid), Colors.green, isDark)),
                    const SizedBox(width: 12),
                    Expanded(child: _buildSummaryCard(_t('Remaining', 'باقی', 'Baqi'), FormatHelper.rupees(remaining), remaining > 0 ? Colors.orange : Colors.green, isDark)),
                  ],
                ),
                const SizedBox(height: 24),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? [const Color(0xFF1E1E1E), const Color(0xFF2A2A2A)]
                          : [Colors.white, const Color(0xFFF8F9FA)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.06),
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
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: primary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(Icons.agriculture_rounded, color: primary, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            _t('Jobs / Seasons', 'کام / سیزن', 'Jobs / Seasons'),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white : Colors.black87,
                              letterSpacing: -0.3,
                              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                            ),
                            textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (widget.jobs.isEmpty)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(40),
                            child: Text(
                              _t('No jobs recorded', 'کوئی کام نہیں', 'Koi kaam nahi'),
                              style: TextStyle(color: Colors.grey[500]),
                              textAlign: isUrdu ? TextAlign.right : TextAlign.center,
                            ),
                          ),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: widget.jobs.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final job = widget.jobs[index];
                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: primary.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Icon(Icons.agriculture_rounded, color: primary, size: 20),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          _getCropName(job.cropType),
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                            color: isDark ? Colors.white : Colors.black87,
                                          ),
                                          textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: Colors.green.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          'Rs ${job.totalIncome.toStringAsFixed(0)}',
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.green),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  if (job.jobStartDate != null && job.jobEndDate != null) ...[
                                    Row(
                                      children: [
                                        Icon(Icons.play_arrow_rounded, size: 14, color: Colors.green),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${_t('Start', 'شروع', 'Start')}: ${_formatDate(job.jobStartDate!)}',
                                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                        ),
                                        const SizedBox(width: 16),
                                        Icon(Icons.stop_rounded, size: 14, color: Colors.red),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${_t('End', 'ختم', 'End')}: ${_formatDate(job.jobEndDate!)}',
                                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                        ),
                                      ],
                                    ),
                                  ] else ...[
                                    Text(
                                      _t('Dates not set', 'تاریخیں سیٹ نہیں', 'Tareekhen set nahi'),
                                      style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                                      textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                if (widget.payments.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isDark
                            ? [const Color(0xFF1E1E1E), const Color(0xFF2A2A2A)]
                            : [Colors.white, const Color(0xFFF8F9FA)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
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
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: primary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(Icons.bar_chart_rounded, color: primary, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              _t('Monthly Payment Summary', 'ماہانہ ادائیگی کا خلاصہ', 'Mahana Adaiygi Ka Khulasa'),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: isDark ? Colors.white : Colors.black87,
                                letterSpacing: -0.3,
                                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                              ),
                              textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 240,
                          child: BarChart(
                            BarChartData(
                              alignment: BarChartAlignment.spaceAround,
                              maxY: maxValue * 1.2,
                              barTouchData: BarTouchData(
                                enabled: true,
                                touchTooltipData: BarTouchTooltipData(
                                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                    return BarTooltipItem(
                                      'Rs ${rod.toY.toStringAsFixed(0)}',
                                      const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                                    );
                                  },
                                ),
                              ),
                              titlesData: FlTitlesData(
                                show: true,
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (value, meta) {
                                      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
                                      final index = value.toInt();
                                      if (index >= 0 && index < 12) {
                                        return Padding(
                                          padding: const EdgeInsets.only(top: 8),
                                          child: Text(months[index], style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500)),
                                        );
                                      }
                                      return const Text('');
                                    },
                                    reservedSize: 40,
                                  ),
                                ),
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 55,
                                    getTitlesWidget: (value, meta) {
                                      if (value >= 1000) {
                                        return Text('Rs ${(value / 1000).toStringAsFixed(0)}k', style: const TextStyle(fontSize: 9));
                                      }
                                      return Text('Rs ${value.toStringAsFixed(0)}', style: const TextStyle(fontSize: 9));
                                    },
                                  ),
                                ),
                                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              ),
                              gridData: FlGridData(
                                show: true,
                                drawVerticalLine: false,
                                getDrawingHorizontalLine: (value) {
                                  return FlLine(color: Colors.grey.withOpacity(0.15), strokeWidth: 1, dashArray: [4, 4]);
                                },
                              ),
                              borderData: FlBorderData(show: false),
                              barGroups: List.generate(12, (index) {
                                return BarChartGroupData(
                                  x: index,
                                  barRods: [
                                    BarChartRodData(
                                      toY: monthlyData[index],
                                      color: primary,
                                      width: 30,
                                      borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                                    ),
                                  ],
                                );
                              }),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? [const Color(0xFF1E1E1E), const Color(0xFF2A2A2A)]
                          : [Colors.white, const Color(0xFFF8F9FA)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.06),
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
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: primary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(Icons.history_rounded, color: primary, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            _t('Payment Records', 'ادائیگی کے ریکارڈ', 'Adaiygi Kay Records'),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white : Colors.black87,
                              letterSpacing: -0.3,
                              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                            ),
                            textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (widget.payments.isEmpty)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(40),
                            child: Text(
                              _t('No payments recorded', 'کوئی ادائیگی نہیں', 'Koi adaiygi nahi'),
                              style: TextStyle(color: Colors.grey[500]),
                              textAlign: isUrdu ? TextAlign.right : TextAlign.center,
                            ),
                          ),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: widget.payments.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final payment = widget.payments[index];
                            return Dismissible(
                              key: Key(payment.id.toString()),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(Icons.delete_rounded, color: Colors.white, size: 30),
                              ),
                              onDismissed: (direction) {
                                _deletePayment(payment, index);
                              },
                              child: GestureDetector(
                                onTap: () => _editPayment(payment, index),
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 50,
                                        height: 50,
                                        decoration: BoxDecoration(
                                          color: Colors.green.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                        child: const Icon(Icons.payment_rounded, color: Colors.green, size: 26),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: isUrdu ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Rs ${payment.paidAmount.toStringAsFixed(0)}',
                                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green),
                                              textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              _formatDateTime(payment.paymentDate),
                                              style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                              textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                                            ),
                                            if (payment.note.isNotEmpty) ...[
                                              const SizedBox(height: 2),
                                              Text(
                                                payment.note,
                                                style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                            decoration: BoxDecoration(
                                              color: Colors.blue.withOpacity(0.1),
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Row(
                                              children: [
                                                Icon(Icons.edit_rounded, size: 14, color: Colors.blue),
                                                const SizedBox(width: 4),
                                                Text(
                                                  _t('Edit', 'ترمیم', 'Edit'),
                                                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.blue),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                            decoration: BoxDecoration(
                                              color: Colors.green.withOpacity(0.1),
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              '#${index + 1}',
                                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.green),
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
                    ],
                  ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(String title, String value, Color color, bool isDark) {
    final isUrdu = _selectedLang == 'ur';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1E1E1E), const Color(0xFF2A2A2A)]
              : [Colors.white, const Color(0xFFF8F9FA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(fontSize: 11, color: Colors.grey[500]),
            textAlign: isUrdu ? TextAlign.right : TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            overflow: TextOverflow.ellipsis,
            textAlign: isUrdu ? TextAlign.right : TextAlign.center,
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}