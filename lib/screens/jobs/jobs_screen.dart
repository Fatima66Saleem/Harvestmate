import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart' show Value, InsertMode;
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../db/database.dart';
import '../../utils/pdf_export_helper.dart';
import '../../utils/language_manager.dart';
import '../../widgets/voice_text_field.dart';
import '../../utils/data_sync_notifier.dart';
import '../../utils/person_photo_helper.dart';
import '../../db/database_instance.dart';
import '../../utils/auth_session.dart';
import '../../utils/call_helper.dart';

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
    'Wheat',
    'Rice',
    'Cotton',
    'Sugarcane',
    'Corn',
    'Sunflower',
    'Other',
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
    _fabAnim = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _fabController, curve: Curves.easeOut));
    _fabController.forward();
  }

  void _onLanguageChange() {
    if (mounted) setState(() => _selectedLang = languageNotifier.value);
  }

  Future<void> _loadUserPhone() async {
    final phone = await AuthSession.operatorPhoneKey();
    if (mounted) setState(() => _userPhone = phone);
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
        case 'Wheat':
          return 'گندم';
        case 'Rice':
          return 'چاول';
        case 'Cotton':
          return 'کپاس';
        case 'Sugarcane':
          return 'گنا';
        case 'Corn':
          return 'مکئی';
        case 'Sunflower':
          return 'سورج مکھی';
        default:
          return enName;
      }
    } else if (_selectedLang == 'roman') {
      switch (enName) {
        case 'Wheat':
          return 'Gandum';
        case 'Rice':
          return 'Chawal';
        case 'Cotton':
          return 'Kapas';
        case 'Sugarcane':
          return 'Ganna';
        case 'Corn':
          return 'Makai';
        case 'Sunflower':
          return 'Suraj Mukhi';
        default:
          return enName;
      }
    }
    return enName;
  }

  String _getStatusText(String status) {
    if (status == 'completed') return _t('Completed', 'مکمل', 'Mukammal');
    if (status == 'in_progress') return _t('In Progress', 'جاری', 'Jari');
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

  void _copyToClipboard(String text, String message) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
        ),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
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
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
        ),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<DateTime?> _selectDate(
    BuildContext context,
    DateTime initialDate,
  ) async {
    return await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
  }

  double _calculateWorkerDailyWage(Worker worker) {
    if (worker.seasonStart != null &&
        worker.seasonEnd != null &&
        worker.seasonalWageTotal > 0) {
      int seasonDays =
          worker.seasonEnd!.difference(worker.seasonStart!).inDays + 1;
      if (seasonDays > 0) return worker.seasonalWageTotal / seasonDays;
    }
    return worker.seasonalWageTotal / 30;
  }

  Future<void> _shareWhatsAppInvoice(
    Job job,
    Farmer farmer,
    String cropName,
  ) async {
    final phone = farmer.phone.replaceAll(RegExp(r'[^\d+]'), '');

    final message =
        '''
*HarvestMate Invoice* 🧾

*Farmer:* ${farmer.name}
*Crop:* $cropName
*Date:* ${_formatDate(job.jobDate)}

*Details:*
- Acres: ${job.acres.toStringAsFixed(1)}
- Rate/Acre: Rs ${job.ratePerAcre.toStringAsFixed(0)}
------------------------
*Total Bill:* Rs ${job.totalIncome.toStringAsFixed(0)}
------------------------
*Status:* ${job.status.toUpperCase()}

Thank you for choosing HarvestMate!
''';

    final encodedMessage = Uri.encodeComponent(message);
    final url = Uri.parse('whatsapp://send?phone=$phone&text=$encodedMessage');

    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      _showSnackBar(
        _t(
          'Could not open WhatsApp',
          'واٹس ایپ نہیں کھل سکا',
          'WhatsApp nahi khul saka',
        ),
        isError: true,
      );
    }
  }

  Future<void> _generatePdfReport(
    Job job,
    Farmer farmer,
    List<Worker> allWorkers,
    List<JobWorker> jobWorkers,
  ) async {
    final cropName = _getCropName(job.cropType);
    await PdfExportHelper.exportJobInvoice(
      job,
      farmer,
      allWorkers,
      jobWorkers,
      cropName,
      _userPhone,
    );
  }

  void _showEditJobDialog(
    Job job,
    Farmer farmer,
    List<JobWorker> jobWorkers,
    List<Worker> allWorkers,
  ) async {
    final farmers = await appDatabase.getAllFarmers(_userPhone);
    _showAddJobDialog(
      farmers,
      job: job,
      existingJobWorkers: jobWorkers,
      allWorkers: allWorkers,
    );
  }

  void _showJobDetails(
    Job job,
    Farmer farmer,
    List<Worker> allWorkers,
    List<JobWorker> jobWorkers,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final profit = job.netProfit;
    final isProfit = profit >= 0;
    final displayPhone = _formatPhoneForDisplay(farmer.phone);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Directionality(
        textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: DraggableScrollableSheet(
          initialChildSize: 0.9,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    width: 50,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scrollController,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _buildDetailHeader(
                            job,
                            farmer,
                            displayPhone,
                            isProfit,
                            isDark,
                          ),
                          const SizedBox(height: 12),
                          _buildFarmerInfoCard(farmer, displayPhone, isDark),
                          const SizedBox(height: 12),
                          if (job.photoPath != null &&
                              job.photoPath!.isNotEmpty)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: job.photoPath!.startsWith('http')
                                  ? Image.network(
                                      job.photoPath!,
                                      height: 150,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              const SizedBox.shrink(),
                                    )
                                  : File(job.photoPath!).existsSync()
                                  ? Image.file(
                                      File(job.photoPath!),
                                      height: 150,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          const SizedBox(height: 12),
                          _buildDetailStats(job, profit, isProfit, isDark),
                          const SizedBox(height: 12),
                          if (jobWorkers.isNotEmpty)
                            _buildWorkerDetailsSection(
                              jobWorkers,
                              allWorkers,
                              isDark,
                            ),
                          const SizedBox(height: 16),
                          _buildDetailButtons(
                            job,
                            farmer,
                            allWorkers,
                            jobWorkers,
                            isDark,
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildFarmerInfoCard(Farmer farmer, String displayPhone, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1E1E1E), const Color(0xFF2A2A2A)]
              : [Colors.white, const Color(0xFFF8F9FA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF2E7D32).withAlpha(51)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PersonPhotoHelper.avatar(
                photoPath: farmer.photoPath,
                name: farmer.name,
                color: const Color(0xFF2E7D32),
                size: 44,
                fontSize: 18,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _t(
                    'Farmer Information',
                    'کسان کی معلومات',
                    'Kisan Ki Malumat',
                  ),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF2E7D32),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => _copyToClipboard(
              farmer.name,
              _t('Name copied', 'نام کاپی ہو گیا', 'Naam copy ho gaya'),
            ),
            child: Row(
              children: [
                Text(
                  '${_t('Name', 'نام', 'Name')}: ',
                  style: const TextStyle(fontSize: 13),
                ),
                Expanded(
                  child: Text(
                    farmer.name,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
                Icon(Icons.copy, size: 16, color: Colors.grey[500]),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => CallHelper.makeDirectCall(
                      '+92$displayPhone',
                      context: context,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.phone, size: 16, color: Colors.green),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          GestureDetector(
            onTap: () => _copyToClipboard(
              '+92$displayPhone',
              _t('Phone copied', 'فون کاپی ہو گیا', 'Phone copy ho gaya'),
            ),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                children: [
                  Text(
                    '${_t('Phone', 'فون', 'Phone')}: +92 ',
                    style: const TextStyle(fontSize: 13),
                  ),
                  Expanded(
                    child: Text(
                      displayPhone,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  Icon(Icons.copy, size: 16, color: Colors.grey[500]),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => CallHelper.makeDirectCall(
                      '+92$displayPhone',
                      context: context,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.phone, size: 16, color: Colors.green),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (farmer.address.isNotEmpty) ...[
            const SizedBox(height: 4),
            GestureDetector(
              onTap: () => _copyToClipboard(
                farmer.address,
                _t('Address copied', 'پتہ کاپی ہو گیا', 'Pata copy ho gaya'),
              ),
              child: Row(
                children: [
                  Text(
                    '${_t('Address', 'پتہ', 'Address')}: ',
                    style: const TextStyle(fontSize: 13),
                  ),
                  Expanded(
                    child: Text(
                      farmer.address,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  Icon(Icons.copy, size: 16, color: Colors.grey[500]),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => CallHelper.makeDirectCall(
                      '+92$displayPhone',
                      context: context,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.phone, size: 16, color: Colors.green),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailHeader(
    Job job,
    Farmer farmer,
    String displayPhone,
    bool isProfit,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1E1E1E), const Color(0xFF2A2A2A)]
              : [Colors.white, const Color(0xFFF8F9FA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (isProfit ? Colors.green : Colors.red).withAlpha(51),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: (isProfit ? Colors.green : Colors.red).withAlpha(25),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.agriculture_rounded,
              color: isProfit ? Colors.green : Colors.red,
              size: 26,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getCropName(job.cropType),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                ),
                Text(
                  farmer.name,
                  style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                ),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 12,
                      color: Colors.grey[500],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _formatDate(job.jobDate),
                      style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _statusColor(job.status).withAlpha(25),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _getStatusText(job.status),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: _statusColor(job.status),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailStats(Job job, double profit, bool isProfit, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1E1E1E), const Color(0xFF2A2A2A)]
              : [Colors.white, const Color(0xFFF8F9FA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.withAlpha(25)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _detailCard(
                  title: _t('Acres', 'ایکڑ', 'Acre'),
                  value: job.acres.toStringAsFixed(1),
                  color: Colors.blue,
                  icon: Icons.crop_square_rounded,
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _detailCard(
                  title: _t('Rate/Acre', 'فی ایکڑ قیمت', 'Rate/Acre'),
                  value: 'Rs ${job.ratePerAcre.toStringAsFixed(0)}',
                  color: Colors.blue,
                  icon: Icons.payments_rounded,
                  isDark: isDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isProfit
                  ? Colors.green.withAlpha(25)
                  : Colors.red.withAlpha(25),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isProfit
                    ? Colors.green.withAlpha(76)
                    : Colors.red.withAlpha(76),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      isProfit
                          ? Icons.trending_up_rounded
                          : Icons.trending_down_rounded,
                      color: isProfit ? Colors.green : Colors.red,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _t('Net Profit', 'خالص منافع', 'Net Munafa'),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                Text(
                  'Rs ${profit.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isProfit ? Colors.green : Colors.red,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _detailCard(
                  title: _t('Total Income', 'کل آمدن', 'Total Aamdani'),
                  value: 'Rs ${job.totalIncome.toStringAsFixed(0)}',
                  color: Colors.green,
                  icon: Icons.arrow_upward_rounded,
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _detailCard(
                  title: _t('Total Expense', 'کل خرچہ', 'Total Kharcha'),
                  value: 'Rs ${job.totalExpense.toStringAsFixed(0)}',
                  color: Colors.red,
                  icon: Icons.arrow_downward_rounded,
                  isDark: isDark,
                ),
              ),
            ],
          ),
          if (job.jobStartDate != null || job.jobEndDate != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _detailCard(
                    title: _t('Start Date', 'شروع تاریخ', 'Start Date'),
                    value: job.jobStartDate != null
                        ? _formatDate(job.jobStartDate!)
                        : '-',
                    color: Colors.orange,
                    icon: Icons.play_arrow_rounded,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _detailCard(
                    title: _t('End Date', 'ختم تاریخ', 'End Date'),
                    value: job.jobEndDate != null
                        ? _formatDate(job.jobEndDate!)
                        : '-',
                    color: Colors.orange,
                    icon: Icons.stop_rounded,
                    isDark: isDark,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWorkerDetailsSection(
    List<JobWorker> jobWorkers,
    List<Worker> allWorkers,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF1E1E1E), const Color(0xFF2A2A2A)]
              : [Colors.white, const Color(0xFFF8F9FA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.withAlpha(25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.people_rounded,
                size: 18,
                color: const Color(0xFF2E7D32),
              ),
              const SizedBox(width: 8),
              Text(
                _t('Workers', 'مزدور', 'Mazdoor'),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF2E7D32),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...jobWorkers.map((jw) {
            final worker = allWorkers.firstWhere(
              (w) => w.id == jw.workerId,
              orElse: () => allWorkers.first,
            );
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF2A2A2A)
                    : const Color(0xFFF5F5F5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  PersonPhotoHelper.avatar(
                    photoPath: worker.photoPath,
                    name: worker.name,
                    color: const Color(0xFF2E7D32),
                    size: 32,
                    fontSize: 14,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      worker.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Text(
                    '${jw.daysWorked} ${_t('days', 'دن', 'din')}',
                    style: TextStyle(color: Colors.grey[500], fontSize: 11),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Rs ${jw.wagesAmount.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildDetailButtons(
    Job job,
    Farmer farmer,
    List<Worker> allWorkers,
    List<JobWorker> jobWorkers,
    bool isDark,
  ) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _shareWhatsAppInvoice(
                  job,
                  farmer,
                  _getCropName(job.cropType),
                ),
                icon: const Icon(Icons.send_rounded, size: 18),
                label: const Text('WhatsApp'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () =>
                    _generatePdfReport(job, farmer, allWorkers, jobWorkers),
                icon: const Icon(Icons.picture_as_pdf, size: 18),
                label: Text(
                  _t('PDF Invoice', 'پی ڈی ایف انوائس', 'PDF Invoice'),
                  style: const TextStyle(fontSize: 12),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () =>
                    _showEditJobDialog(job, farmer, jobWorkers, allWorkers),
                icon: const Icon(Icons.edit_rounded, size: 18),
                label: Text(
                  _t('Edit', 'ترمیم', 'Edit'),
                  style: const TextStyle(fontSize: 13),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.blue,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded, size: 18),
                label: Text(
                  _t('Close', 'بند کریں', 'Band Karein'),
                  style: const TextStyle(fontSize: 13),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _detailCard({
    required String title,
    required String value,
    required Color color,
    required IconData icon,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 12, color: color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  void _showAddJobDialog(
    List<Farmer> farmers, {
    Job? job,
    List<JobWorker>? existingJobWorkers,
    List<Worker>? allWorkers,
  }) async {
    String? selectedFarmerId = job?.farmerId.toString();
    final acresController = TextEditingController(
      text: job != null ? job.acres.toStringAsFixed(1) : '',
    );
    final fuelLitersController = TextEditingController(
      text: job != null ? job.fuelLiters.toStringAsFixed(1) : '',
    );
    final rateController = TextEditingController(
      text: job != null ? job.ratePerAcre.toStringAsFixed(0) : '',
    );
    final fuelPriceController = TextEditingController(
      text: job != null ? job.fuelPricePerLiter.toStringAsFixed(0) : '',
    );
    final otherExpenseController = TextEditingController(
      text: job != null ? job.otherExpenses.toStringAsFixed(0) : '',
    );
    final partsCostController = TextEditingController(
      text: job != null ? job.partsCost.toStringAsFixed(0) : '',
    );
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

    if (job != null && existingJobWorkers != null && allWorkers != null) {
      for (var jw in existingJobWorkers) {
        final workersMatches = allWorkers.where((w) => w.id == jw.workerId);
        if (workersMatches.isNotEmpty) {
          final worker = workersMatches.first;
          assignedWorkers.add({
            'id': jw.workerId,
            'name': worker.name,
            'dailyWage': _calculateWorkerDailyWage(worker),
            'days': jw.daysWorked.toDouble(),
          });
          totalWorkerWages += jw.wagesAmount;
        }
      }
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      enableDrag: true,
      isDismissible: true,
      useRootNavigator: true,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final primary = const Color(0xFF2E7D32);

        return StatefulBuilder(
          builder: (context, setModalState) {
            final acres = double.tryParse(acresController.text) ?? 0;
            final ratePerAcre = double.tryParse(rateController.text) ?? 0;
            final totalIncome = acres * ratePerAcre;
            final fuelLiters = double.tryParse(fuelLitersController.text) ?? 0;
            final fuelPrice = double.tryParse(fuelPriceController.text) ?? 0;
            final fuelCost = fuelLiters * fuelPrice;
            final partsCost = double.tryParse(partsCostController.text) ?? 0;
            final otherExpense =
                double.tryParse(otherExpenseController.text) ?? 0;
            final totalExpense =
                fuelCost + totalWorkerWages + partsCost + otherExpense;
            final netProfit = totalIncome - totalExpense;

            return Directionality(
              textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
              child: Container(
                height: MediaQuery.of(context).size.height * 0.9,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                ),
                child: Column(
                  children: [
                    Center(
                      child: Container(
                        margin: const EdgeInsets.only(top: 12),
                        width: 50,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: primary.withAlpha(25),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.agriculture_rounded,
                              color: primary,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              job == null
                                  ? _t(
                                      'Add New Job',
                                      'نیا کام شامل کریں',
                                      'Naya Kaam Shamil Karein',
                                    )
                                  : _t(
                                      'Edit Job',
                                      'کام تبدیل کریں',
                                      'Kaam Tabdeel Karein',
                                    ),
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF1A1A1A),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Farmer Selection
                            _buildSectionTitle(
                              _t(
                                'Select Farmer',
                                'کسان منتخب کریں',
                                'Kisan Select Karein',
                              ),
                              isDark,
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF2A2A2A)
                                    : const Color(0xFFF5F5F5),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: selectedFarmerId,
                                  isExpanded: true,
                                  hint: Text(
                                    _t(
                                      'Choose farmer',
                                      'کسان چنیں',
                                      'Kisan chunein',
                                    ),
                                    style: TextStyle(color: Colors.grey[500]),
                                  ),
                                  dropdownColor: isDark
                                      ? const Color(0xFF2A2A2A)
                                      : Colors.white,
                                  items: farmers
                                      .map(
                                        (f) => DropdownMenuItem(
                                          value: f.id.toString(),
                                          child: Row(
                                            children: [
                                              Icon(Icons.person, size: 16),
                                              const SizedBox(width: 8),
                                              Expanded(child: Text(f.name)),
                                            ],
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (val) => setModalState(
                                    () => selectedFarmerId = val,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Crop Type - Dropdown
                            _buildSectionTitle(
                              _t('Crop Type', 'فصل کی قسم', 'Fasal Ki Qisam'),
                              isDark,
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF2A2A2A)
                                    : const Color(0xFFF5F5F5),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: selectedCrop,
                                  isExpanded: true,
                                  icon: Icon(
                                    Icons.arrow_drop_down,
                                    color: primary,
                                  ),
                                  dropdownColor: isDark
                                      ? const Color(0xFF2A2A2A)
                                      : Colors.white,
                                  items: _cropTypes
                                      .map(
                                        (crop) => DropdownMenuItem(
                                          value: crop,
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.agriculture_rounded,
                                                size: 16,
                                                color: primary,
                                              ),
                                              const SizedBox(width: 8),
                                              Text(_getCropName(crop)),
                                            ],
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (val) =>
                                      setModalState(() => selectedCrop = val!),
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Acres & Rate Row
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
                                    label: _t(
                                      'Rate/Acre',
                                      'فی ایکڑ قیمت',
                                      'Rate/Acre',
                                    ),
                                    icon: Icons.payments_rounded,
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
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.green.withAlpha(25),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.green.withAlpha(76),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    _t(
                                      'Total Income',
                                      'کل آمدن',
                                      'Total Aamdani',
                                    ),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    'Rs ${totalIncome.toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Fuel Section
                            _buildSectionTitle(
                              _t('Fuel', 'ایندھن', 'Fuel'),
                              isDark,
                            ),
                            const SizedBox(height: 8),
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
                                    label: _t(
                                      'Price/Liter',
                                      'قیمت فی لیٹر',
                                      'Price/Liter',
                                    ),
                                    icon: Icons.payments_rounded,
                                    hint: '0',
                                    isDark: isDark,
                                    primary: primary,
                                    isNumber: true,
                                    onChanged: (_) => setModalState(() {}),
                                  ),
                                ),
                              ],
                            ),
                            if (fuelLiters > 0 && fuelPrice > 0) ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.blue.withAlpha(25),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _t(
                                        'Fuel Cost',
                                        'ایندھن کا خرچ',
                                        'Fuel Kharcha',
                                      ),
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    Text(
                                      'Rs ${fuelCost.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.blue,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 20),

                            // Workers Section
                            _buildSectionTitle(
                              _t('Workers', 'مزدور', 'Mazdoor'),
                              isDark,
                            ),
                            const SizedBox(height: 8),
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
                              icon: const Icon(
                                Icons.person_add_rounded,
                                size: 18,
                              ),
                              label: Text(
                                _t(
                                  'Assign Workers',
                                  'مزدور شامل کریں',
                                  'Mazdoor Shamil Karein',
                                ),
                                style: const TextStyle(fontSize: 14),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primary.withAlpha(25),
                                foregroundColor: primary,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                            if (assignedWorkers.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF2A2A2A)
                                      : const Color(0xFFF5F5F5),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          _t(
                                            'Total Wages',
                                            'کل اجرت',
                                            'Total Ujrat',
                                          ),
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                        Text(
                                          'Rs ${totalWorkerWages.toStringAsFixed(0)}',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                            color: primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    ...assignedWorkers.map(
                                      (w) => Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 6,
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(Icons.person, size: 14),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                w['name'],
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              '${w['days']} ${_t('days', 'دن', 'din')}',
                                              style: TextStyle(
                                                color: Colors.grey[500],
                                                fontSize: 11,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              'Rs ${(w['days'] * w['dailyWage']).toStringAsFixed(0)}',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 20),

                            // Parts & Other Expenses
                            _buildField(
                              controller: partsCostController,
                              label: _t(
                                'Parts Cost',
                                'پرزوں کا خرچ',
                                'Parts Cost',
                              ),
                              icon: Icons.build_rounded,
                              hint: '0',
                              isDark: isDark,
                              primary: primary,
                              isNumber: true,
                              onChanged: (_) => setModalState(() {}),
                            ),
                            const SizedBox(height: 16),
                            _buildField(
                              controller: otherExpenseController,
                              label: _t(
                                'Other Expenses',
                                'دیگر اخراجات',
                                'Other Expenses',
                              ),
                              icon: Icons.more_horiz_rounded,
                              hint: '0',
                              isDark: isDark,
                              primary: primary,
                              isNumber: true,
                              onChanged: (_) => setModalState(() {}),
                            ),
                            const SizedBox(height: 20),

                            // Profit Summary
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: netProfit >= 0
                                    ? Colors.green.withAlpha(25)
                                    : Colors.red.withAlpha(25),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: netProfit >= 0
                                      ? Colors.green.withAlpha(76)
                                      : Colors.red.withAlpha(76),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        _t(
                                          'Net Profit',
                                          'خالص منافع',
                                          'Net Munafa',
                                        ),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                        ),
                                      ),
                                      Text(
                                        'Rs ${netProfit.toStringAsFixed(0)}',
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: netProfit >= 0
                                              ? Colors.green
                                              : Colors.red,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 20),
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
                            const SizedBox(height: 20),

                            // Dates Section
                            _buildSectionTitle(
                              _t('Job Dates', 'کام کی تاریخیں', 'Job Dates'),
                              isDark,
                            ),
                            const SizedBox(height: 8),
                            _buildDateField(
                              context,
                              _t('Job Date', 'کام کی تاریخ', 'Job Date'),
                              jobDate,
                              (date) => setModalState(() => jobDate = date),
                              isDark,
                              primary,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _t(
                                          'Start Date',
                                          'شروع تاریخ',
                                          'Start Date',
                                        ),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: isDark
                                              ? Colors.white70
                                              : Colors.grey[700],
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      _buildDateField(
                                        context,
                                        '',
                                        jobStartDate ?? DateTime.now(),
                                        (date) => setModalState(
                                          () => jobStartDate = date,
                                        ),
                                        isDark,
                                        primary,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _t('End Date', 'ختم تاریخ', 'End Date'),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: isDark
                                              ? Colors.white70
                                              : Colors.grey[700],
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      _buildDateField(
                                        context,
                                        '',
                                        jobEndDate ?? DateTime.now(),
                                        (date) => setModalState(
                                          () => jobEndDate = date,
                                        ),
                                        isDark,
                                        primary,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),

                            // Status
                            _buildSectionTitle(
                              _t('Status', 'حالت', 'Status'),
                              isDark,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: ['pending', 'in_progress', 'completed']
                                  .map((status) {
                                    final isSelected = selectedStatus == status;
                                    final color = status == 'completed'
                                        ? Colors.green
                                        : (status == 'in_progress'
                                              ? Colors.orange
                                              : Colors.grey);
                                    return Expanded(
                                      child: GestureDetector(
                                        onTap: () => setModalState(
                                          () => selectedStatus = status,
                                        ),
                                        child: Container(
                                          margin: const EdgeInsets.only(
                                            right: 8,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? color.withAlpha(38)
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            border: Border.all(
                                              color: isSelected
                                                  ? color
                                                  : Colors.grey.withAlpha(76),
                                            ),
                                          ),
                                          child: Text(
                                            _getStatusText(status),
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: isSelected
                                                  ? color
                                                  : Colors.grey[500],
                                              fontWeight: isSelected
                                                  ? FontWeight.w600
                                                  : FontWeight.normal,
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  })
                                  .toList(),
                            ),
                            const SizedBox(height: 20),

                            // Photo Upload
                            GestureDetector(
                              onTap: () async {
                                final picker = ImagePicker();
                                final picked = await picker.pickImage(
                                  source: ImageSource.gallery,
                                  imageQuality: 70,
                                );
                                if (picked != null) {
                                  setModalState(
                                    () => selectedImage = File(picked.path),
                                  );
                                }
                              },
                              child: Container(
                                width: double.infinity,
                                height: 120,
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF2A2A2A)
                                      : const Color(0xFFF5F5F5),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: primary.withAlpha(76),
                                  ),
                                ),
                                child: selectedImage != null
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Image.file(
                                          selectedImage!,
                                          fit: BoxFit.cover,
                                        ),
                                      )
                                    : (selectedPhotoPath != null &&
                                          selectedPhotoPath.isNotEmpty)
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child:
                                            selectedPhotoPath.startsWith('http')
                                            ? Image.network(
                                                selectedPhotoPath,
                                                fit: BoxFit.cover,
                                                errorBuilder:
                                                    (
                                                      context,
                                                      error,
                                                      stackTrace,
                                                    ) =>
                                                        const SizedBox.shrink(),
                                              )
                                            : File(
                                                selectedPhotoPath,
                                              ).existsSync()
                                            ? Image.file(
                                                File(selectedPhotoPath),
                                                fit: BoxFit.cover,
                                              )
                                            : const SizedBox.shrink(),
                                      )
                                    : Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.add_photo_alternate_rounded,
                                            color: primary,
                                            size: 40,
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            _t(
                                              'Tap to add photo',
                                              'تصویر شامل کرنے کے لیے ٹیپ کریں',
                                              'Photo add karne ke liye tap karein',
                                            ),
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: primary,
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Notes Field
                            VoiceTextField(
                              controller: notesController,
                              maxLines: 3,
                              textAlign: isUrdu
                                  ? TextAlign.right
                                  : TextAlign.left,
                              decoration: InputDecoration(
                                labelText: _t('Notes', 'نوٹس', 'Notes'),
                                hintText: _t(
                                  'Add any additional information...',
                                  'کوئی اضافی معلومات شامل کریں...',
                                  'Koi extra malumat shamil karein...',
                                ),
                                hintStyle: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[400],
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Save Button
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: ElevatedButton.icon(
                                onPressed: () async => _saveJob(
                                  job,
                                  selectedFarmerId,
                                  acresController,
                                  rateController,
                                  selectedCrop,
                                  fuelLitersController,
                                  fuelPriceController,
                                  partsCostController,
                                  otherExpenseController,
                                  assignedWorkers,
                                  selectedStatus,
                                  selectedImage,
                                  selectedPhotoPath,
                                  jobDate,
                                  jobStartDate,
                                  jobEndDate,
                                  notesController,
                                  totalWorkerWages,
                                ),
                                icon: const Icon(Icons.save_rounded, size: 20),
                                label: Text(
                                  _t(
                                    'Save Job',
                                    'کام محفوظ کریں',
                                    'Kaam Save Karein',
                                  ),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  elevation: 0,
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).then((_) {
      if (!mounted) return;
      FocusScope.of(context).unfocus();
    });
  }

  Widget _buildDateField(
    BuildContext context,
    String label,
    DateTime initialDate,
    Function(DateTime) onSelected,
    bool isDark,
    Color primary,
  ) {
    return GestureDetector(
      onTap: () async {
        final picked = await _selectDate(context, initialDate);
        if (picked != null) onSelected(picked);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today_rounded, size: 18, color: primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _formatDate(initialDate),
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _syncFarmerDebit(int farmerId, double delta) async {
    if (delta == 0) return;
    final farmer = await appDatabase.getFarmerById(farmerId);
    if (farmer == null) return;
    await appDatabase.updateFarmer(
      FarmersCompanion(
        id: Value(farmer.id),
        userPhone: Value(farmer.userPhone),
        name: Value(farmer.name),
        phone: Value(farmer.phone),
        address: Value(farmer.address),
        cnic: Value(farmer.cnic),
        totalCredit: Value(farmer.totalCredit),
        totalDebit: Value(farmer.totalDebit + delta),
      ),
    );
  }

  Future<void> _saveJob(
    Job? job,
    String? selectedFarmerId,
    TextEditingController acresController,
    TextEditingController rateController,
    String selectedCrop,
    TextEditingController fuelLitersController,
    TextEditingController fuelPriceController,
    TextEditingController partsCostController,
    TextEditingController otherExpenseController,
    List<Map<String, dynamic>> assignedWorkers,
    String selectedStatus,
    File? selectedImage,
    String? selectedPhotoPath,
    DateTime jobDate,
    DateTime? jobStartDate,
    DateTime? jobEndDate,
    TextEditingController notesController,
    double totalWorkerWages,
  ) async {
    if (selectedFarmerId == null) {
      _showSnackBar(
        _t('Select farmer', 'کسان منتخب کریں', 'Kisan select karein'),
        isError: true,
      );
      return;
    }
    if (acresController.text.isEmpty) {
      _showSnackBar(
        _t('Enter acres', 'ایکڑ درج کریں', 'Acre darj karein'),
        isError: true,
      );
      return;
    }
    if (rateController.text.isEmpty) {
      _showSnackBar(
        _t('Enter rate', 'فی ایکڑ قیمت درج کریں', 'Rate darj karein'),
        isError: true,
      );
      return;
    }

    final acresVal = double.tryParse(acresController.text) ?? 0;
    final rateVal = double.tryParse(rateController.text) ?? 0;
    final totalIncomeVal = acresVal * rateVal;
    final fuelLitersVal = double.tryParse(fuelLitersController.text) ?? 0;
    final fuelPriceVal = double.tryParse(fuelPriceController.text) ?? 0;
    final fuelCostVal = fuelLitersVal * fuelPriceVal;
    final partsCostVal = double.tryParse(partsCostController.text) ?? 0;
    final otherExpenseVal = double.tryParse(otherExpenseController.text) ?? 0;
    final totalExpenseVal =
        fuelCostVal + totalWorkerWages + partsCostVal + otherExpenseVal;
    final netProfitVal = totalIncomeVal - totalExpenseVal;

    String? finalPhotoPath = selectedImage?.path ?? selectedPhotoPath;
    if (selectedImage != null &&
        selectedPhotoPath != null &&
        selectedPhotoPath != selectedImage.path) {
      finalPhotoPath = selectedImage.path;
    }

    if (job == null) {
      final jobId = await appDatabase.insertJob(
        JobsCompanion(
          userPhone: Value(_userPhone),
          farmerId: Value(int.parse(selectedFarmerId)),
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
          photoPath: Value(finalPhotoPath),
          notes: Value(notesController.text),
          jobDate: Value(jobDate),
          jobStartDate: Value(jobStartDate),
          jobEndDate: Value(jobEndDate),
        ),
      );
      for (var w in assignedWorkers) {
        await appDatabase.insertJobWorker(
          JobWorkersCompanion(
            jobId: Value(jobId),
            workerId: Value(w['id']),
            daysWorked: Value(w['days'].toInt()),
            wagesAmount: Value(w['days'] * w['dailyWage']),
          ),
        );
      }
      await _syncFarmerDebit(int.parse(selectedFarmerId), totalIncomeVal);
    } else {
      await appDatabase.updateJob(
        JobsCompanion(
          id: Value(job.id),
          userPhone: Value(_userPhone),
          farmerId: Value(int.parse(selectedFarmerId)),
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
          photoPath: Value(finalPhotoPath),
          notes: Value(notesController.text),
          jobDate: Value(jobDate),
          jobStartDate: Value(jobStartDate),
          jobEndDate: Value(jobEndDate),
        ),
      );
      await appDatabase.deleteJobWorkers(job.id);
      for (var w in assignedWorkers) {
        await appDatabase.insertJobWorker(
          JobWorkersCompanion(
            jobId: Value(job.id),
            workerId: Value(w['id']),
            daysWorked: Value(w['days'].toInt()),
            wagesAmount: Value(w['days'] * w['dailyWage']),
          ),
        );
      }
      await _syncFarmerDebit(
        int.parse(selectedFarmerId),
        totalIncomeVal - job.totalIncome,
      );
    }
    if (mounted) {
      Navigator.pop(context);
      _showSnackBar(
        _t('Job saved!', 'کام محفوظ ہو گیا!', 'Kaam save ho gaya!'),
      );
      _refreshData();
      dataSyncNotifier.notifyDataChanged(screenName: 'JobsScreen');
    }
  }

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

    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useRootNavigator: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return Directionality(
              textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
              child: Container(
                height: MediaQuery.of(ctx).size.height * 0.85,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                ),
                child: Column(
                  children: [
                    Center(
                      child: Container(
                        margin: const EdgeInsets.only(top: 12),
                        width: 50,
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
                        _t(
                          'Assign Workers',
                          'مزدور شامل کریں',
                          'Mazdoor Shamil Karein',
                        ),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (tempWorkers.isEmpty)
                              Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(40),
                                  child: Text(
                                    _t(
                                      'No workers assigned',
                                      'کوئی مزدور نہیں',
                                      'Koi mazdoor nahi',
                                    ),
                                    style: TextStyle(color: Colors.grey[500]),
                                  ),
                                ),
                              )
                            else
                              ...tempWorkers.asMap().entries.map((entry) {
                                final idx = entry.key;
                                final w = entry.value;
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF2A2A2A)
                                        : const Color(0xFFF5F5F5),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: primary.withAlpha(25),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.person,
                                          color: primary,
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              w['name'],
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 14,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${w['days']} ${_t('days', 'دن', 'din')} × Rs ${w['dailyWage'].toStringAsFixed(0)} = Rs ${(w['days'] * w['dailyWage']).toStringAsFixed(0)}',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.grey[500],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Rs ${(w['days'] * w['dailyWage']).toStringAsFixed(0)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.green,
                                          fontSize: 13,
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          color: Colors.red,
                                          size: 22,
                                        ),
                                        onPressed: () => setState(
                                          () => tempWorkers.removeAt(idx),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: () => _showAddWorkerDialog(
                                ctx,
                                setState,
                                tempWorkers,
                                allWorkers,
                                isDark,
                                primary,
                              ),
                              icon: const Icon(Icons.add, size: 20),
                              label: Text(
                                _t(
                                  'Add Worker',
                                  'مزدور شامل کریں',
                                  'Mazdoor Shamil Karein',
                                ),
                                style: const TextStyle(fontSize: 14),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: Colors.grey.withAlpha(51)),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(ctx),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(_t('Cancel', 'منسوخ', 'Cancel')),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                double totalWages = tempWorkers.fold(
                                  0,
                                  (sum, w) =>
                                      sum + (w['days'] * w['dailyWage']),
                                );
                                onWorkersAssigned(tempWorkers, totalWages);
                                Navigator.pop(ctx);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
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
      _showSnackBar(
        _t('No workers found', 'کوئی مزدور نہیں', 'Koi mazdoor nahi'),
        isError: true,
      );
      return;
    }

    double days = 1;
    final daysController = TextEditingController(text: '1');
    Worker? selectedWorker;
    double dailyWage = 0;
    double seasonTotal = 0;
    int seasonDays = 0;

    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      useRootNavigator: true,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            return Directionality(
              textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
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
                      _t(
                        'Add Worker',
                        'مزدور شامل کریں',
                        'Mazdoor Shamil Karein',
                      ),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),

                    Container(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(dialogCtx).size.height * 0.4,
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            DropdownButtonFormField<int>(
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: _t(
                                  'Select Worker',
                                  'مزدور چنیں',
                                  'Mazdoor Chunein',
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                              items: allWorkers.map((w) {
                                int sDays = 0;
                                double dailyWageCalc = 0;
                                if (w.seasonStart != null &&
                                    w.seasonEnd != null) {
                                  sDays =
                                      w.seasonEnd!
                                          .difference(w.seasonStart!)
                                          .inDays +
                                      1;
                                  if (sDays > 0 && w.seasonalWageTotal > 0) {
                                    dailyWageCalc = w.seasonalWageTotal / sDays;
                                  }
                                } else if (w.seasonalWageTotal > 0) {
                                  dailyWageCalc = w.seasonalWageTotal / 30;
                                }
                                return DropdownMenuItem(
                                  value: w.id,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            w.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Expanded(
                                          flex: 3,
                                          child: Text(
                                            'Rs ${w.seasonalWageTotal.toStringAsFixed(0)} | $sDays ${_t('days', 'دن', 'din')} | Rs ${dailyWageCalc.toStringAsFixed(0)}/${_t('day', 'دن', 'din')}',
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: Colors.grey[500],
                                            ),
                                            textAlign: TextAlign.end,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val == null) return;
                                final workerMatches = allWorkers.where(
                                  (w) => w.id == val,
                                );
                                if (workerMatches.isNotEmpty) {
                                  final worker = workerMatches.first;
                                  if (worker.seasonStart != null &&
                                      worker.seasonEnd != null) {
                                    seasonDays =
                                        worker.seasonEnd!
                                            .difference(worker.seasonStart!)
                                            .inDays +
                                        1;
                                    if (seasonDays > 0 &&
                                        worker.seasonalWageTotal > 0) {
                                      dailyWage =
                                          worker.seasonalWageTotal / seasonDays;
                                      seasonTotal = worker.seasonalWageTotal;
                                    }
                                  } else if (worker.seasonalWageTotal > 0) {
                                    dailyWage = worker.seasonalWageTotal / 30;
                                    seasonTotal = worker.seasonalWageTotal;
                                  }
                                  selectedWorker = worker;
                                  setDialogState(() {});
                                }
                              },
                            ),

                            if (selectedWorker != null && dailyWage > 0) ...[
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.green.withAlpha(25),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: Colors.green.withAlpha(76),
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          _t(
                                            'Daily Wage',
                                            'یومیہ اجرت',
                                            'Daily Ujrat',
                                          ),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        Text(
                                          'Rs ${dailyWage.toStringAsFixed(0)}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.green,
                                            fontSize: 16,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          _t(
                                            'Season Total',
                                            'سیزن کل',
                                            'Season Kul',
                                          ),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[500],
                                          ),
                                        ),
                                        Text(
                                          'Rs ${seasonTotal.toStringAsFixed(0)}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[500],
                                          ),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          _t(
                                            'Season Days',
                                            'سیزن دن',
                                            'Season Din',
                                          ),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[500],
                                          ),
                                        ),
                                        Text(
                                          '$seasonDays ${_t('days', 'دن', 'din')}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[500],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            const SizedBox(height: 16),

                            VoiceTextField(
                              controller: daysController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: _t(
                                  'Number of Days Worked',
                                  'کام کے دن',
                                  'Kaam Ke Din',
                                ),
                                hintText: _t(
                                  'Enter days worked',
                                  'دن درج کریں',
                                  'Din darj karein',
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                              ),
                              onChanged: (val) =>
                                  days = double.tryParse(val) ?? 1,
                            ),

                            if (selectedWorker != null && dailyWage > 0) ...[
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.blue.withAlpha(25),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: Colors.blue.withAlpha(76),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _t(
                                        'Total Wages for this Job',
                                        'اس کام کی کل اجرت',
                                        'Is Kaam Ki Kul Ujrat',
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    Text(
                                      'Rs ${(days * dailyWage).toStringAsFixed(0)}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.blue,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(dialogCtx),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(_t('Cancel', 'منسوخ', 'Cancel')),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              if (selectedWorker != null &&
                                  dailyWage > 0 &&
                                  days > 0) {
                                bool alreadyAdded = tempWorkers.any(
                                  (w) => w['id'] == selectedWorker!.id,
                                );
                                if (alreadyAdded) {
                                  _showSnackBar(
                                    _t(
                                      'Worker already added!',
                                      'مزدور پہلے سے شامل ہے!',
                                      'Mazdoor pehle se shamil hai!',
                                    ),
                                    isError: true,
                                  );
                                  return;
                                }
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
                                _showSnackBar(
                                  _t(
                                    'Please select worker and enter days',
                                    'مزدور منتخب کریں اور دن درج کریں',
                                    'Mazdoor select karein aur din darj karein',
                                  ),
                                  isError: true,
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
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
    ).whenComplete(daysController.dispose);
  }

  void _deleteJob(Job job) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          _t('Delete Job', 'کام حذف کریں', 'Kaam Hatao'),
          style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
        ),
        content: Text(
          _t(
            'Are you sure? All workers data will be deleted!',
            'کیا آپ یقین رکھتے ہیں؟ تمام مزدوروں کا ڈیٹا حذف ہو جائے گا!',
            'Kya aap sure hain? Tamam mazdooron ka data delete ho jayega!',
          ),
          style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              _t('Cancel', 'منسوخ', 'Cancel'),
              style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              _t('Delete', 'حذف کریں', 'Delete'),
              style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
            ),
          ),
        ],
      ),
    );
    if (confirm == true) {
      try {
        _lastDeletedJob = job;
        _lastDeletedJobWorkers = await appDatabase.getJobWorkers(job.id);
        await _syncFarmerDebit(job.farmerId, -job.totalIncome);
        await appDatabase.deleteJob(job.id);
        if (mounted) {
          _refreshData();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${_t('Job deleted', 'کام حذف ہو گیا', 'Kaam delete ho gaya')}: ${_getCropName(job.cropType)}',
                style: TextStyle(
                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                ),
              ),
              action: SnackBarAction(
                label: _t('UNDO', 'واپس', 'UNDO'),
                onPressed: () => _undoJobDelete(),
                textColor: Colors.orange,
              ),
              duration: const Duration(seconds: 5),
              behavior: SnackBarBehavior.floating,
            ),
          );
          _undoTimer = Timer(const Duration(seconds: 5), () {
            _lastDeletedJob = null;
            _lastDeletedJobWorkers = null;
          });
        }
      } catch (e) {
        _showSnackBar(
          _t(
            'Error deleting job',
            'کام حذف کرنے میں خرابی',
            'Error deleting job',
          ),
          isError: true,
        );
      }
    }
  }

  void _undoJobDelete() async {
    if (_lastDeletedJob == null) return;
    try {
      await appDatabase
          .into(appDatabase.jobs)
          .insert(
            JobsCompanion(
              id: Value(_lastDeletedJob!.id),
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
              dealId: Value(_lastDeletedJob!.dealId),
            ),
            mode: InsertMode.insertOrReplace,
          );
      await _syncFarmerDebit(
        _lastDeletedJob!.farmerId,
        _lastDeletedJob!.totalIncome,
      );
      if (_lastDeletedJobWorkers != null) {
        for (final jw in _lastDeletedJobWorkers!) {
          await appDatabase
              .into(appDatabase.jobWorkers)
              .insert(
                JobWorkersCompanion(
                  id: Value(jw.id),
                  jobId: Value(_lastDeletedJob!.id),
                  workerId: Value(jw.workerId),
                  daysWorked: Value(jw.daysWorked),
                  wagesAmount: Value(jw.wagesAmount),
                  isPaid: Value(jw.isPaid),
                ),
                mode: InsertMode.insertOrReplace,
              );
        }
      }
      _showSnackBar(
        _t('Job restored!', 'کام واپس آ گیا!', 'Kaam wapas aa gaya!'),
      );
      _refreshData();
    } catch (e) {
      _showSnackBar(
        _t('Error restoring', 'واپسی میں خرابی', 'Error restoring'),
        isError: true,
      );
    }
    _lastDeletedJob = null;
    _lastDeletedJobWorkers = null;
    _undoTimer?.cancel();
  }

  Widget _buildSectionTitle(String title, bool isDark) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: isDark ? Colors.white70 : Colors.grey[700],
        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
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
            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
          ),
        ),
        const SizedBox(height: 6),
        VoiceTextField(
          controller: controller,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          onChanged: onChanged,
          textAlign: isUrdu ? TextAlign.right : TextAlign.left,
          decoration: InputDecoration(
            prefixIcon: isUrdu ? null : Icon(icon, size: 18, color: primary),
            suffixIcon: isUrdu ? Icon(icon, size: 18, color: primary) : null,
            hintText: hint,
            filled: true,
            fillColor: isDark
                ? const Color(0xFF2A2A2A)
                : const Color(0xFFF5F5F5),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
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
          Text(text, style: const TextStyle(fontSize: 10)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = const Color(0xFF2E7D32);

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF121212)
          : const Color(0xFFF8F9FA),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: primary.withAlpha(isDark ? 30 : 15),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: VoiceTextField(
                controller: _searchController,
                onChanged: (val) =>
                    setState(() => _searchQuery = val.toLowerCase()),
                textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                decoration: InputDecoration(
                  hintText: _t(
                    'Search jobs by crop or farmer...',
                    'فصل یا کسان کے نام سے تلاش کریں...',
                    'Fasal ya kisan ke naam se talash karein...',
                  ),
                  hintStyle: TextStyle(color: Colors.grey[500]),
                  prefixIcon: isUrdu
                      ? null
                      : Icon(Icons.search_rounded, color: primary),
                  suffixIcon: isUrdu
                      ? Icon(Icons.search_rounded, color: primary)
                      : (_searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide(color: isDark ? Colors.white.withAlpha(15) : primary.withAlpha(20), width: 1),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide(color: primary, width: 2),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refreshData,
              color: primary,
              child: _userPhone.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : StreamBuilder<List<Farmer>>(
                      stream: appDatabase.watchAllFarmers(_userPhone),
                      builder: (context, farmerSnap) {
                        final farmers = farmerSnap.data ?? [];
                        return StreamBuilder<List<Job>>(
                          stream: appDatabase.watchAllJobs(_userPhone),
                          builder: (context, jobSnap) {
                            if (jobSnap.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }
                            var jobs = jobSnap.data ?? [];
                            if (_searchQuery.isNotEmpty) {
                              jobs = jobs.where((j) {
                                final cropMatch = _getCropName(
                                  j.cropType,
                                ).toLowerCase().contains(_searchQuery);
                                final farmer = farmers.firstWhere(
                                  (f) => f.id == j.farmerId,
                                  orElse: () => Farmer(
                                    id: 0,
                                    userPhone: '',
                                    name: '',
                                    phone: '',
                                    address: '',
                                    cnic: '',
                                    totalCredit: 0,
                                    totalDebit: 0,
                                    createdAt: DateTime.now(),
                                    updatedAt: DateTime.now(),
                                  ),
                                );
                                return cropMatch ||
                                    farmer.name.toLowerCase().contains(
                                      _searchQuery,
                                    );
                              }).toList();
                            }
                            if (jobs.isEmpty) {
                              return Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.agriculture_outlined,
                                      size: 80,
                                      color: Colors.grey.withAlpha(102),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      _t(
                                        'No jobs found',
                                        'کوئی کام نہیں ملا',
                                        'Koi kaam nahi mila',
                                      ),
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.grey[500],
                                        fontFamily: isUrdu
                                            ? 'NotoNastaliqUrdu'
                                            : null,
                                      ),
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
                                    updatedAt: DateTime.now(),
                                  ),
                                );
                                final colors = [
                                  const Color(0xFF2E7D32),
                                  const Color(0xFF1976D2),
                                  const Color(0xFF7B1FA2),
                                  const Color(0xFFF57C00),
                                  const Color(0xFFD32F2F),
                                ];
                                final cardColor = colors[index % colors.length];

                                return TweenAnimationBuilder<double>(
                                  tween: Tween(begin: 0, end: 1),
                                  duration: Duration(
                                    milliseconds: 300 + (index * 80),
                                  ),
                                  curve: Curves.easeOutCubic,
                                  builder: (context, value, child) => Opacity(
                                    opacity: value.clamp(0.0, 1.0),
                                    child: Transform.translate(
                                      offset: Offset(
                                        0,
                                        20 * (1 - value.clamp(0.0, 1.0)),
                                      ),
                                      child: child,
                                    ),
                                  ),
                                  child: Dismissible(
                                    key: Key(job.id.toString()),
                                    direction: DismissDirection.endToStart,
                                    background: Container(
                                      margin: const EdgeInsets.only(bottom: 12),
                                      decoration: BoxDecoration(
                                        color: Colors.red,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      alignment: Alignment.centerRight,
                                      padding: const EdgeInsets.only(right: 20),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const Icon(
                                            Icons.delete_rounded,
                                            color: Colors.white,
                                            size: 28,
                                          ),
                                          Text(
                                            _t('Delete', 'حذف', 'Delete'),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    confirmDismiss: (_) async {
                                      _deleteJob(job);
                                      return false;
                                    },
                                    child: GestureDetector(
                                      onTap: () async {
                                        final allWorkers = await appDatabase
                                            .getAllWorkers(_userPhone);
                                        final jobWorkers = await appDatabase
                                            .getJobWorkers(job.id);
                                        _showJobDetails(
                                          job,
                                          farmer,
                                          allWorkers,
                                          jobWorkers,
                                        );
                                      },
                                      child: Container(
                                        margin: const EdgeInsets.only(bottom: 16),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(24),
                                          boxShadow: [
                                            BoxShadow(
                                              color: primary.withAlpha(isDark ? 30 : 15),
                                              blurRadius: 15,
                                              offset: const Offset(0, 6),
                                            ),
                                          ],
                                          gradient: LinearGradient(
                                            colors: isDark
                                                ? [const Color(0xFF1E1E1E), const Color(0xFF252525)]
                                                : [Colors.white, const Color(0xFFFAFAFA)],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ),
                                          border: Border.all(
                                            color: isDark ? Colors.white.withAlpha(15) : primary.withAlpha(20),
                                            width: 1,
                                          ),
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.all(20),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Container(
                                                    width: 55,
                                                    height: 55,
                                                    decoration: BoxDecoration(
                                                      gradient: LinearGradient(
                                                        colors: [
                                                          cardColor,
                                                          cardColor.withAlpha(
                                                            179,
                                                          ),
                                                        ],
                                                      ),
                                                      shape: BoxShape.circle,
                                                    ),
                                                    child: Center(
                                                      child: Text(
                                                        _getCropName(
                                                          job.cropType,
                                                        )[0].toUpperCase(),
                                                        style: const TextStyle(
                                                          fontSize: 24,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          color: Colors.white,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 14),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Text(
                                                          _getCropName(
                                                            job.cropType,
                                                          ),
                                                          style: TextStyle(
                                                            fontSize: 16,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: isDark
                                                                ? Colors.white
                                                                : const Color(
                                                                    0xFF1A1A1A,
                                                                  ),
                                                            fontFamily: isUrdu
                                                                ? 'NotoNastaliqUrdu'
                                                                : null,
                                                          ),
                                                        ),
                                                        GestureDetector(
                                                          onTap: () => _copyToClipboard(
                                                            farmer.name,
                                                            _t(
                                                              'Farmer name copied',
                                                              'کسان کا نام کاپی ہو گیا',
                                                              'Kisan ka naam copy ho gaya',
                                                            ),
                                                          ),
                                                          child: Text(
                                                            farmer.name,
                                                            style: TextStyle(
                                                              fontSize: 12,
                                                              color: Colors
                                                                  .grey[500],
                                                            ),
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                          ),
                                                        ),
                                                        Text(
                                                          _formatDate(
                                                            job.jobDate,
                                                          ),
                                                          style: TextStyle(
                                                            fontSize: 10,
                                                            color: Colors
                                                                .grey[500],
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 10,
                                                          vertical: 5,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: _statusColor(
                                                        job.status,
                                                      ).withAlpha(25),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            12,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      _getStatusText(
                                                        job.status,
                                                      ),
                                                      style: TextStyle(
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: _statusColor(
                                                          job.status,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 14),
                                              Wrap(
                                                spacing: 8,
                                                runSpacing: 8,
                                                children: [
                                                  _infoChip(
                                                    Icons.crop_square_rounded,
                                                    '${job.acres.toStringAsFixed(1)}a',
                                                    isDark,
                                                  ),
                                                  _infoChip(
                                                    Icons
                                                        .local_gas_station_rounded,
                                                    '${job.fuelLiters.toStringAsFixed(0)}L',
                                                    isDark,
                                                  ),
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 8,
                                                          vertical: 4,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color:
                                                          (job.netProfit >= 0
                                                                  ? Colors.green
                                                                  : Colors.red)
                                                              .withAlpha(25),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            8,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      'Rs ${job.netProfit.toStringAsFixed(0)}',
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color:
                                                            job.netProfit >= 0
                                                            ? Colors.green
                                                            : Colors.red,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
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
                    ),
            ),
          ),
        ],
      ),
      floatingActionButton: ScaleTransition(
        scale: _fabAnim,
        child: FloatingActionButton.extended(
          heroTag: null,
          onPressed: () async {
            final farmers = await appDatabase.getAllFarmers(_userPhone);
            _showAddJobDialog(farmers);
          },
          icon: isUrdu ? null : const Icon(Icons.add_rounded),
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isUrdu) const Icon(Icons.add_rounded),
              if (isUrdu) const SizedBox(width: 4),
              Text(
                _t('Add Job', 'کام شامل کریں', 'Kaam Shamil Karein'),
                style: TextStyle(
                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                ),
              ),
            ],
          ),
          backgroundColor: primary,
          foregroundColor: Colors.white,
        ),
      ),
    );
  }
}
