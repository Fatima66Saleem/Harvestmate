import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:drift/drift.dart' show Value;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../db/database.dart';
import '../../utils/language_manager.dart';
import '../../db/database_instance.dart';

class JobsScreen extends StatefulWidget {
  const JobsScreen({super.key});

  @override
  State<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends State<JobsScreen> with TickerProviderStateMixin {
  String _selectedLang = 'en';
  String _userPhone = '';
  late AnimationController _fabController;
  late Animation<double> _fabAnim;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  Job? _lastDeletedJob;
  List<JobWorker>? _lastDeletedJobWorkers;
  Timer? _undoTimer;

  final List<String> _cropTypes = [
    'Wheat', 'Rice', 'Cotton', 'Sugarcane', 'Corn', 'Sunflower', 'Other'
  ];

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

  String _getStatusText(String status) {
    if (status == 'completed') return _t('Completed', 'مکمل', 'Mukammal');
    if (status == 'in_progress') return _t('In Progress', 'جاری', 'Jaari');
    return _t('Pending', 'باقی', 'Baqi');
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  String _formatPhoneForDisplay(String phone) {
    String cleaned = phone.replaceAll(RegExp(r'^\+?92'), '');
    if (cleaned.startsWith('0')) cleaned = cleaned.substring(1);
    return cleaned;
  }

  @override
  void dispose() {
    languageNotifier.removeListener(_onLanguageChange);
    _fabController.dispose();
    _searchController.dispose();
    _undoTimer?.cancel();
    super.dispose();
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

  Future<DateTime?> _selectDate(BuildContext context, DateTime initialDate) async {
    return await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
  }

  double _calculateWorkerDailyWage(Worker worker) {
    if (worker.seasonStart != null && worker.seasonEnd != null && worker.seasonalWageTotal > 0) {
      int seasonDays = worker.seasonEnd!.difference(worker.seasonStart!).inDays + 1;
      if (seasonDays > 0) return worker.seasonalWageTotal / seasonDays;
    }
    return worker.seasonalWageTotal / 30;
  }

  // ========== PDF REPORT ==========
  Future<void> _generatePdfReport(Job job, Farmer farmer, List<Worker> allWorkers, List<JobWorker> jobWorkers) async {
    final pdf = pw.Document();
    final cropName = _getCropName(job.cropType);
    final profit = job.netProfit;
    final isProfit = profit >= 0;
    final displayPhone = _formatPhoneForDisplay(farmer.phone);

    pdf.addPage(
      pw.MultiPage(
        build: (context) => [
          pw.Text('Job Report - $cropName', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 10),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Farmer Information', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 5),
                pw.Text('Name: ${farmer.name}'),
                pw.Text('Phone: +92 $displayPhone'),
                if (farmer.address.isNotEmpty) pw.Text('Address: ${farmer.address}'),
                pw.SizedBox(height: 5),
                pw.Text('Job Date: ${_formatDate(job.jobDate)}'),
                if (job.jobStartDate != null) pw.Text('Start Date: ${_formatDate(job.jobStartDate!)}'),
                if (job.jobEndDate != null) pw.Text('End Date: ${_formatDate(job.jobEndDate!)}'),
              ],
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Table(
            border: pw.TableBorder.all(),
            children: [
              pw.TableRow(children: [pw.Text('Description'), pw.Text('Value (PKR)')]),
              pw.TableRow(children: [pw.Text('Acres'), pw.Text(job.acres.toStringAsFixed(1))]),
              pw.TableRow(children: [pw.Text('Rate/Acre'), pw.Text(job.ratePerAcre.toStringAsFixed(0))]),
              pw.TableRow(children: [pw.Text('Total Income'), pw.Text(job.totalIncome.toStringAsFixed(0))]),
              pw.TableRow(children: [pw.Text('Fuel Cost'), pw.Text(job.fuelCost.toStringAsFixed(0))]),
              pw.TableRow(children: [pw.Text('Worker Wages'), pw.Text(job.workerWages.toStringAsFixed(0))]),
              pw.TableRow(children: [pw.Text('Parts Cost'), pw.Text(job.partsCost.toStringAsFixed(0))]),
              pw.TableRow(children: [pw.Text('Other Expenses'), pw.Text(job.otherExpenses.toStringAsFixed(0))]),
              pw.TableRow(children: [pw.Text('Total Expense'), pw.Text(job.totalExpense.toStringAsFixed(0))]),
              pw.TableRow(children: [
                pw.Text('Net Profit', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.Text(profit.toStringAsFixed(0), style: pw.TextStyle(color: isProfit ? PdfColors.green : PdfColors.red)),
              ]),
            ],
          ),
          if (jobWorkers.isNotEmpty) ...[
            pw.SizedBox(height: 20),
            pw.Text('Workers Details', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),
            pw.Table(
              border: pw.TableBorder.all(),
              children: [
                pw.TableRow(children: [pw.Text('Name'), pw.Text('Days'), pw.Text('Wages (PKR)')]),
                ...jobWorkers.map((jw) {
                  final worker = allWorkers.firstWhere((w) => w.id == jw.workerId, orElse: () => allWorkers.first);
                  return pw.TableRow(children: [
                    pw.Text(worker.name),
                    pw.Text(jw.daysWorked.toString()),
                    pw.Text(jw.wagesAmount.toStringAsFixed(0)),
                  ]);
                }).toList(),
              ],
            ),
          ],
          if (job.notes.isNotEmpty) ...[
            pw.SizedBox(height: 20),
            pw.Text('Notes: ${job.notes}'),
          ],
          pw.SizedBox(height: 20),
          pw.Text('Report generated on ${DateTime.now().toLocal()}', style: pw.TextStyle(fontSize: 10)),
        ],
      ),
    );
    await Printing.sharePdf(bytes: await pdf.save(), filename: 'job_report_${farmer.name}_$cropName.pdf');
    _showSnackBar(_t('PDF Report shared!', 'پی ڈی ایف رپورٹ شیئر ہو گئی!', 'PDF Report share ho gayi!'));
  }

  // ========== JOB DETAILS ==========
  void _showJobDetails(Job job, Farmer farmer, List<Worker> allWorkers, List<JobWorker> jobWorkers) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final profit = job.netProfit;
    final isProfit = profit >= 0;
    final displayPhone = _formatPhoneForDisplay(farmer.phone);

    List<Map<String, dynamic>> workerDetails = [];
    for (var jw in jobWorkers) {
      final worker = allWorkers.firstWhere((w) => w.id == jw.workerId, orElse: () => allWorkers.first);
      workerDetails.add({'name': worker.name, 'days': jw.daysWorked, 'wage': jw.wagesAmount});
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Directionality(
        textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            child: Column(
              children: [
                Container(margin: const EdgeInsets.only(top: 12), width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
                const SizedBox(height: 16),
                _buildDetailHeader(job, farmer, displayPhone, isProfit, isDark),
                const SizedBox(height: 12),
                _buildFarmerInfoCard(farmer, displayPhone, isDark),
                const SizedBox(height: 12),
                if (job.photoPath != null && File(job.photoPath!).existsSync())
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(File(job.photoPath!), height: 150, width: double.infinity, fit: BoxFit.cover))),
                const SizedBox(height: 12),
                _buildDetailStats(job, profit, isProfit, isDark),
                const SizedBox(height: 12),
                if (workerDetails.isNotEmpty) _buildWorkerDetailsSection(workerDetails, isDark),
                const SizedBox(height: 16),
                _buildDetailButtons(job, farmer, allWorkers, jobWorkers, isDark),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFarmerInfoCard(Farmer farmer, String displayPhone, bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [Icon(Icons.person, size: 16, color: Colors.green), const SizedBox(width: 8), Text(_t('Farmer Information', 'کسان کی معلومات', 'Kisan Ki Malumat'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.green))]),
          const SizedBox(height: 8),
          Text('${_t('Name', 'نام', 'Name')}: ${farmer.name}', style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 4),
          Directionality(textDirection: TextDirection.ltr, child: Text('${_t('Phone', 'فون', 'Phone')}: +92 $displayPhone', style: const TextStyle(fontSize: 13))),
          if (farmer.address.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('${_t('Address', 'پتہ', 'Address')}: ${farmer.address}', style: const TextStyle(fontSize: 13)),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailHeader(Job job, Farmer farmer, String displayPhone, bool isProfit, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: (isProfit ? Colors.green : Colors.red).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: Icon(Icons.agriculture_rounded, color: isProfit ? Colors.green : Colors.red, size: 24)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_getCropName(job.cropType), style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black, fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                Text(farmer.name, style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                Row(children: [Icon(Icons.calendar_today, size: 10, color: Colors.grey[500]), const SizedBox(width: 4), Text(_formatDate(job.jobDate), style: TextStyle(fontSize: 10, color: Colors.grey[500]))]),
              ],
            ),
          ),
          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: _statusColor(job.status).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16)), child: Text(_getStatusText(job.status), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: _statusColor(job.status)))),
        ],
      ),
    );
  }

  Widget _buildDetailStats(Job job, double profit, bool isProfit, bool isDark) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(child: _detailCard(title: _t('Acres', 'ایکڑ', 'Acre'), value: job.acres.toStringAsFixed(1), color: Colors.blue, icon: Icons.crop_square_rounded, isDark: isDark)),
              const SizedBox(width: 10),
              Expanded(child: _detailCard(title: _t('Rate/Acre', 'فی ایکڑ قیمت', 'Rate/Acre'), value: 'Rs ${job.ratePerAcre.toStringAsFixed(0)}', color: Colors.blue, icon: Icons.currency_rupee_rounded, isDark: isDark)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: isProfit ? Colors.green.withValues(alpha: 0.1) : Colors.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10), border: Border.all(color: isProfit ? Colors.green.withValues(alpha: 0.3) : Colors.red.withValues(alpha: 0.3))),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Row(children: [Icon(isProfit ? Icons.trending_up_rounded : Icons.trending_down_rounded, color: isProfit ? Colors.green : Colors.red, size: 18), const SizedBox(width: 6), Text(_t('Net Profit', 'خالص منافع', 'Net Munafa'), style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12))]),
              Text('Rs ${profit.toStringAsFixed(0)}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isProfit ? Colors.green : Colors.red)),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(child: _detailCard(title: _t('Total Income', 'کل آمدن', 'Total Aamdani'), value: 'Rs ${job.totalIncome.toStringAsFixed(0)}', color: Colors.green, icon: Icons.arrow_upward_rounded, isDark: isDark)),
              const SizedBox(width: 10),
              Expanded(child: _detailCard(title: _t('Total Expense', 'کل خرچہ', 'Total Kharcha'), value: 'Rs ${job.totalExpense.toStringAsFixed(0)}', color: Colors.red, icon: Icons.arrow_downward_rounded, isDark: isDark)),
            ],
          ),
        ),
        if (job.jobStartDate != null || job.jobEndDate != null) ...[
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(child: _detailCard(title: _t('Start Date', 'شروع تاریخ', 'Start Date'), value: job.jobStartDate != null ? _formatDate(job.jobStartDate!) : '-', color: Colors.orange, icon: Icons.play_arrow_rounded, isDark: isDark)),
                const SizedBox(width: 10),
                Expanded(child: _detailCard(title: _t('End Date', 'ختم تاریخ', 'End Date'), value: job.jobEndDate != null ? _formatDate(job.jobEndDate!) : '-', color: Colors.orange, icon: Icons.stop_rounded, isDark: isDark)),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildWorkerDetailsSection(List<Map<String, dynamic>> workerDetails, bool isDark) {
    return Column(
      children: [
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [Icon(Icons.people_rounded, size: 14, color: Colors.grey[600]), const SizedBox(width: 6), Text(_t('Workers', 'مزدور', 'Mazdoor'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: isDark ? Colors.white70 : Colors.grey[700]))])),
        const SizedBox(height: 6),
        ...workerDetails.map((w) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(8)), child: Row(children: [const Icon(Icons.person, size: 14), const SizedBox(width: 8), Expanded(child: Text(w['name'], style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12))), Text('${w['days']} ${_t('days', 'دن', 'din')}', style: TextStyle(color: Colors.grey[500], fontSize: 11)), const SizedBox(width: 6), Text('Rs ${w['wage'].toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))])),
        )),
      ],
    );
  }

  Widget _buildDetailButtons(Job job, Farmer farmer, List<Worker> allWorkers, List<JobWorker> jobWorkers, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(child: OutlinedButton.icon(onPressed: () => _generatePdfReport(job, farmer, allWorkers, jobWorkers), icon: const Icon(Icons.picture_as_pdf, size: 16), label: Text(_t('PDF', 'پی ڈی ایف', 'PDF'), style: const TextStyle(fontSize: 12)), style: OutlinedButton.styleFrom(foregroundColor: Colors.red, padding: const EdgeInsets.symmetric(vertical: 8)))),
          const SizedBox(width: 10),
          Expanded(child: ElevatedButton.icon(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, size: 16), label: Text(_t('Close', 'بند کریں', 'Band Karein'), style: const TextStyle(fontSize: 12)), style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 8)))),
        ],
      ),
    );
  }

  Widget _detailCard({required String title, required String value, required Color color, required IconData icon, required bool isDark}) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(8)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Icon(icon, size: 10, color: color), const SizedBox(width: 4), Expanded(child: Text(title, style: TextStyle(fontSize: 8, color: Colors.grey[500])))]),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color), overflow: TextOverflow.ellipsis),
      ]),
    );
  }

  // ========== ADD JOB DIALOG (Fixed with keyboard handling) ==========
  void _showAddJobDialog(List<Farmer> farmers, {Job? job}) {
    _showJobDialogWithData(farmers, job: job);
  }

  void _showJobDialogWithData(List<Farmer> farmers, {Job? job}) {
    String? selectedFarmerId = job != null ? job.farmerId.toString() : null;
    final acresController = TextEditingController(text: job != null ? job.acres.toStringAsFixed(1) : '');
    final fuelLitersController = TextEditingController(text: job != null ? job.fuelLiters.toStringAsFixed(1) : '');
    final rateController = TextEditingController(text: job != null ? job.ratePerAcre.toStringAsFixed(0) : '');
    final fuelPriceController = TextEditingController(text: job != null ? job.fuelPricePerLiter.toStringAsFixed(0) : '');
    final otherExpenseController = TextEditingController(text: job != null ? job.otherExpenses.toStringAsFixed(0) : '');
    final partsCostController = TextEditingController(text: job != null ? job.partsCost.toStringAsFixed(0) : '');
    final notesController = TextEditingController(text: job?.notes ?? '');

    String selectedStatus = job?.status ?? 'pending';
    File? selectedImage;
    String? selectedPhotoPath = job?.photoPath;
    DateTime jobDate = job?.jobDate ?? DateTime.now();
    DateTime? jobStartDate = job?.jobStartDate;
    DateTime? jobEndDate = job?.jobEndDate;
    List<Map<String, dynamic>> assignedWorkers = [];
    double totalWorkerWages = 0;
    String selectedCrop = job?.cropType ?? 'Wheat';

    // Load workers if editing
    if (job != null) {
      _loadJobWorkers(job.id).then((workers) {
        if (mounted) {
          assignedWorkers.clear();
          assignedWorkers.addAll(workers);
          totalWorkerWages = workers.fold(0, (sum, w) => sum + (w['days'] as double) * (w['dailyWage'] as double));
          setState(() {});
        }
      });
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final primary = Theme.of(context).colorScheme.primary;

        return StatefulBuilder(builder: (context, setModalState) {
          final acres = double.tryParse(acresController.text) ?? 0;
          final ratePerAcre = double.tryParse(rateController.text) ?? 0;
          final totalIncome = acres * ratePerAcre;
          final fuelLiters = double.tryParse(fuelLitersController.text) ?? 0;
          final fuelPrice = double.tryParse(fuelPriceController.text) ?? 0;
          final fuelCost = fuelLiters * fuelPrice;
          final partsCost = double.tryParse(partsCostController.text) ?? 0;
          final otherExpense = double.tryParse(otherExpenseController.text) ?? 0;
          final totalExpense = fuelCost + totalWorkerWages + partsCost + otherExpense;
          final netProfit = totalIncome - totalExpense;

          return Directionality(
            textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
            child: Container(
              height: MediaQuery.of(context).size.height * 0.9,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  // Drag Handle
                  Center(
                    child: Container(
                      margin: const EdgeInsets.only(top: 12),
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  // Header
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.agriculture_rounded, color: primary, size: 22),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            job == null ? _t('Add New Job', 'نیا کام شامل کریں', 'Naya Kaam Shamil Karein') : _t('Edit Job', 'کام تبدیل کریں', 'Kaam Tabdeel Karein'),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Form Content - with proper scrolling
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Farmer Selection
                          _buildSectionTitle(_t('Select Farmer', 'کسان منتخب کریں', 'Kisan Select Karein'), isDark),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: selectedFarmerId,
                                isExpanded: true,
                                hint: Text(_t('Choose farmer', 'کسان چنیں', 'Kisan chunein')),
                                dropdownColor: isDark ? const Color(0xFF2A2A2A) : Colors.white,
                                items: farmers.map((f) => DropdownMenuItem(
                                  value: f.id.toString(),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.person, size: 16),
                                      const SizedBox(width: 8),
                                      Expanded(child: Text(f.name)),
                                    ],
                                  ),
                                )).toList(),
                                onChanged: (val) => setModalState(() => selectedFarmerId = val),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Crop Type
                          _buildSectionTitle(_t('Crop Type', 'فصل کی قسم', 'Fasal Ki Qisam'), isDark),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _cropTypes.map((crop) {
                              final isSelected = selectedCrop == crop;
                              return GestureDetector(
                                onTap: () => setModalState(() => selectedCrop = crop),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: isSelected ? primary.withValues(alpha: 0.15) : Colors.transparent,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: isSelected ? primary : Colors.grey.withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Text(
                                    _getCropName(crop),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isSelected ? primary : Colors.grey[600],
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 16),

                          // Acres & Rate
                          Row(
                            children: [
                              Expanded(
                                child: _buildField(
                                  controller: acresController,
                                  label: _t('Acres', 'ایکڑ', 'Acre'),
                                  icon: Icons.crop_square_rounded,
                                  hint: '0.0',
                                  isDark: isDark,
                                  primary: primary,
                                  isNumber: true,
                                  onChanged: (_) => setModalState(() {}),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildField(
                                  controller: rateController,
                                  label: _t('Rate/Acre', 'فی ایکڑ قیمت', 'Rate/Acre'),
                                  icon: Icons.currency_rupee_rounded,
                                  hint: '0',
                                  isDark: isDark,
                                  primary: primary,
                                  isNumber: true,
                                  onChanged: (_) => setModalState(() {}),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Total Income Card
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.green.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _t('Total Income', 'کل آمدن', 'Total Aamdani'),
                                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                ),
                                Text(
                                  'Rs ${totalIncome.toStringAsFixed(0)}',
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Fuel Section
                          _buildSectionTitle(_t('Fuel', 'ایندھن', 'Fuel'), isDark),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: _buildField(
                                  controller: fuelLitersController,
                                  label: _t('Liters', 'لیٹر', 'Liters'),
                                  icon: Icons.local_gas_station_rounded,
                                  hint: '0',
                                  isDark: isDark,
                                  primary: primary,
                                  isNumber: true,
                                  onChanged: (_) => setModalState(() {}),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildField(
                                  controller: fuelPriceController,
                                  label: _t('Price/Liter', 'قیمت فی لیٹر', 'Price/Liter'),
                                  icon: Icons.currency_rupee_rounded,
                                  hint: '0',
                                  isDark: isDark,
                                  primary: primary,
                                  isNumber: true,
                                  onChanged: (_) => setModalState(() {}),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Workers Section
                          _buildSectionTitle(_t('Workers', 'مزدور', 'Mazdoor'), isDark),
                          const SizedBox(height: 6),
                          ElevatedButton.icon(
                            onPressed: () => _showWorkerSelectionDialog(
                              context,
                              setModalState,
                              assignedWorkers,
                                  (workers, totalWages) {
                                assignedWorkers.clear();
                                assignedWorkers.addAll(workers);
                                totalWorkerWages = totalWages;
                                setModalState(() {});
                              },
                              isDark,
                              primary,
                            ),
                            icon: const Icon(Icons.person_add_rounded, size: 16),
                            label: Text(_t('Assign Workers', 'مزدور شامل کریں', 'Mazdoor Shamil Karein'), style: const TextStyle(fontSize: 13)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primary.withValues(alpha: 0.1),
                              foregroundColor: primary,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                          if (assignedWorkers.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(_t('Total Wages', 'کل اجرت', 'Total Ujrat'), style: const TextStyle(fontSize: 12)),
                                      Text('Rs ${totalWorkerWages.toStringAsFixed(0)}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: primary)),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  ...assignedWorkers.map((w) => Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.person, size: 12),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            '${w['name']} - ${w['days']} ${_t('days', 'دن', 'din')}',
                                            style: const TextStyle(fontSize: 11),
                                          ),
                                        ),
                                        Text(
                                          'Rs ${(w['days'] * w['dailyWage']).toStringAsFixed(0)}',
                                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
                                        ),
                                      ],
                                    ),
                                  )),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),

                          // Parts & Other Expenses
                          _buildField(
                            controller: partsCostController,
                            label: _t('Parts Cost', 'پرزوں کا خرچ', 'Parts Cost'),
                            icon: Icons.build_rounded,
                            hint: '0',
                            isDark: isDark,
                            primary: primary,
                            isNumber: true,
                            onChanged: (_) => setModalState(() {}),
                          ),
                          const SizedBox(height: 12),
                          _buildField(
                            controller: otherExpenseController,
                            label: _t('Other Expenses', 'دیگر اخراجات', 'Other Expenses'),
                            icon: Icons.more_horiz_rounded,
                            hint: '0',
                            isDark: isDark,
                            primary: primary,
                            isNumber: true,
                            onChanged: (_) => setModalState(() {}),
                          ),
                          const SizedBox(height: 16),

                          // Profit Summary
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: netProfit >= 0 ? Colors.green.withValues(alpha: 0.1) : Colors.red.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: netProfit >= 0 ? Colors.green.withValues(alpha: 0.3) : Colors.red.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(_t('Net Profit', 'خالص منافع', 'Net Munafa'), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                    Text(
                                      'Rs ${netProfit.toStringAsFixed(0)}',
                                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: netProfit >= 0 ? Colors.green : Colors.red),
                                    ),
                                  ],
                                ),
                                const Divider(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${_t('Income', 'آمدن', 'Income')}: Rs ${totalIncome.toStringAsFixed(0)}',
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        '${_t('Expenses', 'اخراجات', 'Expenses')}: Rs ${totalExpense.toStringAsFixed(0)}',
                                        style: const TextStyle(fontSize: 11),
                                        textAlign: TextAlign.end,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Job Dates Section with Clear Labels
                          _buildSectionTitle(_t('Job Dates', 'کام کی تاریخیں', 'Job Dates'), isDark),
                          const SizedBox(height: 8),

                          // Job Date (Main)
                          _buildDateField(
                            context,
                            _t('Job Date', 'کام کی تاریخ', 'Job Date'),
                            jobDate,
                                (date) => setModalState(() => jobDate = date),
                            isDark,
                            primary,
                          ),
                          const SizedBox(height: 12),

                          // Start Date & End Date Row with clear labels
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _t('Start Date', 'شروع تاریخ', 'Start Date'),
                                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: isDark ? Colors.white70 : Colors.grey[700]),
                                    ),
                                    const SizedBox(height: 4),
                                    _buildDateField(
                                      context,
                                      '',
                                      jobStartDate ?? DateTime.now(),
                                          (date) => setModalState(() => jobStartDate = date),
                                      isDark,
                                      primary,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _t('End Date', 'ختم تاریخ', 'End Date'),
                                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: isDark ? Colors.white70 : Colors.grey[700]),
                                    ),
                                    const SizedBox(height: 4),
                                    _buildDateField(
                                      context,
                                      '',
                                      jobEndDate ?? DateTime.now(),
                                          (date) => setModalState(() => jobEndDate = date),
                                      isDark,
                                      primary,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Status
                          _buildSectionTitle(_t('Status', 'حالت', 'Status'), isDark),
                          const SizedBox(height: 6),
                          Row(
                            children: ['pending', 'in_progress', 'completed'].map((status) {
                              final isSelected = selectedStatus == status;
                              final color = status == 'completed' ? Colors.green : (status == 'in_progress' ? Colors.orange : Colors.grey);
                              return Expanded(
                                child: GestureDetector(
                                  onTap: () => setModalState(() => selectedStatus = status),
                                  child: Container(
                                    margin: const EdgeInsets.only(right: 8),
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    decoration: BoxDecoration(
                                      color: isSelected ? color.withValues(alpha: 0.15) : Colors.transparent,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: isSelected ? color : Colors.grey.withValues(alpha: 0.3)),
                                    ),
                                    child: Text(
                                      _getStatusText(status),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isSelected ? color : Colors.grey[500],
                                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 16),

                          // Photo Upload
                          GestureDetector(
                            onTap: () async {
                              final picker = ImagePicker();
                              final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
                              if (picked != null) setModalState(() => selectedImage = File(picked.path));
                            },
                            child: Container(
                              width: double.infinity,
                              height: 100,
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: primary.withValues(alpha: 0.3)),
                              ),
                              child: selectedImage != null
                                  ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(selectedImage!, fit: BoxFit.cover))
                                  : (selectedPhotoPath != null && File(selectedPhotoPath!).existsSync())
                                  ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(File(selectedPhotoPath!), fit: BoxFit.cover))
                                  : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_photo_alternate_rounded, color: primary, size: 28),
                                  const SizedBox(height: 4),
                                  Text(
                                    _t('Tap to add photo', 'تصویر شامل کرنے کے لیے ٹیپ کریں', 'Photo add karne ke liye tap karein'),
                                    style: TextStyle(fontSize: 11, color: primary),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Notes Field with hint
                          TextField(
                            controller: notesController,
                            maxLines: 3,
                            textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                            decoration: InputDecoration(
                              labelText: _t('Notes', 'نوٹس', 'Notes'),
                              hintText: _t('Add any additional information...', 'کوئی اضافی معلومات شامل کریں...', 'Koi extra malumat shamil karein...'),
                              hintStyle: TextStyle(fontSize: 11, color: Colors.grey[400]),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Save Button
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton.icon(
                              onPressed: () async => _saveJob(
                                job, selectedFarmerId, acresController, rateController, selectedCrop,
                                fuelLitersController, fuelPriceController, partsCostController,
                                otherExpenseController, assignedWorkers, selectedStatus, selectedImage,
                                selectedPhotoPath, jobDate, jobStartDate, jobEndDate, notesController,
                                totalWorkerWages,
                              ),
                              icon: const Icon(Icons.save_rounded, size: 18),
                              label: Text(
                                _t('Save Job', 'کام محفوظ کریں', 'Kaam Save Karein'),
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                              ),
                              style: ElevatedButton.styleFrom(
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        });
      },
    );
  }

  Widget _buildDateField(BuildContext context, String label, DateTime initialDate, Function(DateTime) onSelected, bool isDark, Color primary) {
    return GestureDetector(
      onTap: () async {
        final picked = await _selectDate(context, initialDate);
        if (picked != null) onSelected(picked);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today_rounded, size: 14, color: primary),
            const SizedBox(width: 8),
            Text(
              _formatDate(initialDate),
              style: TextStyle(fontSize: 12, color: isDark ? Colors.white : Colors.black),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveJob(
      Job? job, String? selectedFarmerId, TextEditingController acresController,
      TextEditingController rateController, String selectedCrop,
      TextEditingController fuelLitersController, TextEditingController fuelPriceController,
      TextEditingController partsCostController, TextEditingController otherExpenseController,
      List<Map<String, dynamic>> assignedWorkers, String selectedStatus, File? selectedImage,
      String? selectedPhotoPath, DateTime jobDate, DateTime? jobStartDate, DateTime? jobEndDate,
      TextEditingController notesController, double totalWorkerWages,
      ) async {
    if (selectedFarmerId == null) { _showSnackBar(_t('Select farmer', 'کسان منتخب کریں', 'Kisan select karein'), isError: true); return; }
    if (acresController.text.isEmpty) { _showSnackBar(_t('Enter acres', 'ایکڑ درج کریں', 'Acre darj karein'), isError: true); return; }
    if (rateController.text.isEmpty) { _showSnackBar(_t('Enter rate', 'فی ایکڑ قیمت درج کریں', 'Rate darj karein'), isError: true); return; }

    final acresVal = double.tryParse(acresController.text) ?? 0;
    final rateVal = double.tryParse(rateController.text) ?? 0;
    final totalIncomeVal = acresVal * rateVal;
    final fuelLitersVal = double.tryParse(fuelLitersController.text) ?? 0;
    final fuelPriceVal = double.tryParse(fuelPriceController.text) ?? 0;
    final fuelCostVal = fuelLitersVal * fuelPriceVal;
    final partsCostVal = double.tryParse(partsCostController.text) ?? 0;
    final otherExpenseVal = double.tryParse(otherExpenseController.text) ?? 0;
    final totalExpenseVal = fuelCostVal + totalWorkerWages + partsCostVal + otherExpenseVal;
    final netProfitVal = totalIncomeVal - totalExpenseVal;

    if (job == null) {
      final jobId = await appDatabase.insertJob(JobsCompanion(
        userPhone: Value(_userPhone),
        farmerId: Value(int.parse(selectedFarmerId!)),
        cropType: Value(selectedCrop),
        acres: Value(acresVal),
        ratePerAcre: Value(rateVal),
        totalIncome: Value(totalIncomeVal),
        fuelLiters: Value(fuelLitersVal),
        fuelPricePerLiter: Value(fuelPriceVal),
        fuelCost: Value(fuelCostVal),
        workerWages: Value(totalWorkerWages),
        partsCost: Value(partsCostVal),
        otherExpenses: Value(otherExpenseVal),
        totalExpense: Value(totalExpenseVal),
        netProfit: Value(netProfitVal),
        status: Value(selectedStatus),
        photoPath: Value(selectedImage?.path ?? selectedPhotoPath),
        notes: Value(notesController.text),
        jobDate: Value(jobDate),
        jobStartDate: Value(jobStartDate),
        jobEndDate: Value(jobEndDate),
      ));
      for (var w in assignedWorkers) {
        await appDatabase.insertJobWorker(JobWorkersCompanion(
          jobId: Value(jobId),
          workerId: Value(w['id']),
          daysWorked: Value(w['days'].toInt()),
          wagesAmount: Value(w['days'] * w['dailyWage']),
        ));
      }
    } else {
      await appDatabase.updateJob(JobsCompanion(
        id: Value(job.id),
        userPhone: Value(_userPhone),
        farmerId: Value(int.parse(selectedFarmerId!)),
        cropType: Value(selectedCrop),
        acres: Value(acresVal),
        ratePerAcre: Value(rateVal),
        totalIncome: Value(totalIncomeVal),
        fuelLiters: Value(fuelLitersVal),
        fuelPricePerLiter: Value(fuelPriceVal),
        fuelCost: Value(fuelCostVal),
        workerWages: Value(totalWorkerWages),
        partsCost: Value(partsCostVal),
        otherExpenses: Value(otherExpenseVal),
        totalExpense: Value(totalExpenseVal),
        netProfit: Value(netProfitVal),
        status: Value(selectedStatus),
        photoPath: Value(selectedImage?.path ?? selectedPhotoPath),
        notes: Value(notesController.text),
        jobDate: Value(jobDate),
        jobStartDate: Value(jobStartDate),
        jobEndDate: Value(jobEndDate),
      ));
      await appDatabase.deleteJobWorkers(job.id);
      for (var w in assignedWorkers) {
        await appDatabase.insertJobWorker(JobWorkersCompanion(
          jobId: Value(job.id),
          workerId: Value(w['id']),
          daysWorked: Value(w['days'].toInt()),
          wagesAmount: Value(w['days'] * w['dailyWage']),
        ));
      }
    }
    if (mounted) { Navigator.pop(context); _showSnackBar(_t('Job saved!', 'کام محفوظ ہو گیا!', 'Kaam save ho gaya!')); _refreshData(); }
  }

  // ========== WORKER SELECTION DIALOGS ==========
  void _showWorkerSelectionDialog(
      BuildContext context,
      StateSetter setModalState,
      List<Map<String, dynamic>> currentWorkers,
      Function(List<Map<String, dynamic>>, double) onWorkersAssigned,
      bool isDark,
      Color primary,
      ) async {
    final allWorkers = await appDatabase.getAllWorkers(_userPhone);
    List<Map<String, dynamic>> tempWorkers = List.from(currentWorkers);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return Directionality(
              textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
              child: Container(
                height: MediaQuery.of(ctx).size.height * 0.6,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  children: [
                    Center(
                      child: Container(
                        margin: const EdgeInsets.only(top: 12),
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        _t('Assign Workers', 'مزدور شامل کریں', 'Mazdoor Shamil Karein'),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            if (tempWorkers.isEmpty)
                              Center(
                                child: Text(
                                  _t('No workers assigned', 'کوئی مزدور نہیں', 'Koi mazdoor nahi'),
                                  style: TextStyle(color: Colors.grey[500]),
                                ),
                              )
                            else
                              ...tempWorkers.asMap().entries.map((entry) {
                                final idx = entry.key;
                                final w = entry.value;
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 35,
                                        height: 35,
                                        decoration: BoxDecoration(
                                          color: primary.withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Icon(Icons.person, color: primary, size: 18),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(w['name'], style: const TextStyle(fontWeight: FontWeight.w600)),
                                            Text(
                                              '${w['days']} days × Rs ${w['dailyWage'].toStringAsFixed(0)}',
                                              style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        'Rs ${(w['days'] * w['dailyWage']).toStringAsFixed(0)}',
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                                        onPressed: () => setState(() => tempWorkers.removeAt(idx)),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: () => _showAddWorkerDialog(ctx, setState, tempWorkers, allWorkers, isDark, primary),
                              icon: const Icon(Icons.add),
                              label: Text(_t('Add Worker', 'مزدور شامل کریں', 'Mazdoor Shamil Karein')),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primary,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        border: Border(top: BorderSide(color: Colors.grey.withValues(alpha: 0.2))),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: Text(_t('Cancel', 'منسوخ', 'Cancel')),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                double totalWages = 0;
                                for (var w in tempWorkers) {
                                  totalWages += (w['days'] as double) * (w['dailyWage'] as double);
                                }
                                onWorkersAssigned(tempWorkers, totalWages);
                                Navigator.pop(ctx);
                              },
                              child: Text(_t('Save', 'محفوظ', 'Save')),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showAddWorkerDialog(
      BuildContext ctx,
      StateSetter setState,
      List<Map<String, dynamic>> tempWorkers,
      List<Worker> allWorkers,
      bool isDark,
      Color primary,
      ) async {
    if (allWorkers.isEmpty) {
      _showSnackBar(_t('No workers found', 'کوئی مزدور نہیں', 'Koi mazdoor nahi'), isError: true);
      return;
    }

    double days = 1;
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            Worker? selectedWorker;
            double dailyWage = 0;
            return Directionality(
              textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      _t('Add Worker', 'مزدور شامل کریں', 'Mazdoor Shamil Karein'),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 20),
                    DropdownButtonFormField<int>(
                      decoration: InputDecoration(
                        labelText: _t('Select Worker', 'مزدور چنیں', 'Mazdoor Chunein'),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      items: allWorkers.map((w) {
                        return DropdownMenuItem(
                          value: w.id,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(w.name),
                              Text(
                                'Rs ${w.seasonalWageTotal} - ${w.seasonStart != null ? _formatDate(w.seasonStart!) : '?'} to ${w.seasonEnd != null ? _formatDate(w.seasonEnd!) : '?'}',
                                style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        selectedWorker = allWorkers.firstWhere((w) => w.id == val);
                        dailyWage = _calculateWorkerDailyWage(selectedWorker!);
                        setDialogState(() {});
                      },
                    ),
                    if (selectedWorker != null && dailyWage > 0) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Text(
                              _t('Daily Wage: Rs ', 'یومیہ اجرت: ', 'Daily Wage: Rs '),
                              style: const TextStyle(fontWeight: FontWeight.w500),
                            ),
                            Text(
                              dailyWage.toStringAsFixed(0),
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    TextField(
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: _t('Number of Days', 'دنوں کی تعداد', 'Days Count'),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onChanged: (val) => days = double.tryParse(val) ?? 1,
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(dialogCtx),
                            child: Text(_t('Cancel', 'منسوخ', 'Cancel')),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              if (selectedWorker != null && dailyWage > 0) {
                                setState(() {
                                  tempWorkers.add({
                                    'id': selectedWorker!.id,
                                    'name': selectedWorker!.name,
                                    'dailyWage': dailyWage,
                                    'days': days,
                                  });
                                });
                                Navigator.pop(dialogCtx);
                              } else {
                                _showSnackBar(_t('Select worker', 'مزدور منتخب کریں', 'Mazdoor select karein'), isError: true);
                              }
                            },
                            child: Text(_t('Add', 'شامل کریں', 'Add')),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<List<Map<String, dynamic>>> _loadJobWorkers(int jobId) async {
    final jobWorkers = await appDatabase.getJobWorkers(jobId);
    List<Map<String, dynamic>> workers = [];
    for (var jw in jobWorkers) {
      final worker = await _getWorkerById(jw.workerId);
      if (worker != null) {
        workers.add({
          'id': jw.workerId,
          'name': worker.name,
          'dailyWage': _calculateWorkerDailyWage(worker),
          'days': jw.daysWorked.toDouble(),
        });
      }
    }
    return workers;
  }

  Future<Worker?> _getWorkerById(int id) async {
    try {
      final workers = await appDatabase.getAllWorkers(_userPhone);
      return workers.firstWhere((w) => w.id == id);
    } catch (e) {
      return null;
    }
  }

  // ========== DELETE JOB ==========
  void _deleteJob(Job job) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_t('Delete Job', 'کام حذف کریں', 'Kaam Hatao')),
        content: Text(_t('Are you sure?', 'کیا آپ یقین رکھتے ہیں؟', 'Kya aap sure hain?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_t('Cancel', 'منسوخ', 'Cancel'))),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), style: ElevatedButton.styleFrom(backgroundColor: Colors.red), child: Text(_t('Delete', 'حذف کریں', 'Delete'))),
        ],
      ),
    );
    if (confirm == true) {
      try {
        _lastDeletedJob = job;
        _lastDeletedJobWorkers = await appDatabase.getJobWorkers(job.id);
        await appDatabase.deleteJob(job.id);
        if (mounted) {
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${_t('Job deleted', 'کام حذف ہو گیا', 'Kaam delete ho gaya')}: ${_getCropName(job.cropType)}'),
              action: SnackBarAction(label: _t('UNDO', 'واپس', 'UNDO'), onPressed: () => _undoJobDelete()),
              duration: const Duration(seconds: 5),
            ),
          );
          _undoTimer = Timer(const Duration(seconds: 5), () { _lastDeletedJob = null; _lastDeletedJobWorkers = null; });
        }
      } catch (e) { _showSnackBar(_t('Error', 'خرابی', 'Error'), isError: true); }
    }
  }

  void _undoJobDelete() async {
    if (_lastDeletedJob == null) return;
    try {
      final newJobId = await appDatabase.insertJob(JobsCompanion(
        userPhone: Value(_userPhone),
        farmerId: Value(_lastDeletedJob!.farmerId),
        cropType: Value(_lastDeletedJob!.cropType),
        acres: Value(_lastDeletedJob!.acres),
        ratePerAcre: Value(_lastDeletedJob!.ratePerAcre),
        totalIncome: Value(_lastDeletedJob!.totalIncome),
        fuelLiters: Value(_lastDeletedJob!.fuelLiters),
        fuelPricePerLiter: Value(_lastDeletedJob!.fuelPricePerLiter),
        fuelCost: Value(_lastDeletedJob!.fuelCost),
        workerWages: Value(_lastDeletedJob!.workerWages),
        partsCost: Value(_lastDeletedJob!.partsCost),
        otherExpenses: Value(_lastDeletedJob!.otherExpenses),
        totalExpense: Value(_lastDeletedJob!.totalExpense),
        netProfit: Value(_lastDeletedJob!.netProfit),
        status: Value(_lastDeletedJob!.status),
        photoPath: Value(_lastDeletedJob!.photoPath),
        notes: Value(_lastDeletedJob!.notes),
        jobDate: Value(_lastDeletedJob!.jobDate),
        jobStartDate: Value(_lastDeletedJob!.jobStartDate),
        jobEndDate: Value(_lastDeletedJob!.jobEndDate),
      ));
      if (_lastDeletedJobWorkers != null) {
        for (final jw in _lastDeletedJobWorkers!) {
          await appDatabase.insertJobWorker(JobWorkersCompanion(
            jobId: Value(newJobId),
            workerId: Value(jw.workerId),
            daysWorked: Value(jw.daysWorked),
            wagesAmount: Value(jw.wagesAmount),
          ));
        }
      }
      _showSnackBar(_t('Job restored!', 'کام واپس آ گیا!', 'Kaam wapas aa gaya!'));
      _refreshData();
    } catch (e) { _showSnackBar(_t('Error restoring', 'واپسی میں خرابی', 'Error restoring'), isError: true); }
    _lastDeletedJob = null; _lastDeletedJobWorkers = null; _undoTimer?.cancel();
  }

  Widget _buildSectionTitle(String title, bool isDark) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: isDark ? Colors.white70 : Colors.grey[700],
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String hint,
    required bool isDark,
    required Color primary,
    bool isNumber = false,
    Function(String)? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: isDark ? Colors.white70 : Colors.grey[600],
          ),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          onChanged: onChanged,
          textAlign: isUrdu ? TextAlign.right : TextAlign.left,
          decoration: InputDecoration(
            prefixIcon: isUrdu ? null : Icon(icon, size: 16, color: primary),
            suffixIcon: isUrdu ? Icon(icon, size: 16, color: primary) : null,
            hintText: hint,
            filled: true,
            fillColor: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
        ),
      ],
    );
  }

  Color _statusColor(String status) {
    if (status == 'completed') return Colors.green;
    if (status == 'in_progress') return Colors.orange;
    return Colors.grey;
  }

  Widget _infoChip(IconData icon, String text, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: Colors.grey[500]),
          const SizedBox(width: 4),
          Text(text, style: const TextStyle(fontSize: 9)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
              textAlign: isUrdu ? TextAlign.right : TextAlign.left,
              decoration: InputDecoration(
                hintText: _t('Search jobs by crop or farmer...', 'فصل یا کسان کے نام سے تلاش کریں...', 'Fasal ya kisan ke naam se talash karein...'),
                prefixIcon: isUrdu ? null : const Icon(Icons.search_rounded),
                suffixIcon: isUrdu ? const Icon(Icons.search_rounded) : null,
                filled: true,
                fillColor: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
          ),
          // Jobs List
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refreshData,
              child: _userPhone.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : StreamBuilder<List<Farmer>>(
                stream: appDatabase.watchAllFarmers(_userPhone),
                builder: (context, farmerSnap) {
                  final farmers = farmerSnap.data ?? [];
                  return StreamBuilder<List<Job>>(
                    stream: appDatabase.watchAllJobs(_userPhone),
                    builder: (context, jobSnap) {
                      if (jobSnap.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      var jobs = jobSnap.data ?? [];
                      if (_searchQuery.isNotEmpty) {
                        jobs = jobs.where((j) {
                          final cropMatch = _getCropName(j.cropType).toLowerCase().contains(_searchQuery);
                          final farmer = farmers.firstWhere((f) => f.id == j.farmerId, orElse: () => Farmer(id: 0, userPhone: '', name: '', phone: '', address: '', cnic: '', totalCredit: 0, totalDebit: 0, createdAt: DateTime.now()));
                          return cropMatch || farmer.name.toLowerCase().contains(_searchQuery);
                        }).toList();
                      }
                      if (jobs.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.agriculture_outlined, size: 60, color: Colors.grey[400]),
                              const SizedBox(height: 12),
                              Text(
                                _t('No jobs found', 'کوئی کام نہیں ملا', 'Koi kaam nahi mila'),
                                style: TextStyle(color: Colors.grey[500]),
                              ),
                            ],
                          ),
                        );
                      }
                      return ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: jobs.length,
                        itemBuilder: (context, index) {
                          final job = jobs[index];
                          final farmer = farmers.firstWhere(
                                (f) => f.id == job.farmerId,
                            orElse: () => Farmer(
                              id: 0,
                              userPhone: '',
                              name: _t('Unknown', 'نامعلوم', 'Unknown'),
                              phone: '',
                              address: '',
                              cnic: '',
                              totalCredit: 0,
                              totalDebit: 0,
                              createdAt: DateTime.now(),
                            ),
                          );
                          return Dismissible(
                            key: Key(job.id.toString()),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 16),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.delete_rounded, color: Colors.white, size: 22),
                                  SizedBox(height: 4),
                                  Text('Delete', style: TextStyle(color: Colors.white, fontSize: 10)),
                                ],
                              ),
                            ),
                            confirmDismiss: (_) async {
                              _deleteJob(job);
                              return false;
                            },
                            child: GestureDetector(
                              onTap: () async {
                                final allWorkers = await appDatabase.getAllWorkers(_userPhone);
                                final jobWorkers = await appDatabase.getJobWorkers(job.id);
                                _showJobDetails(job, farmer, allWorkers, jobWorkers);
                              },
                              child: Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                child: Column(
                                  children: [
                                    if (job.photoPath != null && File(job.photoPath!).existsSync())
                                      ClipRRect(
                                        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                                        child: Image.file(
                                          File(job.photoPath!),
                                          height: 100,
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.all(8),
                                                decoration: BoxDecoration(
                                                  color: primary.withValues(alpha: 0.1),
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                child: Icon(Icons.agriculture_rounded, color: primary, size: 18),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      _getCropName(job.cropType),
                                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                                    ),
                                                    Text(
                                                      farmer.name,
                                                      style: const TextStyle(fontSize: 11),
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                    Text(
                                                      _formatDate(job.jobDate),
                                                      style: TextStyle(fontSize: 9, color: Colors.grey[500]),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: _statusColor(job.status).withValues(alpha: 0.1),
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                child: Text(
                                                  _getStatusText(job.status),
                                                  style: TextStyle(
                                                    fontSize: 9,
                                                    fontWeight: FontWeight.w600,
                                                    color: _statusColor(job.status),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              _infoChip(Icons.crop_square_rounded, '${job.acres.toStringAsFixed(1)}a', isDark),
                                              const SizedBox(width: 6),
                                              _infoChip(Icons.local_gas_station_rounded, '${job.fuelLiters.toStringAsFixed(0)}L', isDark),
                                              const Spacer(),
                                              Text(
                                                'Rs ${job.netProfit.toStringAsFixed(0)}',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 12,
                                                  color: job.netProfit >= 0 ? Colors.green : Colors.red,
                                                ),
                                              ),
                                            ],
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
                      );
                    },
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
          onPressed: () async {
            final farmers = await appDatabase.getAllFarmers(_userPhone);
            _showAddJobDialog(farmers);
          },
          icon: const Icon(Icons.add_rounded),
          label: Text(_t('Add Job', 'کام شامل کریں', 'Kaam Shamil Karein')),
          backgroundColor: primary,
          foregroundColor: Colors.white,
        ),
      ),
    );
  }
}