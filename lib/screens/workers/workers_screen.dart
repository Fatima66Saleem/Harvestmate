import 'dart:async';
import 'package:flutter/material.dart';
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
    if (_selectedLang == 'roman_ur') return roman;
    return en;
  }

  bool get isUrdu => _selectedLang == 'ur';
  bool get isRoman => _selectedLang == 'roman_ur';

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
    } else if (_selectedLang == 'roman_ur') {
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
    return cleaned == phone ? phone : cleaned;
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

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  String _formatDateTime(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  // Calculate daily wage from season dates
  double _calculateDailyWage(Worker worker) {
    if (worker.seasonStart != null && worker.seasonEnd != null) {
      int seasonDays = worker.seasonEnd!.difference(worker.seasonStart!).inDays + 1;
      if (seasonDays > 0 && worker.seasonalWageTotal > 0) {
        return worker.seasonalWageTotal / seasonDays;
      }
    }
    return 0;
  }

  // Get season days count
  int _getSeasonDays(Worker worker) {
    if (worker.seasonStart != null && worker.seasonEnd != null) {
      return worker.seasonEnd!.difference(worker.seasonStart!).inDays + 1;
    }
    return 0;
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
    if (mounted) {
      setState(() {});
    }
  }

  Future<List<WorkerPayment>> _getWorkerPayments(int workerId) async {
    return await appDatabase.getWorkerPayments(workerId);
  }

  Future<void> _showWorkerDetails(Worker worker, Color cardColor) async {
    final payments = await _getWorkerPayments(worker.id);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final roleDisplay = _getRoleDisplayName(worker.role);
    final displayPhone = _formatPhoneForDisplay(worker.phone);
    final pending = worker.seasonalWageTotal - worker.seasonalWagePaid;
    final seasonDays = _getSeasonDays(worker);
    final dailyWage = _calculateDailyWage(worker);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return Directionality(
            textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
            child: Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: cardColor.withOpacity(0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              worker.name.isNotEmpty ? worker.name[0].toUpperCase() : '?',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: cardColor,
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
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? Colors.white : Colors.black,
                                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  '+92 $displayPhone',
                                  style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                                ),
                              ),
                              Text(
                                roleDisplay.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: cardColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            Navigator.pop(context);
                            _showAddWorkerDialog(worker: worker);
                          },
                          icon: Icon(Icons.edit_rounded, color: cardColor, size: 22),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildInfoCard(
                            title: _t('Season Total', 'سیزن کل', 'Season Kul'),
                            value: 'Rs ${worker.seasonalWageTotal.toStringAsFixed(0)}',
                            color: primary,
                            icon: Icons.calendar_month_rounded,
                            isDark: isDark,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildInfoCard(
                            title: _t('Total Paid', 'کل ادائیگی', 'Kul Adaigi'),
                            value: 'Rs ${worker.seasonalWagePaid.toStringAsFixed(0)}',
                            color: Colors.green,
                            icon: Icons.payments_rounded,
                            isDark: isDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildInfoCard(
                            title: _t('Pending', 'بقایا', 'Baqiya'),
                            value: 'Rs ${pending.toStringAsFixed(0)}',
                            color: pending > 0 ? Colors.orange : Colors.green,
                            icon: Icons.pending_rounded,
                            isDark: isDark,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildInfoCard(
                            title: _t('Season Days', 'سیزن دن', 'Season Din'),
                            value: seasonDays > 0 ? '$seasonDays ${_t('days', 'دن', 'din')}' : _t('Not set', 'سیٹ نہیں', 'Set nahi'),
                            color: Colors.blue,
                            icon: Icons.calendar_today_rounded,
                            isDark: isDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (seasonDays > 0) ...[
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildInfoCard(
                              title: _t('Daily Wage', 'یومیہ اجرت', 'Daily Ujrat'),
                              value: 'Rs ${dailyWage.toStringAsFixed(0)}/${_t('day', 'دن', 'din')}',
                              color: Colors.purple,
                              icon: Icons.calculate_rounded,
                              isDark: isDark,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildInfoCard(
                              title: _t('Season Period', 'سیزن مدت', 'Season Muddat'),
                              value: worker.seasonStart != null && worker.seasonEnd != null
                                  ? '${_formatDate(worker.seasonStart!)} - ${_formatDate(worker.seasonEnd!)}'
                                  : _t('Not set', 'سیٹ نہیں', 'Set nahi'),
                              color: Colors.teal,
                              icon: Icons.date_range_rounded,
                              isDark: isDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _showAddPaymentDialog(worker, cardColor, setModalState),
                        icon: const Icon(Icons.add_rounded, size: 20),
                        label: Text(_t('Add Payment', 'ادائیگی شامل کریں', 'Adaiygi Shamil Karein')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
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
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: payments.isEmpty
                        ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.receipt_long_rounded, size: 48, color: Colors.grey.withOpacity(0.4)),
                          const SizedBox(height: 12),
                          Text(
                            _t('No payments yet', 'ابھی کوئی ادائیگی نہیں', 'Abhi koi adaiygi nahi'),
                            style: TextStyle(color: Colors.grey[500], fontSize: 13),
                          ),
                        ],
                      ),
                    )
                        : ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: payments.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final payment = payments[index];
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF8F9FA),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: Colors.green.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.payment_rounded, color: Colors.green, size: 20),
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
                                        fontSize: 14,
                                        color: Colors.green,
                                      ),
                                    ),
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
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoCard({
    required String title,
    required String value,
    required Color color,
    required IconData icon,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  void _showAddPaymentDialog(Worker worker, Color cardColor, StateSetter setModalState) async {
    final amountController = TextEditingController();
    final noteController = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final pending = worker.seasonalWageTotal - worker.seasonalWagePaid;

    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            _t('Add Payment', 'ادائیگی شامل کریں', 'Adaiygi Shamil Karein'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
          ),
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
                    Text(
                      _t('Pending Amount', 'بقایا رقم', 'Baqiya Raqam'),
                      style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                    ),
                    Text(
                      'Rs ${pending.toStringAsFixed(0)}',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primary),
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
                  labelText: _t('Amount (PKR)', 'رقم (روپے)', 'Raqam (Rupees)'),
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
                  labelText: _t('Note (Optional)', 'نوٹ (اختیاری)', 'Note (Ikhtiyari)'),
                  prefixIcon: isUrdu ? null : const Icon(Icons.note_rounded),
                  suffixIcon: isUrdu ? const Icon(Icons.note_rounded) : null,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(_t('Cancel', 'منسوخ', 'Cancel')),
            ),
            ElevatedButton(
              onPressed: () async {
                final amount = double.tryParse(amountController.text) ?? 0;
                if (amount <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(_t('Enter valid amount', 'درست رقم درج کریں', 'Durust raqam darj karein'))),
                  );
                  return;
                }
                if (amount > pending) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(_t('Amount exceeds pending!', 'رقم بقایا سے زیادہ ہے!', 'Raqam baqiya se zyada hai!')),
                      backgroundColor: Colors.red,
                    ),
                  );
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
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('✅ Rs ${amount.toStringAsFixed(0)} ${_t('paid to', 'ادا کیا', 'ada kiya')} ${worker.name}'),
                      backgroundColor: Colors.green,
                    ),
                  );
                  _refreshData();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: cardColor,
                foregroundColor: Colors.white,
              ),
              child: Text(_t('Pay', 'ادا کریں', 'Pay')),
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
      text: worker?.seasonalWageTotal != null
          ? worker!.seasonalWageTotal.toStringAsFixed(0)
          : '',
    );
    String selectedRole = worker?.role ?? 'driver';

    // Season dates
    DateTime? selectedStartDate = worker?.seasonStart;
    DateTime? selectedEndDate = worker?.seasonEnd;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final primary = Theme.of(context).colorScheme.primary;

        return StatefulBuilder(
          builder: (context, setModalState) {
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
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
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
                        worker == null
                            ? _t('Add Worker', 'مزدور شامل کریں', 'Mazdoor Shamil Karein')
                            : _t('Edit Worker', 'مزدور تبدیل کریں', 'Mazdoor Tabdeel Karein'),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                        ),
                      ),
                      const SizedBox(height: 20),

                      TextField(
                        controller: nameController,
                        textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                        decoration: InputDecoration(
                          labelText: _t('Full Name', 'پورا نام', 'Pura Naam'),
                          labelStyle: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                          prefixIcon: isUrdu ? null : const Icon(Icons.person_rounded),
                          suffixIcon: isUrdu ? const Icon(Icons.person_rounded) : null,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 14),

                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: TextField(
                          controller: phoneController,
                          keyboardType: TextInputType.phone,
                          textAlign: TextAlign.left,
                          decoration: InputDecoration(
                            labelText: _t('Phone Number', 'فون نمبر', 'Phone Number'),
                            labelStyle: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                            prefixIcon: const Icon(Icons.phone_rounded),
                            prefixText: '+92 ',
                            prefixStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                            hintText: '3XX XXXXXXX',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      TextField(
                        controller: addressController,
                        textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                        decoration: InputDecoration(
                          labelText: _t('Address/Village', 'پتہ/گاؤں', 'Pata/Gaon'),
                          labelStyle: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                          prefixIcon: isUrdu ? null : const Icon(Icons.location_on_rounded),
                          suffixIcon: isUrdu ? const Icon(Icons.location_on_rounded) : null,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 14),

                      Text(
                        _t('Role', 'کردار', 'Role'),
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                        textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: _roles.map((role) {
                          final roleValue = role['en']!;
                          final isSelected = selectedRole == roleValue;
                          final displayName = _getRoleDisplayName(roleValue);
                          return GestureDetector(
                            onTap: () => setModalState(() => selectedRole = roleValue),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: isSelected ? primary.withOpacity(0.15) : Colors.transparent,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isSelected ? primary : Colors.grey.withOpacity(0.3),
                                  width: 1.5,
                                ),
                              ),
                              child: Text(
                                displayName,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                  color: isSelected ? primary : Colors.grey[600],
                                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),

                      // Season Total Payment
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: primary.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: primary.withOpacity(0.2)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _t('Season Total Payment', 'سیزن کی کل ادائیگی', 'Season Ki Kul Adaiygi'),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: primary,
                                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: seasonTotalController,
                              keyboardType: TextInputType.number,
                              textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                              decoration: InputDecoration(
                                hintText: _t('Total amount for season', 'سیزن کی کل رقم', 'Season ki kul raqam'),
                                prefixIcon: isUrdu ? null : const Icon(Icons.currency_rupee_rounded),
                                suffixIcon: isUrdu ? const Icon(Icons.currency_rupee_rounded) : null,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Season Start Date
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.blue.withOpacity(0.2)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _t('Season Start Date', 'سیزن شروع کی تاریخ', 'Season Shuru Ki Tareekh'),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.blue,
                                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                              ),
                            ),
                            const SizedBox(height: 8),
                            GestureDetector(
                              onTap: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: selectedStartDate ?? DateTime.now(),
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime(2030),
                                );
                                if (picked != null) {
                                  setModalState(() => selectedStartDate = picked);
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.calendar_today_rounded, color: Colors.blue, size: 20),
                                    const SizedBox(width: 12),
                                    Text(
                                      selectedStartDate != null
                                          ? _formatDate(selectedStartDate!)
                                          : _t('Select Start Date', 'شروع کی تاریخ منتخب کریں', 'Shuru ki tareekh muntakhib karein'),
                                      style: TextStyle(
                                        color: selectedStartDate != null
                                            ? (isDark ? Colors.white : Colors.black)
                                            : Colors.grey[500],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Season End Date
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.teal.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.teal.withOpacity(0.2)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _t('Season End Date', 'سیزن ختم کی تاریخ', 'Season Khatam Ki Tareekh'),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.teal,
                                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                              ),
                            ),
                            const SizedBox(height: 8),
                            GestureDetector(
                              onTap: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: selectedEndDate ?? DateTime.now(),
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime(2030),
                                );
                                if (picked != null) {
                                  setModalState(() => selectedEndDate = picked);
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.calendar_today_rounded, color: Colors.teal, size: 20),
                                    const SizedBox(width: 12),
                                    Text(
                                      selectedEndDate != null
                                          ? _formatDate(selectedEndDate!)
                                          : _t('Select End Date', 'ختم کی تاریخ منتخب کریں', 'Khatam ki tareekh muntakhib karein'),
                                      style: TextStyle(
                                        color: selectedEndDate != null
                                            ? (isDark ? Colors.white : Colors.black)
                                            : Colors.grey[500],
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
                            if (nameController.text.trim().isEmpty ||
                                phoneController.text.trim().isEmpty ||
                                seasonTotalController.text.trim().isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(_t('Please fill required fields', 'ضروری خانے بھریں', 'Zaroori fields bharein')),
                                  backgroundColor: Colors.red,
                                ),
                              );
                              return;
                            }

                            if (selectedStartDate == null || selectedEndDate == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(_t('Please select season start and end dates', 'سیزن شروع اور ختم کی تاریخیں منتخب کریں', 'Season shuru aur khatam ki tareekhen muntakhib karein')),
                                  backgroundColor: Colors.red,
                                ),
                              );
                              return;
                            }

                            if (selectedEndDate!.isBefore(selectedStartDate!)) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(_t('End date must be after start date', 'ختم کی تاریخ شروع کی تاریخ کے بعد ہونی چاہیے', 'Khatam ki tareekh shuru ki tareekh ke baad honi chahiye')),
                                  backgroundColor: Colors.red,
                                ),
                              );
                              return;
                            }

                            String fullPhone = _getFullPhoneNumber(phoneController.text.trim());
                            final seasonTotal = double.tryParse(seasonTotalController.text) ?? 0;

                            if (seasonTotal <= 0) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(_t('Please enter valid amount', 'درست رقم درج کریں', 'Durust raqam darj karein')),
                                  backgroundColor: Colors.red,
                                ),
                              );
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
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(_t('Worker saved!', 'مزدور محفوظ ہو گیا!', 'Mazdoor save ho gaya!')),
                                  backgroundColor: Colors.green,
                                ),
                              );
                              _refreshData();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          child: Text(
                            _t('Save', 'محفوظ کریں', 'Save Karein'),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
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
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text(_t('Delete Worker', 'مزدور حذف کریں', 'Mazdoor Hatao')),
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
      },
    );

    if (confirm == true) {
      try {
        _lastDeletedWorker = worker;
        _lastDeletedPayments = await _getWorkerPayments(worker.id);
        await appDatabase.deleteWorker(worker.id);

        if (mounted) {
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${_t('Worker deleted', 'مزدور حذف ہو گیا', 'Mazdoor delete ho gaya')}: ${worker.name}'),
              action: SnackBarAction(
                label: _t('UNDO', 'واپس', 'UNDO'),
                onPressed: () => _undoDelete(),
                textColor: Colors.orange,
              ),
              duration: const Duration(seconds: 5),
              behavior: SnackBarBehavior.floating,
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
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_t('Error deleting worker', 'مزدور حذف کرنے میں خرابی', 'Error deleting worker')),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  void _undoDelete() async {
    if (_lastDeletedWorker == null) return;

    try {
      await appDatabase.insertWorker(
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

      if (_lastDeletedPayments != null && _lastDeletedPayments!.isNotEmpty) {
        for (final payment in _lastDeletedPayments!) {
          await appDatabase.insertWorkerPayment(
            WorkerPaymentsCompanion(
              userPhone: Value(_userPhone),
              workerId: Value(payment.workerId),
              amount: Value(payment.amount),
              note: Value(payment.note),
              paidAt: Value(payment.paidAt),
            ),
          );
        }
      }

      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_t('Worker restored!', 'مزدور واپس آ گیا!', 'Mazdoor wapas aa gaya!')),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_t('Error restoring worker', 'مزدور واپس لانے میں خرابی', 'Error restoring worker')),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      _lastDeletedWorker = null;
      _lastDeletedPayments = null;
      _undoTimer?.cancel();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refreshData,
        color: primary,
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
                textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                decoration: InputDecoration(
                  hintText: _t('Search workers...', 'مزدور تلاش کریں...', 'Mazdoor talash karein...'),
                  hintStyle: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                  prefixIcon: isUrdu ? null : const Icon(Icons.search_rounded),
                  suffixIcon: isUrdu
                      ? (_searchQuery.isNotEmpty
                      ? IconButton(
                    icon: const Icon(Icons.clear_rounded),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  )
                      : const Icon(Icons.search_rounded))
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
                  fillColor: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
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
                          Icon(Icons.engineering_outlined,
                              size: 80, color: Colors.grey.withOpacity(0.4)),
                          const SizedBox(height: 16),
                          Text(
                            _t('No workers added yet', 'ابھی کوئی مزدور نہیں', 'Abhi koi mazdoor nahi'),
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[500],
                              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: workers.length,
                    itemBuilder: (context, index) {
                      final worker = workers[index];
                      final colors = [
                        const Color(0xFF7B1FA2),
                        const Color(0xFF1976D2),
                        const Color(0xFF2E7D32),
                        const Color(0xFFF57C00),
                        const Color(0xFFD32F2F),
                      ];
                      final cardColor = colors[index % colors.length];
                      final roleDisplay = _getRoleDisplayName(worker.role);
                      final displayPhone = _formatPhoneForDisplay(worker.phone);
                      final pending = worker.seasonalWageTotal - worker.seasonalWagePaid;

                      return Dismissible(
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
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.delete_rounded, color: Colors.white, size: 28),
                              Text('Delete', style: TextStyle(color: Colors.white, fontSize: 12)),
                            ],
                          ),
                        ),
                        confirmDismiss: (_) async {
                          _deleteWorker(worker);
                          return false;
                        },
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: Duration(milliseconds: 300 + (index * 100)),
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
                          child: GestureDetector(
                            onTap: () => _showWorkerDetails(worker, cardColor),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.06),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 50,
                                    height: 50,
                                    decoration: BoxDecoration(
                                      color: cardColor.withOpacity(0.12),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Text(
                                        worker.name.isNotEmpty ? worker.name[0].toUpperCase() : '?',
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: cardColor,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          worker.name,
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            color: isDark ? Colors.white : Colors.black,
                                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Directionality(
                                          textDirection: TextDirection.ltr,
                                          child: Text(
                                            '+92 $displayPhone',
                                            style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                          ),
                                        ),
                                        Text(
                                          roleDisplay,
                                          style: TextStyle(fontSize: 11, color: cardColor),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.green.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          'Rs ${worker.seasonalWagePaid.toStringAsFixed(0)}',
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.green),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _t('Paid', 'ادا', 'Paid'),
                                        style: TextStyle(fontSize: 9, color: Colors.grey[500]),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 8),
                                  IconButton(
                                    onPressed: () => _showAddWorkerDialog(worker: worker),
                                    icon: Icon(Icons.edit_rounded, color: cardColor, size: 20),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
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
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: ScaleTransition(
        scale: _fabAnim,
        child: FloatingActionButton.extended(
          onPressed: () => _showAddWorkerDialog(),
          backgroundColor: primary,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.person_add_rounded),
          label: Text(
            _t('Add Worker', 'مزدور شامل کریں', 'Mazdoor Shamil Karein'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
          ),
        ),
      ),
    );
  }
}