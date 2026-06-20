import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart' show Value;
import '../../db/database.dart';
import '../../utils/language_manager.dart';
import '../../widgets/voice_text_field.dart';
import '../../utils/whatsapp_helper.dart';
import '../../utils/person_photo_helper.dart';
import '../../widgets/phone_field_actions.dart';
import '../../utils/worker_balance_helper.dart';
import '../../widgets/worker_qr_sheet.dart';
import '../../db/database_instance.dart';
import '../../utils/auth_session.dart';
import 'worker_qr_scanner_screen.dart';
import '../../widgets/language_menu_button.dart';
import '../../utils/format_helper.dart';
import '../../utils/call_helper.dart';

class WorkersScreen extends StatefulWidget {
  const WorkersScreen({super.key});

  @override
  State<WorkersScreen> createState() => _WorkersScreenState();
}

class _WorkersScreenState extends State<WorkersScreen>
    with TickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedLang = 'en';
  String _userPhone = '';
  late AnimationController _fabController;
  late Animation<double> _fabAnim;

  Worker? _lastDeletedWorker;
  List<WorkerPayment>? _lastDeletedPayments;
  Timer? _undoTimer;
  List<Job> _jobsList = [];
  Map<int, String> _jobDescriptions = {};

  final List<Map<String, String>> _roles = [
    {'en': 'driver', 'ur': 'ڈرائیور', 'roman': 'Driver'},
    {'en': 'cutter', 'ur': 'کٹائی کرنے والا', 'roman': 'Cutter'},
    {'en': 'helper', 'ur': 'مددگار', 'roman': 'Helper'},
    {'en': 'loader', 'ur': 'لوڈر', 'roman': 'Loader'},
    {'en': 'mechanic', 'ur': 'مکینک', 'roman': 'Mechanic'},
  ];

  @override
  void initState() {
    super.initState();
    _selectedLang = languageNotifier.value;
    languageNotifier.addListener(_onLanguageChange);
    _loadUserPhone();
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
    final phone = await AuthSession.operatorPhoneKey();
    if (!mounted) return;
    setState(() => _userPhone = phone);
    
    try {
      final farmers = await appDatabase.getAllFarmers(phone);
      final jobs = await appDatabase.getAllJobs(phone);
      final farmerMap = {for (var f in farmers) f.id: f.name};
      final jobMap = <int, String>{};
      for (var j in jobs) {
        final farmerName = farmerMap[j.farmerId] ?? _t('Farmer', 'کسان', 'Farmer');
        jobMap[j.id] = '$farmerName - ${j.cropType} (${FormatHelper.money(j.acres)} ac)';
      }
      if (mounted) {
        setState(() {
          _jobsList = jobs;
          _jobDescriptions = jobMap;
        });
      }
    } catch (e) {
      debugPrint('Error loading jobs for workers screen: $e');
    }
  }


  String _t(String en, String ur, String roman) {
    if (_selectedLang == 'ur') return ur;
    if (_selectedLang == 'roman') return roman;
    return en;
  }

  bool get isUrdu => _selectedLang == 'ur';
  bool get isRoman => _selectedLang == 'roman';

  String _getRoleDisplayName(String roleEn) {
    if (_selectedLang == 'ur') {
      switch (roleEn) {
        case 'driver': return 'ڈرائیور';
        case 'cutter': return 'کٹائی کرنے والا';
        case 'helper': return 'مددگار';
        case 'loader': return 'لوڈر';
        case 'mechanic': return 'مکینک';
        default: return roleEn;
      }
    } else if (_selectedLang == 'roman') {
      switch (roleEn) {
        case 'driver': return 'Driver';
        case 'cutter': return 'Cutter';
        case 'helper': return 'Helper';
        case 'loader': return 'Loader';
        case 'mechanic': return 'Mechanic';
        default: return roleEn;
      }
    }
    return roleEn;
  }

  String _formatPhoneForDisplay(String phone) {
    if (phone.startsWith('+') && !phone.startsWith('+92')) {
      return phone;
    }
    String cleaned = phone.replaceAll(RegExp(r'^\+?92'), '');
    if (cleaned.startsWith('0')) cleaned = cleaned.substring(1);
    return cleaned.isEmpty ? phone : cleaned;
  }

  String _whatsappContact(Worker worker) {
    if (worker.whatsapp != null && worker.whatsapp!.trim().isNotEmpty) {
      return worker.whatsapp!.trim();
    }
    return worker.phone;
  }

  String _whatsappValueForSave(String raw, String fallbackPhone) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return fallbackPhone;
    if (WhatsAppHelper.isWhatsAppLink(trimmed)) return trimmed;
    return _getFullPhoneNumber(trimmed);
  }

  String _getFullPhoneNumber(String phoneWithoutCode) {
    if (phoneWithoutCode.startsWith('+') && !phoneWithoutCode.startsWith('+92')) {
      return phoneWithoutCode.replaceAll(RegExp(r'[^\d+]'), '');
    }
    String cleaned = phoneWithoutCode.replaceAll(RegExp(r'[^\d]'), '');
    if (cleaned.startsWith('0')) cleaned = cleaned.substring(1);
    if (cleaned.startsWith('92')) cleaned = cleaned.substring(2);
    return cleaned;
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  String _formatDateTime(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  double _calculateDailyWage(Worker worker) {
    if (worker.seasonStart != null && worker.seasonEnd != null) {
      int seasonDays = worker.seasonEnd!.difference(worker.seasonStart!).inDays + 1;
      if (seasonDays > 0 && worker.seasonalWageTotal > 0) {
        return worker.seasonalWageTotal / seasonDays;
      }
    }
    return 0;
  }

  int _getSeasonDays(Worker worker) {
    if (worker.seasonStart != null && worker.seasonEnd != null) {
      return worker.seasonEnd!.difference(worker.seasonStart!).inDays + 1;
    }
    return 0;
  }

  void _copyToClipboard(String text, String message) {
    Clipboard.setData(ClipboardData(text: text));
    _showSnackBar(message, Colors.green);
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ==================== WHATSAPP LINK DIRECT OPEN ====================
  Future<void> _openWhatsAppLinkDirect(String link) async {
    await WhatsAppHelper.openWhatsApp(
      link,
      context: context,
      successMessage: _t('Opening WhatsApp...', 'واٹس ایپ کھل رہا ہے...', 'WhatsApp khul raha hai...'),
      errorMessage: _t('Cannot open link', 'لنک نہیں کھل سکا', 'Link nahi khul saka'),
    );
  }

  // ==================== DIRECT PHONE CALL ====================
  Future<void> _makePhoneCall(String phoneNumber) async {
    await CallHelper.makeDirectCall(
      phoneNumber,
      context: context,
      successMessage: _t('Opening phone dialer...', 'فون ڈائلر کھل رہا ہے...', 'Phone dialer khul raha hai...'),
      errorMessage: _t('Cannot open phone dialer', 'فون ڈائلر نہیں کھل سکا', 'Phone dialer nahi khul saka'),
    );
  }

  // ==================== QR CODE ====================
  Future<void> _showWorkerQr(Worker worker, String displayPhone, bool isDark) async {
    final roleDisplay = _getRoleDisplayName(worker.role);
    await showWorkerQrSheet(
      context: context,
      worker: worker,
      operatorPhone: _userPhone,
      roleLabel: roleDisplay,
      profilePhotoPath: worker.photoPath,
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

  Future<List<WorkerPayment>> _getWorkerPayments(int workerId) async {
    return await appDatabase.getWorkerPayments(workerId);
  }

  Future<double> _getTotalPaid(int workerId) async {
    final payments = await appDatabase.getWorkerPayments(workerId);
    double total = 0;
    for (final payment in payments) {
      total += payment.amount;
    }
    return total;
  }

  void _showWorkerDetails(Worker worker, Color cardColor) async {
    List<WorkerPayment> payments = await _getWorkerPayments(worker.id);
    double totalPaid = await _getTotalPaid(worker.id);
    double totalEarned = await appDatabase.getTotalEarnedByWorker(worker.id);

    if (!mounted) return;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final roleDisplay = _getRoleDisplayName(worker.role);
    final displayPhone = _formatPhoneForDisplay(worker.phone);
    final whatsappContact = _whatsappContact(worker);
    
    final seasonDays = _getSeasonDays(worker);
    final dailyWage = _calculateDailyWage(worker);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        String activeTab = 'Payments';

        return StatefulBuilder(
          builder: (context, setSheetState) {
            final isFixed = worker.seasonalWageTotal > 0;
            final total = isFixed ? worker.seasonalWageTotal : totalEarned;
            final pending = isFixed ? (worker.seasonalWageTotal - totalPaid) : (totalEarned - totalPaid);

            Future<void> reloadData() async {
              final newPayments = await _getWorkerPayments(worker.id);
              final newTotalPaid = await _getTotalPaid(worker.id);
              final newTotalEarned = await appDatabase.getTotalEarnedByWorker(worker.id);
              setSheetState(() {
                payments = newPayments;
                totalPaid = newTotalPaid;
                totalEarned = newTotalEarned;
              });
            }

            final filteredPayments = payments.where((p) => !p.note.startsWith('[Attendance]')).toList();
            final attendanceLogs = payments.where((p) => p.note.startsWith('[Attendance]')).toList();
            final activeList = activeTab == 'Payments' ? filteredPayments : attendanceLogs;

            return Directionality(
              textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
              child: SingleChildScrollView(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 50,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 20),
                      PersonPhotoHelper.avatar(
                        photoPath: worker.photoPath,
                        name: worker.name,
                        color: cardColor,
                        size: 85,
                        fontSize: 34,
                      ),
                      const SizedBox(height: 12),
                      GestureDetector(
                        onTap: () => _copyToClipboard(worker.name, _t('Name copied', 'نام کاپی ہو گیا', 'Naam copy ho gaya')),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(color: cardColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  worker.name,
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: cardColor, fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(Icons.copy, size: 16, color: cardColor),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _openWhatsAppLinkDirect(whatsappContact),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.green.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(25),
                            border: Border.all(color: Colors.green, width: 1),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.link, size: 20, color: Colors.green),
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
                      GestureDetector(
                        onTap: () => _makePhoneCall(worker.phone),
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
                                GestureDetector(
                                  onTap: () => CallHelper.makeDirectCall(worker.phone, context: context),
                                  child: const Icon(Icons.call, size: 14, color: Colors.blue),
                                ),
                                const SizedBox(width: 6),
                                Text(displayPhone.startsWith('+') ? displayPhone : '+92 $displayPhone'),
                                const SizedBox(width: 6),
                                GestureDetector(
                                  onTap: () => _copyToClipboard(displayPhone.startsWith('+') ? displayPhone : '+92$displayPhone', _t('Phone copied', 'فون کاپی ہو گیا', 'Phone copy ho gaya')),
                                  child: Icon(Icons.copy, size: 12, color: Colors.grey[500]),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: cardColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          roleDisplay,
                          style: TextStyle(fontSize: 12, color: cardColor, fontWeight: FontWeight.w600),
                        ),
                      ),
                      if (worker.address.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        GestureDetector(
                          onTap: () => _copyToClipboard(worker.address, _t('Address copied', 'پتہ کاپی ہو گیا', 'Pata copy ho gaya')),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(16)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.copy, size: 14, color: Colors.grey[500]),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    worker.address,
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
                      Divider(color: Colors.grey.withValues(alpha: 0.2)),
                      const SizedBox(height: 16),
                      if (worker.seasonalWageTotal > 0 || totalEarned > 0 || totalPaid > 0 || seasonDays > 0) ...[
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            _buildSummaryCard(isFixed ? _t('Season Total', 'سیزن کل', 'Season Kul') : _t('Total Earned', 'کل کمایا', 'Kul Kamaya'), FormatHelper.formatCurrency(total), const Color(0xFF2196F3), isDark),
                            _buildSummaryCard(_t('Total Paid', 'کل ادائیگی', 'Kul Adaigi'), FormatHelper.formatCurrency(totalPaid), const Color(0xFF4CAF50), isDark),
                            _buildSummaryCard(_t('Pending', 'بقایا', 'Baqiya'), FormatHelper.formatCurrency(pending), pending > 0 ? const Color(0xFFFF9800) : const Color(0xFF4CAF50), isDark),
                            _buildSummaryCard(_t('Season Days', 'سیزن دن', 'Season Din'), seasonDays > 0 ? '$seasonDays ${_t('days', 'دن', 'din')}' : _t('Not set', 'سیٹ نہیں', 'Set nahi'), const Color(0xFF9C27B0), isDark),
                            _buildSummaryCard(_t('Daily Wage', 'یومیہ اجرت', 'Daily Ujrat'), dailyWage > 0 ? '${FormatHelper.formatCurrency(dailyWage)}/${_t('day', 'دن', 'din')}' : _t('Not set', 'سیٹ نہیں', 'Set nahi'), const Color(0xFF00BCD4), isDark),
                          ],
                        ),
                      ],
                      if (worker.seasonStart != null && worker.seasonEnd != null) ...[
                        const SizedBox(height: 10),
                        _buildSummaryCard(
                          _t('Season Period', 'سیزن مدت', 'Season Muddat'),
                          '${_formatDate(worker.seasonStart!)} - ${_formatDate(worker.seasonEnd!)}',
                          const Color(0xFF607D8B),
                          isDark,
                          fullWidth: true,
                        ),
                      ],
                      const SizedBox(height: 24),
                      
                      // Segmented Tab Selector
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () => setSheetState(() => activeTab = 'Payments'),
                              borderRadius: BorderRadius.circular(14),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  color: activeTab == 'Payments'
                                      ? Colors.green.withValues(alpha: 0.15)
                                      : (isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5)),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: activeTab == 'Payments' ? Colors.green : Colors.transparent,
                                    width: 1.5,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.payments_rounded, color: activeTab == 'Payments' ? Colors.green : Colors.grey, size: 18),
                                    const SizedBox(width: 8),
                                    Text(
                                      _t('Payments', 'ادائیگیاں', 'Payments'),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: activeTab == 'Payments' ? Colors.green : (isDark ? Colors.white70 : Colors.black87),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: InkWell(
                              onTap: () => setSheetState(() => activeTab = 'Attendance'),
                              borderRadius: BorderRadius.circular(14),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                decoration: BoxDecoration(
                                  color: activeTab == 'Attendance'
                                      ? Colors.orange.withValues(alpha: 0.15)
                                      : (isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5)),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: activeTab == 'Attendance' ? Colors.orange : Colors.transparent,
                                    width: 1.5,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.assignment_turned_in_rounded, color: activeTab == 'Attendance' ? Colors.orange : Colors.grey, size: 18),
                                    const SizedBox(width: 8),
                                    Text(
                                      _t('Attendance Logs', 'حاضری لاگ', 'Hazri Log'),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: activeTab == 'Attendance' ? Colors.orange : (isDark ? Colors.white70 : Colors.black87),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Add Button based on activeTab
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            if (activeTab == 'Payments') {
                              await _showAddPaymentDialog(worker);
                            } else {
                              await _showAddAttendanceDialog(worker, cardColor);
                            }
                            await reloadData();
                          },
                          icon: const Icon(Icons.add, size: 20),
                          label: Text(
                            activeTab == 'Payments'
                                ? _t('Add Payment', 'ادائیگی شامل کریں', 'Adaiygi Shamil Karein')
                                : _t('Add Attendance / Work Log', 'حاضری شامل کریں', 'Hazri Shamil Karein'),
                            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: activeTab == 'Payments' ? Colors.green[700]! : Colors.orange[800]!,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // History Header
                      Row(
                        children: [
                          Icon(activeTab == 'Payments' ? Icons.history : Icons.calendar_month, size: 18, color: Colors.grey[500]),
                          const SizedBox(width: 8),
                          Text(
                            activeTab == 'Payments'
                                ? _t('Payment History', 'ادائیگی کی تاریخ', 'Adaiygi Ki Tareekh')
                                : _t('Attendance History', 'حاضری کی تاریخ', 'Hazri Ki Tareekh'),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white70 : Colors.grey[700],
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${activeList.length} ${_t('records', 'ریکارڈز', 'Records')}',
                            style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // List representation based on activeTab
                      activeList.isEmpty
                          ? Container(
                              padding: const EdgeInsets.all(40),
                              child: Column(
                                children: [
                                  Icon(
                                    activeTab == 'Payments' ? Icons.receipt_long : Icons.assignment_late_rounded,
                                    size: 48,
                                    color: Colors.grey.withValues(alpha: 0.4),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    activeTab == 'Payments'
                                        ? _t('No payments yet', 'ابھی کوئی ادائیگی نہیں', 'Abhi koi adaiygi nahi')
                                        : _t('No attendance logs yet', 'ابھی کوئی حاضری نہیں', 'Abhi koi hazri nahi'),
                                    style: TextStyle(color: Colors.grey[500], fontSize: 13, fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                                  ),
                                ],
                              ),
                            )
                          : ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: activeList.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                final payment = activeList[index];
                                return _buildPaymentCard(payment, index, worker, isDark, cardColor, reloadData);
                              },
                            ),
                      const SizedBox(height: 30),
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

  String _getStatusFromNote(String note) {
    final reg = RegExp(r'Status:\s*([^|]+)');
    final match = reg.firstMatch(note);
    return match?.group(1)?.trim() ?? 'Present';
  }

  double _getHoursFromNote(String note) {
    final reg = RegExp(r'Hours:\s*([^|]+)');
    final match = reg.firstMatch(note);
    return double.tryParse(match?.group(1)?.trim() ?? '') ?? 8.0;
  }

  String _getCleanNotesFromNote(String note) {
    final reg = RegExp(r'Notes:\s*(.*)$');
    final match = reg.firstMatch(note);
    return match?.group(1)?.trim() ?? '';
  }

  Widget _buildPaymentCard(WorkerPayment payment, int index, Worker worker, bool isDark, Color cardColor, VoidCallback onRefresh) {
    final primary = const Color(0xFF2E7D32);
    final displayDate = _formatDateTime(payment.paidAt);
    final isAttendance = payment.note.startsWith('[Attendance]');

    IconData leadingIcon = Icons.payment;
    Color leadingColor = Colors.green;
    String amtText = 'Rs ${payment.amount.toStringAsFixed(0)}';
    Color amtColor = Colors.green;
    String cleanNote = payment.note;

    if (isAttendance) {
      final status = _getStatusFromNote(payment.note);
      final notes = _getCleanNotesFromNote(payment.note);
      
      cleanNote = notes;
      amtText = 'Rs ${payment.amount.abs().toStringAsFixed(0)}';

      if (status == 'Present') {
        leadingIcon = Icons.check_circle_rounded;
        leadingColor = Colors.green[700]!;
        amtColor = Colors.green[700]!;
      } else if (status == 'Half Day') {
        leadingIcon = Icons.watch_later_rounded;
        leadingColor = Colors.amber[800]!;
        amtColor = Colors.amber[800]!;
      } else if (status == 'Overtime') {
        leadingIcon = Icons.star_rounded;
        leadingColor = Colors.blue[800]!;
        amtColor = Colors.blue[800]!;
      } else {
        leadingIcon = Icons.cancel_rounded;
        leadingColor = Colors.red[800]!;
        amtColor = Colors.red[800]!;
      }
    }

    return Dismissible(
      key: Key(payment.id.toString()),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white, size: 28),
      ),
      confirmDismiss: (_) async {
        final success = await _deletePayment(payment, worker);
        if (success) {
          onRefresh();
        }
        return success;
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: leadingColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(leadingIcon, color: leadingColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        amtText,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: amtColor,
                        ),
                      ),
                      if (isAttendance) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: leadingColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _t(_getStatusFromNote(payment.note), _getStatusFromNote(payment.note), _getStatusFromNote(payment.note)),
                            style: TextStyle(color: leadingColor, fontSize: 9, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isAttendance
                        ? '${_getHoursFromNote(payment.note)} ${_t('hours', 'گھنٹے', 'hours')} • $displayDate'
                        : displayDate,
                    style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                  ),
                  if (cleanNote.isNotEmpty)
                    Text(
                      cleanNote,
                      style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () async {
                if (isAttendance) {
                  await _showAddAttendanceDialog(worker, cardColor, logToEdit: payment);
                } else {
                  await _showAddPaymentDialog(worker, paymentToEdit: payment);
                }
                onRefresh();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: (isAttendance ? Colors.orange[800]! : primary).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.edit, size: 12, color: isAttendance ? Colors.orange[800]! : primary),
                    const SizedBox(width: 4),
                    Text(
                      _t('Edit', 'ترمیم', 'Edit'),
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: isAttendance ? Colors.orange[800]! : primary),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddAttendanceDialog(Worker worker, Color cardColor, {WorkerPayment? logToEdit}) async {
    final isEdit = logToEdit != null;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = Colors.orange[800]!;

    double dailyRate = 0;
    final seasonDays = _getSeasonDays(worker);
    if (worker.seasonalWageTotal > 0 && seasonDays > 0) {
      dailyRate = worker.seasonalWageTotal / seasonDays;
    } else {
      dailyRate = 2000.0;
    }

    String selectedStatus = 'Present';
    double selectedHours = 8.0;
    double calculatedWage = dailyRate;
    String userNotes = '';
    int? selectedJobId;
    DateTime selectedDate = DateTime.now();

    if (isEdit) {
      selectedStatus = _getStatusFromNote(logToEdit.note);
      selectedHours = _getHoursFromNote(logToEdit.note);
      calculatedWage = logToEdit.amount.abs();
      userNotes = _getCleanNotesFromNote(logToEdit.note);
      selectedJobId = logToEdit.jobId;
      selectedDate = logToEdit.paidAt;
    }

    final wageController = TextEditingController(text: calculatedWage.toStringAsFixed(0));
    final hoursController = TextEditingController(text: selectedHours.toStringAsFixed(1));
    final notesController = TextEditingController(text: userNotes);

    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 48,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey[400],
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        isEdit 
                            ? _t('Edit Attendance / Work Log', 'حاضری میں ترمیم', 'Edit Hazri Log')
                            : _t('Add Attendance / Work Log', 'حاضری / روزانہ کام کا لاگ', 'Add Attendance / Work Log'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black87,
                          fontFamily: _selectedLang == 'ur' ? 'NotoNastaliqUrdu' : null,
                        ),
                      ),
                      const SizedBox(height: 20),
                      DropdownButtonFormField<String>(
                        initialValue: selectedStatus,
                        decoration: InputDecoration(
                          labelText: _t('Attendance Status', 'حاضری کی صورتحال', 'Hazri Status'),
                          prefixIcon: Icon(Icons.check_circle_rounded, color: accent),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        items: ['Present', 'Half Day', 'Overtime', 'Absent'].map((st) {
                          return DropdownMenuItem<String>(
                            value: st,
                            child: Text(
                              st == 'Present' ? _t('Present (Full Day)', 'حاضر (پورے دن)', 'Present (Full Day)') :
                              st == 'Half Day' ? _t('Half Day', 'آدھا دن', 'Half Day') :
                              st == 'Overtime' ? _t('Overtime', 'اوور ٹائم', 'Overtime') :
                              _t('Absent', 'غیر حاضر', 'Absent')
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() {
                              selectedStatus = val;
                              if (val == 'Present') {
                                selectedHours = 8.0;
                                calculatedWage = dailyRate;
                              } else if (val == 'Half Day') {
                                selectedHours = 4.0;
                                calculatedWage = dailyRate / 2;
                              } else if (val == 'Overtime') {
                                selectedHours = 12.0;
                                calculatedWage = dailyRate * 1.5;
                              } else {
                                selectedHours = 0.0;
                                calculatedWage = 0.0;
                              }
                              hoursController.text = selectedHours.toStringAsFixed(1);
                              wageController.text = calculatedWage.toStringAsFixed(0);
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now().add(const Duration(days: 305)),
                          );
                          if (picked != null) {
                            setDialogState(() => selectedDate = picked);
                          }
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Ink(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            border: Border.all(color: isDark ? Colors.white24 : Colors.grey[400]!),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.calendar_today_rounded, color: Colors.grey[600]),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _t('Date', 'تاریخ', 'Date'),
                                      style: TextStyle(color: Colors.grey[500], fontSize: 11),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _formatDate(selectedDate),
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? Colors.white : Colors.black87,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(Icons.chevron_right, color: Colors.grey[400]),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: hoursController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: _t('Hours Worked', 'کام کے گھنٹے', 'Kaam Ke Ghantay'),
                          prefixIcon: Icon(Icons.more_time_rounded, color: accent),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) return _t('Required', 'ضروری', 'Zaroori');
                          final hours = double.tryParse(val.trim());
                          if (hours == null || hours < 0 || hours > 24) return _t('Enter valid hours (0-24)', 'صحیح گھنٹے درج کریں (0-24)', 'Enter valid hours (0-24)');
                          return null;
                        },
                        onChanged: (val) {
                          final hours = double.tryParse(val.trim()) ?? 0;
                          setDialogState(() {
                            selectedHours = hours;
                            if (dailyRate > 0) {
                              calculatedWage = (hours / 8.0) * dailyRate;
                              wageController.text = calculatedWage.toStringAsFixed(0);
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: wageController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: _t('Wage Earned (Rs)', 'اجرت (روپے)', 'Ujrat (Rs)'),
                          prefixIcon: Icon(Icons.money_rounded, color: accent),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) return _t('Required', 'ضروری', 'Zaroori');
                          final wage = double.tryParse(val.trim());
                          if (wage == null || wage < 0) return _t('Enter valid amount', 'صحیح رقم درج کریں', 'Enter valid amount');
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      if (_jobsList.isNotEmpty) ...[
                        DropdownButtonFormField<int?>(
                          initialValue: selectedJobId,
                          decoration: InputDecoration(
                            labelText: _t('Link to Job (Optional)', 'کام کے ساتھ منسلک کریں (اختیاری)', 'Link to Job (Optional)'),
                            prefixIcon: Icon(Icons.link_rounded, color: accent),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          items: [
                            DropdownMenuItem<int?>(
                              value: null,
                              child: Text(_t('Do not link to job', 'کسی کام سے منسلک نہ کریں', 'Do not link to job')),
                            ),
                            ..._jobsList.map((job) {
                              return DropdownMenuItem<int?>(
                                value: job.id,
                                child: Text(_jobDescriptions[job.id] ?? 'Job #${job.id}'),
                              );
                            }),
                          ],
                          onChanged: (val) {
                            setDialogState(() => selectedJobId = val);
                          },
                        ),
                        const SizedBox(height: 16),
                      ],
                      TextFormField(
                        controller: notesController,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: _t('Notes (Optional)', 'تفصیل (اختیاری)', 'Notes (Optional)'),
                          prefixIcon: Icon(Icons.note_rounded, color: accent),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: () async {
                            if (formKey.currentState!.validate()) {
                              final wageVal = double.tryParse(wageController.text.trim()) ?? 0.0;
                              final hoursVal = double.tryParse(hoursController.text.trim()) ?? 8.0;
                              final notesField = '[Attendance] Status: $selectedStatus | Hours: $hoursVal | Wage: $wageVal | Notes: ${notesController.text.trim()}';

                              if (isEdit) {
                                final companion = logToEdit.copyWith(
                                  amount: -wageVal,
                                  note: notesField,
                                  paidAt: selectedDate,
                                  jobId: Value(selectedJobId),
                                );
                                await appDatabase.update(appDatabase.workerPayments).replace(companion);
                                _showSnackBar(_t('Work log updated', 'حاضری اپ ڈیٹ ہو گئی', 'Hazri log update ho gaya'), Colors.green);
                              } else {
                                final companion = WorkerPaymentsCompanion(
                                  userPhone: Value(_userPhone),
                                  workerId: Value(worker.id),
                                  amount: Value(-wageVal),
                                  note: Value(notesField),
                                  paidAt: Value(selectedDate),
                                  jobId: Value(selectedJobId),
                                );
                                await appDatabase.into(appDatabase.workerPayments).insert(companion);
                                _showSnackBar(_t('Work log added', 'حاضری شامل ہو گئی', 'Hazri log shamil ho gaya'), Colors.green);
                              }
                              
                              await WorkerBalanceHelper.syncWorker(worker.id);
                              if (!ctx.mounted) return;
                              _refreshData();
                              Navigator.pop(ctx);
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          child: Text(
                            isEdit 
                                ? _t('Update Work Log', 'اپ ڈیٹ کریں', 'Update Work Log')
                                : _t('Save Work Log', 'محفوظ کریں', 'Save Work Log'),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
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

  Widget _buildSummaryCard(String title, String value, Color color, bool isDark, {bool fullWidth = false}) {
    return Container(
      width: fullWidth ? double.infinity : (MediaQuery.of(context).size.width / 2 - 25),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark ? [const Color(0xFF1E1E1E), const Color(0xFF2A2A2A)] : [Colors.white, const Color(0xFFF8F9FA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
        boxShadow: [BoxShadow(color: color.withValues(alpha: 0.1), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(fontSize: 10, color: Colors.grey[500], fontWeight: FontWeight.w500),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color),
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  Future<bool> _deletePayment(WorkerPayment payment, Worker worker) async {
    try {
      await appDatabase.deleteWorkerPayment(payment.id);
      await WorkerBalanceHelper.syncWorker(worker.id);
      _refreshData();
      _showSnackBar(_t('Payment deleted', 'ادائیگی حذف کر دی گئی', 'Payment delete kar di gayi'), Colors.red);
      return true;
    } catch (e) {
      _showSnackBar(_t('Error deleting payment', 'ادائیگی حذف کرنے میں خرابی', 'Error deleting payment'), Colors.red);
      return false;
    }
  }

  Future<void> _showAddPaymentDialog(Worker worker, {WorkerPayment? paymentToEdit}) async {
    final amountController = TextEditingController(text: paymentToEdit != null ? paymentToEdit.amount.toStringAsFixed(0) : '');
    final noteController = TextEditingController(text: paymentToEdit?.note ?? '');
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = const Color(0xFF2E7D32);
    final totalPaid = await _getTotalPaid(worker.id);
    final pending = worker.seasonalWageTotal - totalPaid + (paymentToEdit?.amount ?? 0);

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.payment, color: primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  paymentToEdit != null 
                      ? _t('Edit Payment', 'ادائیگی میں ترمیم', 'Edit Payment') 
                      : _t('Add Payment', 'ادائیگی شامل کریں', 'Adaiygi Shamil Karein'),
                  style: TextStyle(
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
            ],
          ),
          contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: primary.withValues(alpha: 0.2)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.account_balance_wallet, size: 18, color: primary),
                        const SizedBox(width: 8),
                        Text(
                          _t('Pending', 'بقایا رقم', 'Baqiya'), 
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: isDark ? Colors.white70 : Colors.black87)
                        ),
                      ],
                    ),
                    Text(
                      FormatHelper.formatCurrency(pending), 
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.orange)
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              VoiceTextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                decoration: InputDecoration(
                  labelText: _t('Amount (Rs)', 'رقم (Rs)', 'Raqam (Rs)'),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF2A2A2A) : Colors.grey[100],
                  prefixIcon: const Icon(Icons.money, color: Colors.grey, size: 20),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: primary)),
                ),
              ),
              const SizedBox(height: 16),
              VoiceTextField(
                controller: noteController,
                textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                decoration: InputDecoration(
                  labelText: _t('Note (Optional)', 'نوٹ (اختیاری)', 'Note'),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF2A2A2A) : Colors.grey[100],
                  prefixIcon: const Icon(Icons.note_alt_outlined, color: Colors.grey, size: 20),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: primary)),
                ),
              ),
            ],
          ),
          actionsPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context), 
              child: Text(
                _t('Cancel', 'منسوخ', 'Cancel'), 
                style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null, color: Colors.grey[600], fontWeight: FontWeight.w600)
              )
            ),
            ElevatedButton(
              onPressed: () async {
                final amount = double.tryParse(amountController.text) ?? 0;
                if (amount <= 0) return;
                if (amount > pending) {
                  _showSnackBar(_t('Amount exceeds pending!', 'رقم بقایا سے زیادہ ہے!', 'Raqam baqiya se zyada hai!'), Colors.red);
                  return;
                }

                if (paymentToEdit != null) {
                  await appDatabase.updateWorkerPayment(
                    WorkerPaymentsCompanion(
                      id: Value(paymentToEdit.id),
                      userPhone: Value(_userPhone),
                      workerId: Value(worker.id),
                      amount: Value(amount),
                      note: Value(noteController.text),
                      paidAt: Value(paymentToEdit.paidAt),
                    ),
                  );
                } else {
                  await appDatabase.insertWorkerPayment(
                    WorkerPaymentsCompanion(
                      userPhone: Value(_userPhone),
                      workerId: Value(worker.id),
                      amount: Value(amount),
                      note: Value(noteController.text),
                    ),
                  );
                }
                await WorkerBalanceHelper.syncWorker(worker.id);

                if (!context.mounted) return;
                
                Navigator.pop(context);
                _refreshData();
                _showSnackBar(
                  '✅ ${FormatHelper.formatCurrency(amount)} ${_t('saved', 'محفوظ ہو گئی', 'save ho gayi')}', 
                  Colors.green
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primary, 
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              child: Text(
                paymentToEdit != null ? _t('Update', 'محفوظ کریں', 'Update') : _t('Pay', 'ادا کریں', 'Pay'), 
                style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null, fontWeight: FontWeight.bold)
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddWorkerDialog({Worker? worker}) {
    final nameController = TextEditingController(text: worker?.name ?? '');
    String initialPhone = worker?.phone ?? '';
    String displayPhone = _formatPhoneForDisplay(initialPhone);
    final phoneController = TextEditingController(text: displayPhone);

    String initialWhatsApp = worker?.whatsapp ?? '';
    String displayWhatsApp = initialWhatsApp;
    final whatsappController = TextEditingController(text: displayWhatsApp);

    final addressController = TextEditingController(text: worker?.address ?? '');
    final seasonTotalController = TextEditingController(
      text: worker?.seasonalWageTotal != null ? worker!.seasonalWageTotal.toStringAsFixed(0) : '',
    );
    String selectedRole = worker?.role ?? 'driver';

    DateTime? selectedStartDate = worker?.seasonStart;
    DateTime? selectedEndDate = worker?.seasonEnd;
    String? selectedPhotoPath = worker?.photoPath;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final primary = const Color(0xFF2E7D32);

        return StatefulBuilder(
          builder: (context, setModalState) {
            return Directionality(
              textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
              child: Container(
                padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, top: 20, left: 20, right: 20),
                decoration: BoxDecoration(color: isDark ? const Color(0xFF1E1E1E) : Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(28))),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(child: Container(width: 50, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)))),
                      const SizedBox(height: 20),
                      Text(
                        worker == null ? _t('Add Worker', 'مزدور شامل کریں', 'Mazdoor Shamil Karein') : _t('Edit Worker', 'مزدور تبدیل کریں', 'Mazdoor Tabdeel Karein'),
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF1A1A1A), fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                      ),
                      const SizedBox(height: 24),

                      PersonPhotoHelper.photoPickerTile(
                        context: context,
                        photoPath: selectedPhotoPath,
                        addLabel: _t('Add Photo', 'تصویر شامل کریں', 'Photo Shamil Karein'),
                        changeLabel: _t('Change Photo', 'تصویر بدلیں', 'Photo Tabdeel Karein'),
                        onPick: () async {
                          final path = await PersonPhotoHelper.pickPersonPhoto(context);
                          if (path != null) {
                            setModalState(() => selectedPhotoPath = path);
                          }
                        },
                        onRemove: selectedPhotoPath != null
                            ? () => setModalState(() => selectedPhotoPath = null)
                            : null,
                      ),
                      const SizedBox(height: 20),

                      VoiceTextField(
                        controller: nameController,
                        textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                        decoration: InputDecoration(
                          labelText: _t('Full Name', 'پورا نام', 'Pura Naam'),
                          prefixIcon: isUrdu ? null : const Icon(Icons.person),
                          suffixIcon: isUrdu ? const Icon(Icons.person) : null,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: primary, width: 2)),
                        ),
                      ),
                      const SizedBox(height: 16),

                      PhoneFieldActions(
                        phoneController: phoneController,
                        primaryColor: primary,
                        phoneLabel: _t('Phone Number', 'فون نمبر', 'Phone Number'),
                        saveContactPhoto: PersonPhotoHelper.savePhotoBytes,
                        onContactPicked: (result) async {
                          setModalState(() {
                            if (result.name.isNotEmpty && nameController.text.trim().isEmpty) {
                              nameController.text = result.name;
                            }
                            phoneController.text = _formatPhoneForDisplay(result.phone);
                            if (result.photoPath != null) {
                              selectedPhotoPath = result.photoPath;
                            }
                            if (whatsappController.text.trim().isEmpty) {
                              whatsappController.text = result.phone;
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 16),

                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: VoiceTextField(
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
                                        borderSide: const BorderSide(color: Colors.green, width: 2),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                height: 56,
                                width: 56,
                                decoration: BoxDecoration(color: primary, borderRadius: BorderRadius.circular(14)),
                                child: IconButton(
                                  onPressed: () async {
                                    final result = await Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (context) => const WorkerQRScannerScreen()),
                                    );

                                    if (result != null && result is Map<String, dynamic>) {
                                      if (result.containsKey('link') && result['link'] != null) {
                                        final link = result['link'].toString();
                                        setModalState(() {
                                          whatsappController.text = link;
                                        });
                                        _openWhatsAppLinkDirect(link);
                                        _showSnackBar(
                                          _t('Opening WhatsApp link...', 'واٹس ایپ لنک کھل رہا ہے...', 'WhatsApp link khul raha hai...'),
                                          Colors.green,
                                        );
                                      } else if (result.containsKey('text')) {
                                        final scannedText = result['text'].toString();

                                        if (scannedText.contains('wa.me') ||
                                            scannedText.contains('whatsapp') ||
                                            RegExp(r'^[\d\s\+\(\)\-]{10,}$').hasMatch(scannedText)) {
                                          setModalState(() {
                                            whatsappController.text = scannedText;
                                          });
                                          _openWhatsAppLinkDirect(scannedText);
                                          _showSnackBar(_t('Opening WhatsApp...', 'واٹس ایپ کھل رہا ہے...', 'WhatsApp khul raha hai...'), Colors.green);
                                        } else {
                                          if (nameController.text.trim().isEmpty) {
                                            setModalState(() {
                                              nameController.text = scannedText;
                                            });
                                            _showSnackBar(_t('Text added to name field', 'نام میں متن شامل کر دیا گیا', 'Name mein text include kar diya gaya'), Colors.orange);
                                          } else {
                                            _showSnackBar(_t('QR text scanned but name is already filled', 'QR متن سکین ہوا لیکن نام پہلے سے موجود ہے', 'QR text scanned but name is already filled'), Colors.grey);
                                          }
                                        }
                                      }
                                    }
                                  },
                                  icon: const Icon(Icons.qr_code_scanner, color: Colors.white, size: 26),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (whatsappController.text.isNotEmpty)
                            SizedBox(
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

                      VoiceTextField(
                        controller: addressController,
                        textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                        decoration: InputDecoration(
                          labelText: _t('Address/Village', 'پتہ/گاؤں', 'Pata/Gaon'),
                          prefixIcon: isUrdu ? null : const Icon(Icons.location_on),
                          suffixIcon: isUrdu ? const Icon(Icons.location_on) : null,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: primary, width: 2)),
                        ),
                      ),
                      const SizedBox(height: 16),

                      Text(_t('Role', 'کردار', 'Role'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: isDark ? Colors.white70 : Colors.grey[700])),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _roles.map((role) {
                          final roleValue = role['en']!;
                          final isSelected = selectedRole == roleValue;
                          final displayName = _getRoleDisplayName(roleValue);
                          return GestureDetector(
                            onTap: () => setModalState(() => selectedRole = roleValue),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: isSelected ? primary.withValues(alpha: 0.15) : (isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5)),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: isSelected ? primary : Colors.grey.withValues(alpha: 0.3), width: 1.5),
                              ),
                              child: Text(
                                displayName,
                                style: TextStyle(fontSize: 13, fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal, color: isSelected ? primary : (isDark ? Colors.white70 : Colors.grey[700]), fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),

                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: primary.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: primary.withValues(alpha: 0.2))),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_t('Season Total Payment', 'سیزن کی کل ادائیگی', 'Season Ki Kul Adaiygi'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: primary, fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                            const SizedBox(height: 8),
                            VoiceTextField(
                              controller: seasonTotalController,
                              keyboardType: TextInputType.number,
                              textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                              decoration: InputDecoration(
                                hintText: _t('Total amount for season', 'سیزن کی کل رقم', 'Season ki kul raqam'),
                                prefixIcon: isUrdu ? null : const Icon(Icons.account_balance_wallet, size: 20),
                                suffixIcon: isUrdu ? const Icon(Icons.account_balance_wallet, size: 20) : null,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: Colors.blue.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.blue.withValues(alpha: 0.2))),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_t('Season Start Date', 'سیزن شروع کی تاریخ', 'Season Shuru Ki Tareekh'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.blue, fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                            const SizedBox(height: 8),
                            GestureDetector(
                              onTap: () async {
                                final picked = await showDatePicker(context: context, initialDate: selectedStartDate ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2030));
                                if (picked != null) setModalState(() => selectedStartDate = picked);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(12)),
                                child: Row(
                                  children: [
                                    Icon(Icons.calendar_today, color: Colors.blue, size: 20),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        selectedStartDate != null ? _formatDate(selectedStartDate!) : _t('Select Start Date', 'شروع کی تاریخ منتخب کریں', 'Shuru ki tareekh muntakhib karein'),
                                        style: TextStyle(color: selectedStartDate != null ? (isDark ? Colors.white : Colors.black) : Colors.grey[500], fontSize: 13),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: Colors.teal.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.teal.withValues(alpha: 0.2))),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_t('Season End Date', 'سیزن ختم کی تاریخ', 'Season Khatam Ki Tareekh'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.teal, fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                            const SizedBox(height: 8),
                            GestureDetector(
                              onTap: () async {
                                final picked = await showDatePicker(context: context, initialDate: selectedEndDate ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(2030));
                                if (picked != null) setModalState(() => selectedEndDate = picked);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(12)),
                                child: Row(
                                  children: [
                                    Icon(Icons.calendar_today, color: Colors.teal, size: 20),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        selectedEndDate != null ? _formatDate(selectedEndDate!) : _t('Select End Date', 'ختم کی تاریخ منتخب کریں', 'Khatam ki tareekh muntakhib karein'),
                                        style: TextStyle(color: selectedEndDate != null ? (isDark ? Colors.white : Colors.black) : Colors.grey[500], fontSize: 13),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: () async {
                            if (nameController.text.trim().isEmpty || phoneController.text.trim().isEmpty || seasonTotalController.text.trim().isEmpty) {
                              _showSnackBar(_t('Please fill required fields', 'ضروری خانے بھریں', 'Zaroori fields bharein'), Colors.red);
                              return;
                            }
                            if (selectedStartDate == null || selectedEndDate == null) {
                              _showSnackBar(_t('Please select season start and end dates', 'سیزن شروع اور ختم کی تاریخیں منتخب کریں', 'Season shuru aur khatam ki tareekhen muntakhib karein'), Colors.red);
                              return;
                            }
                            if (selectedEndDate!.isBefore(selectedStartDate!)) {
                              _showSnackBar(_t('End date must be after start date', 'ختم کی تاریخ شروع کی تاریخ کے بعد ہونی چاہیے', 'Khatam ki tareekh shuru ki tareekh ke baad honi chahiye'), Colors.red);
                              return;
                            }

                            String fullPhone = _getFullPhoneNumber(phoneController.text.trim());
                            String fullWhatsApp = _whatsappValueForSave(
                              whatsappController.text,
                              fullPhone,
                            );

                            final seasonTotal = double.tryParse(seasonTotalController.text) ?? 0;
                            if (seasonTotal <= 0) {
                              _showSnackBar(_t('Please enter valid amount', 'درست رقم درج کریں', 'Durust raqam darj karein'), Colors.red);
                              return;
                            }

                            if (worker == null) {
                              await appDatabase.insertWorker(
                                WorkersCompanion(
                                  userPhone: Value(_userPhone),
                                  name: Value(nameController.text.trim()),
                                  phone: Value(fullPhone),
                                  whatsapp: Value(fullWhatsApp),
                                  address: Value(addressController.text.trim()),
                                  role: Value(selectedRole),
                                  seasonalWageTotal: Value(seasonTotal),
                                  seasonStart: Value(selectedStartDate),
                                  seasonEnd: Value(selectedEndDate),
                                  photoPath: Value(selectedPhotoPath),
                                ),
                              );
                            } else {
                              await appDatabase.updateWorker(
                                WorkersCompanion(
                                  id: Value(worker.id),
                                  userPhone: Value(_userPhone),
                                  name: Value(nameController.text.trim()),
                                  phone: Value(fullPhone),
                                  whatsapp: Value(fullWhatsApp),
                                  address: Value(addressController.text.trim()),
                                  role: Value(selectedRole),
                                  seasonalWageTotal: Value(seasonTotal),
                                  seasonalWagePaid: Value(worker.seasonalWagePaid),
                                  seasonStart: Value(selectedStartDate),
                                  seasonEnd: Value(selectedEndDate),
                                  photoPath: Value(selectedPhotoPath),
                                ),
                              );
                            }

                            if (!context.mounted) return;

                            Navigator.pop(context);
                            _refreshData();
                            _showSnackBar(_t('Worker saved!', 'مزدور محفوظ ہو گیا!', 'Mazdoor save ho gaya!'), Colors.green);
                          },
                          style: ElevatedButton.styleFrom(backgroundColor: primary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), elevation: 0),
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

  void _deleteWorker(Worker worker) async {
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
                const Icon(Icons.warning_amber, color: Colors.orange),
                const SizedBox(width: 10),
                Text(_t('Delete Worker', 'مزدور حذف کریں', 'Mazdoor Hatao'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_t('Are you sure you want to delete this worker?', 'کیا آپ واقعی اس مزدور کو حذف کرنا چاہتے ہیں؟', 'Kya aap waqai is mazdoor ko delete karna chahte hain?'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, size: 16, color: Colors.red),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _t('Warning: All payments will be deleted!', 'خبردار: تمام ادائیگیاں حذف ہو جائیں گی!', 'Warning: Tamam adaiygaan delete ho jayengi!'),
                          style: const TextStyle(fontSize: 12, color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_t('Cancel', 'منسوخ', 'Cancel'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null))),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                child: Text(_t('Delete', 'حذف کریں', 'Delete'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
              ),
            ],
          ),
        );
      },
    );

    if (confirm == true) {
      try {
        _lastDeletedWorker = worker;
        _lastDeletedPayments = await _getWorkerPayments(worker.id);
        await appDatabase.deleteWorker(worker.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${_t('Worker deleted', 'مزدور حذف ہو گیا', 'Mazdoor delete ho gaya')}: ${worker.name}', style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
              backgroundColor: Colors.orange,
              duration: const Duration(seconds: 5),
              action: SnackBarAction(
                label: _t('UNDO', 'واپس', 'UNDO'),
                textColor: Colors.white,
                onPressed: () {
                  _undoDelete();
                },
              ),
            ),
          );
          _undoTimer?.cancel();
          _undoTimer = Timer(const Duration(seconds: 5), () {
            if (mounted) {
              _lastDeletedWorker = null;
              _lastDeletedPayments = null;
            }
          });
        }
      } catch (e) {
        if (mounted) _showSnackBar(_t('Error deleting worker', 'مزدور حذف کرنے میں خرابی', 'Error deleting worker'), Colors.red);
      }
    }
  }

  void _undoDelete() async {
    if (_lastDeletedWorker == null) return;
    try {
      final newWorkerId = await appDatabase.insertWorker(
        WorkersCompanion(
          id: Value(_lastDeletedWorker!.id),
          userPhone: Value(_userPhone),
          name: Value(_lastDeletedWorker!.name),
          phone: Value(_lastDeletedWorker!.phone),
          whatsapp: Value(_lastDeletedWorker!.whatsapp ?? ''),
          address: Value(_lastDeletedWorker!.address),
          role: Value(_lastDeletedWorker!.role),
          seasonalWageTotal: Value(_lastDeletedWorker!.seasonalWageTotal),
          seasonalWagePaid: Value(_lastDeletedWorker!.seasonalWagePaid),
          seasonStart: Value(_lastDeletedWorker!.seasonStart),
          seasonEnd: Value(_lastDeletedWorker!.seasonEnd),
        ),
      );
      if (_lastDeletedPayments != null) {
        for (final payment in _lastDeletedPayments!) {
          await appDatabase.insertWorkerPayment(
            WorkerPaymentsCompanion(
              userPhone: Value(_userPhone),
              workerId: Value(newWorkerId),
              amount: Value(payment.amount),
              note: Value(payment.note),
              paidAt: Value(payment.paidAt),
            ),
          );
        }
      }
      if (mounted) {
        _refreshData();
        _showSnackBar(_t('Worker restored!', 'مزدور واپس آ گیا!', 'Mazdoor wapas aa gaya!'), Colors.green);
      }
    } catch (e) {
      if (mounted) _showSnackBar(_t('Error restoring worker', 'مزدور واپس لانے میں خرابی', 'Error restoring worker'), Colors.red);
    } finally {
      _lastDeletedWorker = null;
      _lastDeletedPayments = null;
      _undoTimer?.cancel();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = const Color(0xFF2E7D32);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF8F9FA),
      appBar: AppBar(
          actions: const [LanguageMenuButton()],
        title: Text(
          _t('Workers', 'مزدور', 'Mazdoor'),
          style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
        ),
        centerTitle: true,
        backgroundColor: primary,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        color: primary,
        child: Directionality(
          textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: Column(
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
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: VoiceTextField(
                      controller: _searchController,
                      onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
                      textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
                      decoration: InputDecoration(
                        hintText: _t('Search workers...', 'مزدور تلاش کریں...', 'Mazdoor talash karein...'),
                        hintStyle: TextStyle(color: Colors.grey[500], fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                        hintTextDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
                        prefixIcon: Icon(Icons.search_rounded, color: primary),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(icon: const Icon(Icons.clear_rounded), onPressed: () { _searchController.clear(); setState(() => _searchQuery = ''); })
                            : null,
                        filled: true,
                        fillColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide(color: isDark ? Colors.white.withAlpha(15) : primary.withAlpha(20), width: 1)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide(color: primary, width: 2)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _userPhone.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : StreamBuilder<List<Worker>>(
                  stream: appDatabase.watchAllWorkers(_userPhone),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(child: Text('Error: ${snapshot.error}'));
                    }
                    var workers = snapshot.data ?? [];
                    if (_searchQuery.isNotEmpty) {
                      workers = workers.where((w) =>
                      w.name.toLowerCase().contains(_searchQuery) ||
                          w.phone.toLowerCase().contains(_searchQuery)).toList();
                    }
                    if (workers.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.engineering, size: 80, color: Colors.grey.withValues(alpha: 0.4)),
                            const SizedBox(height: 16),
                            Text(
                              _t('No workers added yet', 'ابھی کوئی مزدور نہیں', 'Abhi koi mazdoor nahi'),
                              style: TextStyle(fontSize: 16, color: Colors.grey[500], fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                            ),
                          ],
                        ),
                      );
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: workers.length,
                      itemBuilder: (context, index) {
                        final worker = workers[index];
                        final colors = [const Color(0xFF7B1FA2), const Color(0xFF1976D2), const Color(0xFF2E7D32), const Color(0xFFF57C00), const Color(0xFFD32F2F)];
                        final cardColor = colors[index % colors.length];
                        final roleDisplay = _getRoleDisplayName(worker.role);
                        final displayPhone = _formatPhoneForDisplay(worker.phone);
                        final whatsappContact = _whatsappContact(worker);
                        return FutureBuilder<List<double>>(
                          future: Future.wait([
                            appDatabase.getTotalPaidToWorker(worker.id),
                            appDatabase.getTotalEarnedByWorker(worker.id),
                          ]),
                          builder: (context, snap) {
                            final data = snap.data ?? [0.0, 0.0];
                            final totalPaid = data[0];
                            final totalEarned = data[1];

                            final isFixed = worker.seasonalWageTotal > 0;
                            final total = isFixed ? worker.seasonalWageTotal : totalEarned;
                            final pending = isFixed ? (worker.seasonalWageTotal - totalPaid) : (totalEarned - totalPaid);
                            final progress = total > 0 ? totalPaid / total : 0.0;

                        return Dismissible(
                          key: Key(worker.id.toString()),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(20)),
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.delete, color: Colors.white, size: 28),
                                Text(_t('Delete', 'حذف', 'Delete'), style: const TextStyle(color: Colors.white, fontSize: 12)),
                              ],
                            ),
                          ),
                          confirmDismiss: (_) async {
                            _deleteWorker(worker);
                            return false;
                          },
                          child: GestureDetector(
                            onTap: () => _showWorkerDetails(worker, cardColor),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: [
                                  BoxShadow(
                                    color: cardColor.withAlpha(isDark ? 30 : 15),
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
                                  color: isDark ? Colors.white.withAlpha(15) : cardColor.withAlpha(20),
                                  width: 1,
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        PersonPhotoHelper.avatar(
                                          photoPath: worker.photoPath,
                                          name: worker.name,
                                          color: cardColor,
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(worker.name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: isDark ? Colors.white : const Color(0xFF1A1A1A), fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null), overflow: TextOverflow.ellipsis),
                                              const SizedBox(height: 4),
                                              GestureDetector(
                                                behavior: HitTestBehavior.opaque,
                                                onTap: () => _openWhatsAppLinkDirect(whatsappContact),
                                                child: Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                  decoration: BoxDecoration(
                                                    color: Colors.green.withValues(alpha: 0.1),
                                                    borderRadius: BorderRadius.circular(20),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      const Icon(Icons.link, size: 14, color: Colors.green),
                                                      const SizedBox(width: 6),
                                                      Text(
                                                        _t('Open Link', 'لنک کھولیں', 'Link Kholain'),
                                                        style: TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.w500),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              GestureDetector(
                                                onTap: () => _makePhoneCall(worker.phone),
                                                child: Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF0F0F0),
                                                    borderRadius: BorderRadius.circular(8),
                                                  ),
                                                  child: Directionality(
                                                    textDirection: TextDirection.ltr,
                                                    child: Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        const Icon(Icons.call, size: 10, color: Colors.blue),
                                                        const SizedBox(width: 4),
                                                        Text(displayPhone.startsWith('+') ? displayPhone : '+92 $displayPhone', style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(roleDisplay, style: TextStyle(fontSize: 11, color: cardColor)),
                                              if (worker.address.isNotEmpty) ...[
                                                const SizedBox(height: 2),
                                                GestureDetector(
                                                  onTap: () => _copyToClipboard(worker.address, _t('Address copied', 'پتہ کاپی ہو گیا', 'Pata copy ho gaya')),
                                                  child: Row(
                                                    children: [
                                                      Icon(Icons.location_on, size: 10, color: Colors.grey[500]),
                                                      const SizedBox(width: 2),
                                                      Expanded(child: Text(worker.address, style: TextStyle(fontSize: 10, color: Colors.grey[500]), overflow: TextOverflow.ellipsis)),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: () => _showWorkerQr(worker, displayPhone, isDark),
                                          icon: Icon(Icons.qr_code, color: cardColor, size: 20),
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                        ),
                                        const SizedBox(width: 8),
                                        IconButton(
                                          onPressed: () => _showAddWorkerDialog(worker: worker),
                                          icon: Icon(Icons.edit, color: cardColor, size: 20),
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: LinearProgressIndicator(
                                        value: progress.clamp(0.0, 1.0),
                                        backgroundColor: Colors.grey.withValues(alpha: 0.2),
                                        valueColor: AlwaysStoppedAnimation(primary),
                                        minHeight: 6,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        _buildInfoChip(Icons.account_balance_wallet, isFixed ? _t('Total', 'کل', 'Total') : _t('Earned', 'کمایا', 'Kamaya'), FormatHelper.formatCurrency(total), isDark, color: Colors.blue),
                                        _buildInfoChip(Icons.payment, _t('Paid', 'ادا', 'Paid'), FormatHelper.formatCurrency(totalPaid), isDark, color: Colors.green),
                                        _buildInfoChip(Icons.pending, _t('Pending', 'بقایا', 'Baqiya'), FormatHelper.formatCurrency(pending), isDark, color: pending > 0 ? Colors.orange : Colors.green),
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
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: ScaleTransition(
        scale: _fabAnim,
        child: FloatingActionButton.extended(
          heroTag: null,
          onPressed: () => _showAddWorkerDialog(),
          backgroundColor: primary,
          foregroundColor: Colors.white,
          icon: isUrdu ? null : const Icon(Icons.person_add),
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isUrdu) const Icon(Icons.person_add),
              if (isUrdu) const SizedBox(width: 4),
              Text(_t('Add Worker', 'مزدور شامل کریں', 'Mazdoor Shamil Karein'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label, String value, bool isDark, {Color? color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark ? [const Color(0xFF2A2A2A), const Color(0xFF1E1E1E)] : [const Color(0xFFF0F0F0), const Color(0xFFF8F9FA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: (color ?? Colors.grey).withValues(alpha: 0.2)),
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