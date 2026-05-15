import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart' show Value;
import 'package:shared_preferences/shared_preferences.dart';
import '../../db/database.dart';
import '../../utils/language_manager.dart';
import '../../main.dart';
import '../../db/database_instance.dart';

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
    String cleaned = phone.replaceAll(RegExp(r'^\+?92'), '');
    if (cleaned.startsWith('0')) cleaned = cleaned.substring(1);
    return cleaned.isEmpty ? phone : cleaned;
  }

  String _getFullPhoneNumber(String phoneWithoutCode) {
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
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

  Future<List<WorkerPayment>> _getWorkerPayments(int workerId) async {
    return await appDatabase.getWorkerPayments(workerId);
  }

  void _showWorkerDetails(Worker worker, Color cardColor) async {
    final payments = await _getWorkerPayments(worker.id);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = const Color(0xFF2E7D32);
    final roleDisplay = _getRoleDisplayName(worker.role);
    final displayPhone = _formatPhoneForDisplay(worker.phone);
    final pending = worker.seasonalWageTotal - worker.seasonalWagePaid;
    final seasonDays = _getSeasonDays(worker);
    final dailyWage = _calculateDailyWage(worker);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      enableDrag: true,
      isDismissible: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return Directionality(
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
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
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
                      const SizedBox(height: 20),
                      Expanded(
                        child: SingleChildScrollView(
                          controller: scrollController,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Column(
                            children: [
                              // Profile Section
                              Container(
                                width: 85,
                                height: 85,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [cardColor, cardColor.withOpacity(0.7)],
                                  ),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 3),
                                  boxShadow: [
                                    BoxShadow(
                                      color: cardColor.withOpacity(0.3),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Text(
                                    worker.name.isNotEmpty ? worker.name[0].toUpperCase() : '?',
                                    style: const TextStyle(
                                      fontSize: 34,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Name with Copy
                              GestureDetector(
                                onTap: () => _copyToClipboard(worker.name, _t('Name copied', 'نام کاپی ہو گیا', 'Naam copy ho gaya')),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: cardColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        worker.name,
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: cardColor,
                                          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Icon(Icons.copy_rounded, size: 16, color: cardColor),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),

                              // Phone with Copy
                              GestureDetector(
                                onTap: () => _copyToClipboard('+92$displayPhone', _t('Phone copied', 'فون کاپی ہو گیا', 'Phone copy ho gaya')),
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
                                        Icon(Icons.copy_rounded, size: 14, color: Colors.grey[500]),
                                        const SizedBox(width: 6),
                                        Text('+92 $displayPhone', style: const TextStyle(fontSize: 13)),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),

                              // Role
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: cardColor.withOpacity(0.1),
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
                                    decoration: BoxDecoration(
                                      color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.copy_rounded, size: 14, color: Colors.grey[500]),
                                        const SizedBox(width: 6),
                                        Text(
                                          worker.address,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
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

                              // Summary Cards - Like Farmer Screen
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  _buildSummaryCard(_t('Season Total', 'سیزن کل', 'Season Kul'), 'Rs ${worker.seasonalWageTotal.toStringAsFixed(0)}', const Color(0xFF2196F3), isDark),
                                  _buildSummaryCard(_t('Total Paid', 'کل ادائیگی', 'Kul Adaigi'), 'Rs ${worker.seasonalWagePaid.toStringAsFixed(0)}', const Color(0xFF4CAF50), isDark),
                                  _buildSummaryCard(_t('Pending', 'بقایا', 'Baqiya'), 'Rs ${pending.toStringAsFixed(0)}', pending > 0 ? const Color(0xFFFF9800) : const Color(0xFF4CAF50), isDark),
                                  _buildSummaryCard(_t('Season Days', 'سیزن دن', 'Season Din'), seasonDays > 0 ? '$seasonDays ${_t('days', 'دن', 'din')}' : _t('Not set', 'سیٹ نہیں', 'Set nahi'), const Color(0xFF9C27B0), isDark),
                                  _buildSummaryCard(_t('Daily Wage', 'یومیہ اجرت', 'Daily Ujrat'), dailyWage > 0 ? 'Rs ${dailyWage.toStringAsFixed(0)}/${_t('day', 'دن', 'din')}' : _t('Not set', 'سیٹ نہیں', 'Set nahi'), const Color(0xFF00BCD4), isDark),
                                ],
                              ),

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

                              const SizedBox(height: 20),

                              // Add Payment Button
                              SizedBox(
                                width: double.infinity,
                                height: 48,
                                child: ElevatedButton.icon(
                                  onPressed: () => _showAddPaymentDialog(worker, cardColor, setModalState),
                                  icon: const Icon(Icons.add_rounded, size: 20),
                                  label: Text(_t('Add Payment', 'ادائیگی شامل کریں', 'Adaiygi Shamil Karein')),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: primary,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Payment History Header
                              Row(
                                children: [
                                  Icon(Icons.history_rounded, size: 18, color: Colors.grey[500]),
                                  const SizedBox(width: 8),
                                  Text(
                                    _t('Payment History', 'ادائیگی کی تاریخ', 'Adaiygi Ki Tareekh'),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: isDark ? Colors.white70 : Colors.grey[700],
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    '${payments.length} ${_t('records', 'ریکارڈز', 'Records')}',
                                    style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Payment List
                              payments.isEmpty
                                  ? Container(
                                padding: const EdgeInsets.all(40),
                                child: Column(
                                  children: [
                                    Icon(Icons.receipt_long_rounded, size: 48, color: Colors.grey.withOpacity(0.4)),
                                    const SizedBox(height: 12),
                                    Text(
                                      _t('No payments yet', 'ابھی کوئی ادائیگی نہیں', 'Abhi koi adaiygi nahi'),
                                      style: TextStyle(color: Colors.grey[500], fontSize: 13, fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                                    ),
                                  ],
                                ),
                              )
                                  : ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: payments.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 8),
                                itemBuilder: (context, index) {
                                  final payment = payments[index];
                                  return _buildPaymentCard(payment, index, worker, isDark, setModalState);
                                },
                              ),
                              const SizedBox(height: 30),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildPaymentCard(WorkerPayment payment, int index, Worker worker, bool isDark, StateSetter setModalState) {
    final primary = const Color(0xFF2E7D32);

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
        child: const Icon(Icons.delete_rounded, color: Colors.white, size: 28),
      ),
      confirmDismiss: (_) async {
        await _deletePayment(payment, worker);
        return false;
      },
      child: GestureDetector(
        onTap: () => _editPayment(payment, worker, setModalState),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.payment_rounded, color: Colors.green, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rs ${payment.amount.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatDateTime(payment.paidAt),
                      style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                    ),
                    if (payment.note.isNotEmpty)
                      Text(
                        payment.note,
                        style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.edit_rounded, size: 12, color: primary),
                    const SizedBox(width: 4),
                    Text(
                      _t('Edit', 'ترمیم', 'Edit'),
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: primary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '#${index + 1}',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.grey[600]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(String title, String value, Color color, bool isDark, {bool fullWidth = false}) {
    return Container(
      width: fullWidth ? double.infinity : (MediaQuery.of(context).size.width / 2 - 25),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark ? [const Color(0xFF1E1E1E), const Color(0xFF2A2A2A)] : [Colors.white, const Color(0xFFF8F9FA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.2)),
        boxShadow: [BoxShadow(color: color.withOpacity(0.1), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(fontSize: 11, color: Colors.grey[500], fontWeight: FontWeight.w500),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color),
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  Future<void> _deletePayment(WorkerPayment payment, Worker worker) async {
    try {
      await appDatabase.deleteWorkerPayment(payment.id);

      final newPaidAmount = worker.seasonalWagePaid - payment.amount;
      await appDatabase.updateWorker(
        WorkersCompanion(
          id: Value(worker.id),
          userPhone: Value(_userPhone),
          name: Value(worker.name),
          phone: Value(worker.phone),
          address: Value(worker.address),
          role: Value(worker.role),
          seasonalWageTotal: Value(worker.seasonalWageTotal),
          seasonalWagePaid: Value(newPaidAmount),
          seasonStart: Value(worker.seasonStart),
          seasonEnd: Value(worker.seasonEnd),
        ),
      );

      if (mounted) {
        _refreshData();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_t('Payment deleted', 'ادائیگی حذف کر دی گئی', 'Payment delete kar di gayi'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_t('Error deleting payment', 'ادائیگی حذف کرنے میں خرابی', 'Error deleting payment'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _editPayment(WorkerPayment payment, Worker worker, StateSetter setModalState) async {
    final amountController = TextEditingController(text: payment.amount.toString());
    final noteController = TextEditingController(text: payment.note);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = const Color(0xFF2E7D32);
    final amountDiff = payment.amount;

    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(_t('Edit Payment', 'ادائیگی میں ترمیم کریں', 'Adaiygi mein tarmeem karein'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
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
                    Text('Rs ${amountDiff.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.orange)),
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
                  prefixIcon: isUrdu ? null : const Text('Rs ', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  suffixIcon: isUrdu ? const Text('Rs ', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)) : null,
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
            TextButton(onPressed: () => Navigator.pop(context), child: Text(_t('Cancel', 'منسوخ', 'Cancel'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null))),
            ElevatedButton(
              onPressed: () async {
                final newAmount = double.tryParse(amountController.text) ?? 0;
                if (newAmount <= 0) return;

                final amountDifference = newAmount - amountDiff;
                final newPaidAmount = worker.seasonalWagePaid + amountDifference;

                await appDatabase.updateWorkerPayment(
                  WorkerPaymentsCompanion(
                    id: Value(payment.id),
                    userPhone: Value(_userPhone),
                    workerId: Value(worker.id),
                    amount: Value(newAmount),
                    note: Value(noteController.text),
                    paidAt: Value(payment.paidAt),
                  ),
                );

                await appDatabase.updateWorker(
                  WorkersCompanion(
                    id: Value(worker.id),
                    userPhone: Value(_userPhone),
                    name: Value(worker.name),
                    phone: Value(worker.phone),
                    address: Value(worker.address),
                    role: Value(worker.role),
                    seasonalWageTotal: Value(worker.seasonalWageTotal),
                    seasonalWagePaid: Value(newPaidAmount),
                    seasonStart: Value(worker.seasonStart),
                    seasonEnd: Value(worker.seasonEnd),
                  ),
                );

                if (mounted) {
                  Navigator.pop(context);
                  _refreshData();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('✏️ ${_t('Payment updated', 'ادائیگی اپڈیٹ ہو گئی', 'Payment update ho gayi')}', style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)), backgroundColor: Colors.blue),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: primary, foregroundColor: Colors.white),
              child: Text(_t('Update', 'اپ ڈیٹ', 'Update'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddPaymentDialog(Worker worker, Color cardColor, StateSetter setModalState) async {
    final amountController = TextEditingController();
    final noteController = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = const Color(0xFF2E7D32);
    final pending = worker.seasonalWageTotal - worker.seasonalWagePaid;

    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(_t('Add Payment', 'ادائیگی شامل کریں', 'Adaiygi Shamil Karein'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: primary.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_t('Pending Amount', 'بقایا رقم', 'Baqiya Raqam'), style: const TextStyle(fontSize: 13)),
                    Text('Rs ${pending.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.orange)),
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
                  prefixIcon: isUrdu ? null : const Text('Rs ', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  suffixIcon: isUrdu ? const Text('Rs ', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)) : null,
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
            TextButton(onPressed: () => Navigator.pop(context), child: Text(_t('Cancel', 'منسوخ', 'Cancel'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null))),
            ElevatedButton(
              onPressed: () async {
                final amount = double.tryParse(amountController.text) ?? 0;
                if (amount <= 0) return;
                if (amount > pending) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_t('Amount exceeds pending!', 'رقم بقایا سے زیادہ ہے!', 'Raqam baqiya se zyada hai!'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)), backgroundColor: Colors.red));
                  return;
                }

                await appDatabase.updateWorker(
                  WorkersCompanion(
                    id: Value(worker.id),
                    userPhone: Value(_userPhone),
                    name: Value(worker.name),
                    phone: Value(worker.phone),
                    address: Value(worker.address),
                    role: Value(worker.role),
                    seasonalWageTotal: Value(worker.seasonalWageTotal),
                    seasonalWagePaid: Value(worker.seasonalWagePaid + amount),
                    seasonStart: Value(worker.seasonStart),
                    seasonEnd: Value(worker.seasonEnd),
                  ),
                );

                await appDatabase.insertWorkerPayment(
                  WorkerPaymentsCompanion(
                    userPhone: Value(_userPhone),
                    workerId: Value(worker.id),
                    amount: Value(amount),
                    note: Value(noteController.text),
                  ),
                );

                if (mounted) {
                  Navigator.pop(context);
                  _refreshData();
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('✅ Rs ${amount.toStringAsFixed(0)} ${_t('paid to', 'ادا کیا', 'ada kiya')} ${worker.name}', style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)), backgroundColor: Colors.green));
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: primary, foregroundColor: Colors.white),
              child: Text(_t('Pay', 'ادا کریں', 'Pay'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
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
    final addressController = TextEditingController(text: worker?.address ?? '');
    final seasonTotalController = TextEditingController(
      text: worker?.seasonalWageTotal != null ? worker!.seasonalWageTotal.toStringAsFixed(0) : '',
    );
    String selectedRole = worker?.role ?? 'driver';

    DateTime? selectedStartDate = worker?.seasonStart;
    DateTime? selectedEndDate = worker?.seasonEnd;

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

                      TextField(
                        controller: nameController,
                        textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                        decoration: InputDecoration(
                          labelText: _t('Full Name', 'پورا نام', 'Pura Naam'),
                          prefixIcon: isUrdu ? null : const Icon(Icons.person_rounded),
                          suffixIcon: isUrdu ? const Icon(Icons.person_rounded) : null,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: primary, width: 2)),
                        ),
                      ),
                      const SizedBox(height: 16),

                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: TextField(
                          controller: phoneController,
                          keyboardType: TextInputType.phone,
                          textAlign: TextAlign.left,
                          decoration: InputDecoration(
                            labelText: _t('Phone Number', 'فون نمبر', 'Phone Number'),
                            prefixIcon: const Icon(Icons.phone_rounded),
                            prefixText: '+92 ',
                            prefixStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                            hintText: '3XX XXXXXXX',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: primary, width: 2)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      TextField(
                        controller: addressController,
                        textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                        decoration: InputDecoration(
                          labelText: _t('Address/Village', 'پتہ/گاؤں', 'Pata/Gaon'),
                          prefixIcon: isUrdu ? null : const Icon(Icons.location_on_rounded),
                          suffixIcon: isUrdu ? const Icon(Icons.location_on_rounded) : null,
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
                                color: isSelected ? primary.withOpacity(0.15) : (isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5)),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: isSelected ? primary : Colors.grey.withOpacity(0.3), width: 1.5),
                              ),
                              child: Text(
                                displayName,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                  color: isSelected ? primary : (isDark ? Colors.white70 : Colors.grey[700]),
                                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),

                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: primary.withOpacity(0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: primary.withOpacity(0.2))),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_t('Season Total Payment', 'سیزن کی کل ادائیگی', 'Season Ki Kul Adaiygi'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: primary, fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                            const SizedBox(height: 8),
                            TextField(
                              controller: seasonTotalController,
                              keyboardType: TextInputType.number,
                              textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                              decoration: InputDecoration(
                                hintText: _t('Total amount for season', 'سیزن کی کل رقم', 'Season ki kul raqam'),
                                prefixIcon: isUrdu ? null : Container(width: 40, alignment: Alignment.center, child: const Text('Rs', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold))),
                                suffixIcon: isUrdu ? Container(width: 40, alignment: Alignment.center, child: const Text('Rs', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold))) : null,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: Colors.blue.withOpacity(0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.blue.withOpacity(0.2))),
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
                                    Icon(Icons.calendar_today_rounded, color: Colors.blue, size: 20),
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
                        decoration: BoxDecoration(color: Colors.teal.withOpacity(0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.teal.withOpacity(0.2))),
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
                                    Icon(Icons.calendar_today_rounded, color: Colors.teal, size: 20),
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
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_t('Please fill required fields', 'ضروری خانے بھریں', 'Zaroori fields bharein'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)), backgroundColor: Colors.red));
                              return;
                            }
                            if (selectedStartDate == null || selectedEndDate == null) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_t('Please select season start and end dates', 'سیزن شروع اور ختم کی تاریخیں منتخب کریں', 'Season shuru aur khatam ki tareekhen muntakhib karein'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)), backgroundColor: Colors.red));
                              return;
                            }
                            if (selectedEndDate!.isBefore(selectedStartDate!)) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_t('End date must be after start date', 'ختم کی تاریخ شروع کی تاریخ کے بعد ہونی چاہیے', 'Khatam ki tareekh shuru ki tareekh ke baad honi chahiye'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)), backgroundColor: Colors.red));
                              return;
                            }

                            String fullPhone = _getFullPhoneNumber(phoneController.text.trim());
                            final seasonTotal = double.tryParse(seasonTotalController.text) ?? 0;
                            if (seasonTotal <= 0) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_t('Please enter valid amount', 'درست رقم درج کریں', 'Durust raqam darj karein'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)), backgroundColor: Colors.red));
                              return;
                            }

                            if (worker == null) {
                              await appDatabase.insertWorker(
                                WorkersCompanion(
                                  userPhone: Value(_userPhone),
                                  name: Value(nameController.text.trim()),
                                  phone: Value(fullPhone),
                                  address: Value(addressController.text.trim()),
                                  role: Value(selectedRole),
                                  seasonalWageTotal: Value(seasonTotal),
                                  seasonStart: Value(selectedStartDate),
                                  seasonEnd: Value(selectedEndDate),
                                ),
                              );
                            } else {
                              await appDatabase.updateWorker(
                                WorkersCompanion(
                                  id: Value(worker.id),
                                  userPhone: Value(_userPhone),
                                  name: Value(nameController.text.trim()),
                                  phone: Value(fullPhone),
                                  address: Value(addressController.text.trim()),
                                  role: Value(selectedRole),
                                  seasonalWageTotal: Value(seasonTotal),
                                  seasonalWagePaid: Value(worker.seasonalWagePaid),
                                  seasonStart: Value(selectedStartDate),
                                  seasonEnd: Value(selectedEndDate),
                                ),
                              );
                            }

                            if (mounted) {
                              Navigator.pop(context);
                              _refreshData();
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_t('Worker saved!', 'مزدور محفوظ ہو گیا!', 'Mazdoor save ho gaya!'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)), backgroundColor: Colors.green));
                            }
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
            title: Text(_t('Delete Worker', 'مزدور حذف کریں', 'Mazdoor Hatao'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
            content: Text(_t('Are you sure? All payments will be deleted!', 'کیا آپ یقین رکھتے ہیں؟ تمام ادائیگیاں حذف ہو جائیں گی!', 'Kya aap sure hain? Tamam adaiygaan delete ho jayengi!'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_t('Cancel', 'منسوخ', 'Cancel'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null))),
              ElevatedButton(onPressed: () => Navigator.pop(context, true), style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white), child: Text(_t('Delete', 'حذف', 'Delete'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null))),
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
          _refreshData();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${_t('Worker deleted', 'مزدور حذف ہو گیا', 'Mazdoor delete ho gaya')}: ${worker.name}', style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
              action: SnackBarAction(label: _t('UNDO', 'واپس', 'UNDO'), onPressed: () => _undoDelete(), textColor: Colors.orange),
              duration: const Duration(seconds: 5),
            ),
          );
          _undoTimer = Timer(const Duration(seconds: 5), () { if (mounted) { _lastDeletedWorker = null; _lastDeletedPayments = null; } });
        }
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_t('Error deleting worker', 'مزدور حذف کرنے میں خرابی', 'Error deleting worker'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)), backgroundColor: Colors.red));
      }
    }
  }

  void _undoDelete() async {
    if (_lastDeletedWorker == null) return;
    try {
      final newWorkerId = await appDatabase.insertWorker(
        WorkersCompanion(
          userPhone: Value(_userPhone),
          name: Value(_lastDeletedWorker!.name),
          phone: Value(_lastDeletedWorker!.phone),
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
          await appDatabase.insertWorkerPayment(WorkerPaymentsCompanion(
            userPhone: Value(_userPhone),
            workerId: Value(newWorkerId),
            amount: Value(payment.amount),
            note: Value(payment.note),
            paidAt: Value(payment.paidAt),
          ));
        }
      }
      if (mounted) {
        _refreshData();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_t('Worker restored!', 'مزدور واپس آ گیا!', 'Mazdoor wapas aa gaya!'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)), backgroundColor: Colors.green));
      }
    } finally { _lastDeletedWorker = null; _lastDeletedPayments = null; _undoTimer?.cancel(); }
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
                    Icon(Icons.engineering_outlined, size: 80, color: Colors.grey.withOpacity(0.4)),
                    const SizedBox(height: 16),
                    Text(
                      _t('No workers added yet', 'ابھی کوئی مزدور نہیں', 'Abhi koi mazdoor nahi'),
                      style: TextStyle(fontSize: 16, color: Colors.grey[500], fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                    ),
                  ],
                ),
              );
            }
            return Column(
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
                        hintText: _t('Search workers...', 'مزدور تلاش کریں...', 'Mazdoor talash karein...'),
                        hintStyle: TextStyle(color: Colors.grey[500]),
                        prefixIcon: isUrdu && _searchQuery.isNotEmpty
                            ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                            : (isUrdu ? null : Icon(Icons.search_rounded, color: primary)),
                        suffixIcon: !isUrdu && _searchQuery.isNotEmpty
                            ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                            : (isUrdu ? Icon(Icons.search_rounded, color: primary) : null),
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
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: workers.length,
                    itemBuilder: (context, index) {
                      final worker = workers[index];
                      final colors = [const Color(0xFF7B1FA2), const Color(0xFF1976D2), const Color(0xFF2E7D32), const Color(0xFFF57C00), const Color(0xFFD32F2F)];
                      final cardColor = colors[index % colors.length];
                      final roleDisplay = _getRoleDisplayName(worker.role);
                      final displayPhone = _formatPhoneForDisplay(worker.phone);
                      final paid = worker.seasonalWagePaid;
                      final total = worker.seasonalWageTotal;
                      final pending = total - paid;
                      final progress = total > 0 ? paid / total : 0.0;

                      return TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: Duration(milliseconds: 300 + (index * 80)),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, child) {
                          return Opacity(
                            opacity: value.clamp(0.0, 1.0),
                            child: Transform.translate(
                              offset: Offset(0, 20 * (1 - value.clamp(0.0, 1.0))),
                              child: child,
                            ),
                          );
                        },
                        child: Dismissible(
                          key: Key(worker.id.toString()),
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
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.delete_rounded, color: Colors.white, size: 28),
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
                            child: Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              elevation: 2,
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  gradient: LinearGradient(
                                    colors: isDark ? [const Color(0xFF1E1E1E), const Color(0xFF2A2A2A)] : [Colors.white, const Color(0xFFF8F9FA)],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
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
                                              worker.name.isNotEmpty ? worker.name[0].toUpperCase() : '?',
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
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                worker.name,
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w700,
                                                  color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                                                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 4),
                                              GestureDetector(
                                                onTap: () => _copyToClipboard('+92$displayPhone', _t('Phone copied', 'فون کاپی ہو گیا', 'Phone copy ho gaya')),
                                                child: Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF0F0F0),
                                                    borderRadius: BorderRadius.circular(8),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Icon(Icons.copy_rounded, size: 10, color: Colors.grey[500]),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        '+92 $displayPhone',
                                                        style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                roleDisplay,
                                                style: TextStyle(fontSize: 11, color: cardColor),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: () => _showAddWorkerDialog(worker: worker),
                                          icon: Icon(Icons.edit_rounded, color: cardColor, size: 20),
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: LinearProgressIndicator(
                                        value: progress.clamp(0.0, 1.0),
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
                                        _buildInfoChip(Icons.currency_rupee_rounded, _t('Total', 'کل', 'Total'), 'Rs $total', isDark, color: Colors.blue),
                                        _buildInfoChip(Icons.payments_rounded, _t('Paid', 'ادا', 'Paid'), 'Rs $paid', isDark, color: Colors.green),
                                        _buildInfoChip(Icons.pending_rounded, _t('Pending', 'بقایا', 'Baqiya'), 'Rs $pending', isDark, color: pending > 0 ? Colors.orange : Colors.green),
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
                  ),
                ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: ScaleTransition(
        scale: _fabAnim,
        child: FloatingActionButton.extended(
          onPressed: () => _showAddWorkerDialog(),
          backgroundColor: primary,
          foregroundColor: Colors.white,
          icon: isUrdu ? null : const Icon(Icons.person_add_rounded),
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isUrdu) const Icon(Icons.person_add_rounded),
              if (isUrdu) const SizedBox(width: 4),
              Text(
                _t('Add Worker', 'مزدور شامل کریں', 'Mazdoor Shamil Karein'),
                style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
              ),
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
        border: Border.all(color: (color ?? Colors.grey).withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color ?? Colors.grey[600]),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 9, color: Colors.grey[500])),
          const SizedBox(width: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: color ?? (isDark ? Colors.white : Colors.grey[800]),
            ),
          ),
        ],
      ),
    );
  }
}