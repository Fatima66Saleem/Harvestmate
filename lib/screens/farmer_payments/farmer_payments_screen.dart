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
  late AnimationController _fabController;
  late Animation<double> _fabAnim;

  FarmerPayment? _lastDeletedPayment;
  Timer? _undoTimer;
  int? _lastFarmerId;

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
    if (_selectedLang == 'roman_ur') return roman;
    return en;
  }

  bool get isUrdu => _selectedLang == 'ur';
  bool get isRoman => _selectedLang == 'roman_ur';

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
    } else if (_selectedLang == 'roman_ur') {
      switch (enName) {
        case 'Wheat': return 'Gandum';
        case 'Rice': return 'Chawal';
        case 'Cotton': return 'Kapas';
        case 'Sugarcane': return 'Ganna';
        case 'Corn': return 'Makai';
        case 'Sunflower': return 'Suraj Mukhi';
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
    _fabController.dispose();
    _undoTimer?.cancel();
    super.dispose();
  }

  Future<List<Job>> _getFarmerJobs(int farmerId) async {
    final jobs = await appDatabase.getAllJobs(_userPhone);
    return jobs.where((j) => j.farmerId == farmerId).toList();
  }

  Future<Map<String, double>> _getFarmerSummary(int farmerId) async {
    final jobs = await _getFarmerJobs(farmerId);

    double totalDue = 0;
    for (final job in jobs) {
      totalDue += job.totalIncome;
    }

    final payments = await appDatabase.getFarmerPayments(farmerId);
    double totalPaid = 0;
    for (final payment in payments) {
      totalPaid += payment.paidAmount;
    }

    return {
      'totalDue': totalDue,
      'totalPaid': totalPaid,
      'remaining': totalDue - totalPaid,
    };
  }

  Future<List<FarmerPayment>> _getFarmerPayments(int farmerId) async {
    return await appDatabase.getFarmerPayments(farmerId);
  }

  Future<void> _refreshData() async {
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) setState(() {});
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _navigateToFarmerDetails(Farmer farmer, Map<String, double> summary, List<Job> jobs, List<FarmerPayment> payments) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FarmerPaymentDetailScreen(
          farmer: farmer,
          summary: summary,
          jobs: jobs,
          payments: payments,
          userPhone: _userPhone,
          selectedLang: _selectedLang,
          onRefresh: _refreshData,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF8F9FA),
      body: _userPhone.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _refreshData,
        color: primary,
        child: Column(
          children: [
            // Search Bar only - NO HEADING
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
                textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                decoration: InputDecoration(
                  hintText: _t('Search farmers...', 'کسان تلاش کریں...', 'Kisan talash karein...'),
                  prefixIcon: isUrdu ? null : const Icon(Icons.search_rounded),
                  suffixIcon: isUrdu ? const Icon(Icons.search_rounded) : (_searchQuery.isNotEmpty
                      ? IconButton(icon: const Icon(Icons.clear_rounded), onPressed: () => setState(() => _searchQuery = ''))
                      : null),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF2A2A2A) : Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
            ),
            const SizedBox(height: 8),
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
                          Icon(Icons.people_outline_rounded, size: 60, color: Colors.grey.withOpacity(0.4)),
                          const SizedBox(height: 16),
                          Text(_t('No farmers added yet', 'ابھی کوئی کسان نہیں', 'Abhi koi kisan nahi'),
                              style: TextStyle(fontSize: 16, color: Colors.grey[500])),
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
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(color: isDark ? const Color(0xFF1E1E1E) : Colors.white, borderRadius: BorderRadius.circular(12)),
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
                              margin: const EdgeInsets.only(bottom: 8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 45, height: 45,
                                          decoration: BoxDecoration(color: cardColor.withOpacity(0.12), shape: BoxShape.circle),
                                          child: Center(child: Text(farmer.name.isNotEmpty ? farmer.name[0].toUpperCase() : '?',
                                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: cardColor))),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(farmer.name, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600,
                                                  color: isDark ? Colors.white : const Color(0xFF1A1A1A), fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                                                  overflow: TextOverflow.ellipsis),
                                              Directionality(textDirection: TextDirection.ltr, child: Text('+92 $displayPhone', style: TextStyle(fontSize: 11, color: Colors.grey[500]))),
                                              if (farmer.address.isNotEmpty)
                                                Text(farmer.address, style: TextStyle(fontSize: 10, color: Colors.grey[500]), overflow: TextOverflow.ellipsis),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          width: 65, height: 34,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(10),
                                            color: remaining > 0 ? primary : Colors.grey,
                                          ),
                                          child: Material(
                                            color: Colors.transparent,
                                            child: InkWell(
                                              onTap: remaining > 0 ? () => _showAddPaymentDialog(farmer, remaining) : null,
                                              borderRadius: BorderRadius.circular(10),
                                              child: Center(
                                                child: Text(_t('Pay', 'ادا', 'Pay'),
                                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white)),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    LinearProgressIndicator(
                                      value: paidPercentage.clamp(0.0, 1.0),
                                      backgroundColor: Colors.grey.withOpacity(0.2),
                                      valueColor: AlwaysStoppedAnimation(primary),
                                      minHeight: 4,
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        _buildChip(Icons.currency_rupee_rounded, _t('Due', 'کل', 'Due'), 'Rs ${totalDue.toStringAsFixed(0)}', isDark),
                                        _buildChip(Icons.check_circle, _t('Paid', 'ادا', 'Paid'), 'Rs ${totalPaid.toStringAsFixed(0)}', isDark, textColor: Colors.green),
                                        _buildChip(Icons.history, _t('Remaining', 'باقی', 'Baqi'), 'Rs ${remaining.toStringAsFixed(0)}', isDark,
                                            bgColor: remaining > 0 ? Colors.orange.withOpacity(0.1) : Colors.green.withOpacity(0.1),
                                            textColor: remaining > 0 ? Colors.orange : Colors.green),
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
    );
  }

  void _showAddPaymentDialog(Farmer farmer, double remaining) {
    final amountController = TextEditingController();
    final noteController = TextEditingController();
    final displayPhone = _formatPhoneForDisplay(farmer.phone);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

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
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
                    const SizedBox(height: 16),
                    Text(_t('Add Payment', 'ادائیگی شامل کریں', 'Adaiygi Shamil Karein'),
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1A1A1A))),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: primary.withOpacity(0.1), borderRadius: BorderRadius.circular(16)),
                      child: Row(
                        children: [
                          Container(width: 50, height: 50, decoration: BoxDecoration(color: primary.withOpacity(0.2), shape: BoxShape.circle),
                              child: Center(child: Text(farmer.name.isNotEmpty ? farmer.name[0].toUpperCase() : '?',
                                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: primary)))),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(farmer.name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: isDark ? Colors.white : Colors.black)),
                                Directionality(textDirection: TextDirection.ltr, child: Text('+92 $displayPhone', style: TextStyle(fontSize: 12, color: Colors.grey[500]))),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(color: remaining > 0 ? Colors.orange.withOpacity(0.1) : Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                            child: Text('${_t('Due', 'باقی', 'Baqi')}: Rs ${remaining.toStringAsFixed(0)}',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: remaining > 0 ? Colors.orange : Colors.green)),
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
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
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
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: isValid ? () async {
                          final newTotalDebit = farmer.totalDebit + amount;
                          await appDatabase.updateFarmer(
                            FarmersCompanion(
                              id: Value(farmer.id),
                              userPhone: Value(_userPhone),
                              name: Value(farmer.name),
                              phone: Value(farmer.phone),
                              address: Value(farmer.address),
                              cnic: Value(farmer.cnic),
                              totalCredit: Value(farmer.totalCredit),
                              totalDebit: Value(newTotalDebit),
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
                            _refreshData();
                          }
                        } : null,
                        style: ElevatedButton.styleFrom(backgroundColor: primary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                        child: Text(_t('Save Payment', 'ادائیگی محفوظ کریں', 'Adaiygi Save Karein'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildChip(IconData icon, String label, String value, bool isDark, {Color? bgColor, Color? textColor}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor ?? (isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF0F0F0)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: textColor ?? Colors.grey[600]),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 10, color: Colors.grey[500])),
          const SizedBox(width: 4),
          Text(value, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: textColor ?? Colors.grey[800])),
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
    super.dispose();
  }

  String _t(String en, String ur, String roman) {
    if (_selectedLang == 'ur') return ur;
    if (_selectedLang == 'roman_ur') return roman;
    return en;
  }

  bool get isUrdu => _selectedLang == 'ur';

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
    } else if (_selectedLang == 'roman_ur') {
      switch (enName) {
        case 'Wheat': return 'Gandum';
        case 'Rice': return 'Chawal';
        case 'Cotton': return 'Kapas';
        case 'Sugarcane': return 'Ganna';
        case 'Corn': return 'Makai';
        case 'Sunflower': return 'Suraj Mukhi';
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
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('PDF Report shared!'), backgroundColor: Colors.green),
    );
  }

  Future<void> _addPayment(double remaining) async {
    final amountController = TextEditingController();
    final noteController = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_t('Add Payment', 'ادائیگی شامل کریں', 'Adaiygi Shamil Karein')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_t('Remaining', 'باقی', 'Baqi'), style: TextStyle(fontSize: 13)),
                  Text('Rs ${remaining.toStringAsFixed(0)}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primary)),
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
          TextButton(onPressed: () => Navigator.pop(context), child: Text(_t('Cancel', 'منسوخ', 'Cancel'))),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(amountController.text) ?? 0;
              if (amount <= 0 || amount > remaining) return;

              final newTotalDebit = widget.farmer.totalDebit + amount;
              await appDatabase.updateFarmer(
                FarmersCompanion(
                  id: Value(widget.farmer.id),
                  userPhone: Value(_userPhone),
                  name: Value(widget.farmer.name),
                  phone: Value(widget.farmer.phone),
                  address: Value(widget.farmer.address),
                  totalCredit: Value(widget.farmer.totalCredit),
                  totalDebit: Value(newTotalDebit),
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
                widget.onRefresh();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('✅ Rs ${amount.toStringAsFixed(0)} received from ${widget.farmer.name}'), backgroundColor: Colors.green),
                );
                setState(() {});
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: primary, foregroundColor: Colors.white),
            child: Text(_t('Pay', 'ادا کریں', 'Pay')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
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

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text(widget.farmer.name, style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: primary,
        foregroundColor: Colors.white,
        actions: [
          // PDF Button - Red color for better visibility
          Container(
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(8),
            ),
            child: IconButton(
              icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
              onPressed: _generatePdfReport,
            ),
          ),
          if (remaining > 0)
            IconButton(icon: const Icon(Icons.add), onPressed: () => _addPayment(remaining)),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Farmer Info Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
              ),
              child: Row(
                children: [
                  Container(
                    width: 60, height: 60,
                    decoration: BoxDecoration(color: primary.withOpacity(0.12), shape: BoxShape.circle),
                    child: Center(child: Text(widget.farmer.name.isNotEmpty ? widget.farmer.name[0].toUpperCase() : '?',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: primary))),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.farmer.name, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
                        const SizedBox(height: 4),
                        Directionality(textDirection: TextDirection.ltr, child: Text('+92 $displayPhone', style: TextStyle(fontSize: 13, color: Colors.grey[500]))),
                        if (widget.farmer.address.isNotEmpty)
                          Text(widget.farmer.address, style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Summary Cards
            Row(
              children: [
                Expanded(child: _buildSummaryCard(_t('Total Due', 'کل واجب', 'Total Due'), 'Rs ${totalDue.toStringAsFixed(0)}', Colors.blue, isDark)),
                const SizedBox(width: 8),
                Expanded(child: _buildSummaryCard(_t('Total Paid', 'کل ادائیگی', 'Total Paid'), 'Rs ${totalPaid.toStringAsFixed(0)}', Colors.green, isDark)),
                const SizedBox(width: 8),
                Expanded(child: _buildSummaryCard(_t('Remaining', 'باقی', 'Baqi'), 'Rs ${remaining.toStringAsFixed(0)}', remaining > 0 ? Colors.orange : Colors.green, isDark)),
              ],
            ),
            const SizedBox(height: 16),

            // Jobs Section with clear dates
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.agriculture_rounded, size: 18, color: primary),
                      const SizedBox(width: 8),
                      Text(_t('Jobs / Seasons', 'کام / سیزن', 'Jobs / Seasons'),
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: isDark ? Colors.white : Colors.black)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (widget.jobs.isEmpty)
                    Center(child: Text(_t('No jobs recorded', 'کوئی کام نہیں', 'Koi kaam nahi'), style: TextStyle(color: Colors.grey[500])))
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: widget.jobs.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final job = widget.jobs[index];
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(_getCropName(job.cropType), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: primary)),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                                    child: Text('Rs ${job.totalIncome.toStringAsFixed(0)}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.green)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              if (job.jobStartDate != null && job.jobEndDate != null) ...[
                                Row(
                                  children: [
                                    Icon(Icons.play_arrow_rounded, size: 14, color: Colors.green),
                                    const SizedBox(width: 4),
                                    Text('${_t('Start', 'شروع', 'Start')}: ${_formatDate(job.jobStartDate!)}', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                                    const SizedBox(width: 12),
                                    Icon(Icons.stop_rounded, size: 14, color: Colors.red),
                                    const SizedBox(width: 4),
                                    Text('${_t('End', 'ختم', 'End')}: ${_formatDate(job.jobEndDate!)}', style: TextStyle(fontSize: 11, color: Colors.grey[600])),
                                  ],
                                ),
                              ] else ...[
                                Text(_t('Dates not set', 'تاریخیں سیٹ نہیں', 'Tareekhen set nahi'), style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Monthly Payment Chart
            if (widget.payments.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.bar_chart_rounded, size: 18, color: primary),
                        const SizedBox(width: 8),
                        Text(_t('Monthly Payment Summary', 'ماہانہ ادائیگی کا خلاصہ', 'Mahana Adaiygi Ka Khulasa'),
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: isDark ? Colors.white : Colors.black)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 220,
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
                                reservedSize: 50,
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
                                  width: 28,
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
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
              const SizedBox(height: 16),
            ],

            // Payment History Section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.history_rounded, size: 18, color: primary),
                      const SizedBox(width: 8),
                      Text(_t('Payment Records', 'ادائیگی کے ریکارڈ', 'Adaiygi Kay Records'),
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: isDark ? Colors.white : Colors.black)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (widget.payments.isEmpty)
                    Center(child: Text(_t('No payments recorded', 'کوئی ادائیگی نہیں', 'Koi adaiygi nahi'), style: TextStyle(color: Colors.grey[500])))
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: widget.payments.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final payment = widget.payments[index];
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40, height: 40,
                                decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                                child: const Icon(Icons.payment_rounded, color: Colors.green, size: 22),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Rs ${payment.paidAmount.toStringAsFixed(0)}',
                                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.green)),
                                    Text(_formatDateTime(payment.paymentDate), style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                                    if (payment.note.isNotEmpty)
                                      Text(payment.note, style: TextStyle(fontSize: 11, color: Colors.grey[600]), maxLines: 1, overflow: TextOverflow.ellipsis),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(String title, String value, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(title, style: TextStyle(fontSize: 10, color: Colors.grey[500]), textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color), overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}