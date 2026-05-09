import 'dart:async';
import 'package:flutter/material.dart';
import 'package:drift/drift.dart' show Value;
import 'package:shared_preferences/shared_preferences.dart';
import '../../db/database.dart';
import '../../utils/language_manager.dart';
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

  // For undo functionality
  Worker? _lastDeletedWorker;
  Timer? _undoTimer;

  // Get role display name based on language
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
    return roleEn; // English
  }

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
    _fabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _fabAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _fabController, curve: Curves.easeOut),
    );
    _fabController.forward();
  }

  Future<void> _loadUserPhone() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _userPhone = prefs.getString('phone') ?? '');
  }

  Future<void> _loadLanguage() async {
    final lang = await LanguageManager.getSavedLanguage();
    setState(() => _selectedLang = lang);
  }

  String _t(String en, String ur, String roman) {
    if (_selectedLang == 'ur') return ur;
    if (_selectedLang == 'roman_ur') return roman;
    return en;
  }

  bool get isUrdu => _selectedLang == 'ur';

  Future<void> _refreshData() async {
    await Future.delayed(const Duration(milliseconds: 500));
    setState(() {});
  }

  @override
  void dispose() {
    _fabController.dispose();
    _searchController.dispose();
    _undoTimer?.cancel();
    super.dispose();
  }

  void _showAddWorkerDialog({Worker? worker}) {
    final nameController = TextEditingController(text: worker?.name ?? '');
    final phoneController = TextEditingController(text: worker?.phone ?? '');
    final addressController = TextEditingController(text: worker?.address ?? '');
    final wageController = TextEditingController(
        text: worker?.wagePerDay != null
            ? worker!.wagePerDay.toStringAsFixed(0)
            : '');
    String selectedRole = worker?.role ?? 'driver';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final primary = Theme.of(context).colorScheme.primary;

        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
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
                      decoration: InputDecoration(
                        labelText: _t('Full Name', 'پورا نام', 'Pura Naam'),
                        prefixIcon: const Icon(Icons.person_rounded),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: _t('Phone Number', 'فون نمبر', 'Phone Number'),
                        prefixIcon: const Icon(Icons.phone_rounded),
                        prefixText: '+92 ',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: addressController,
                      decoration: InputDecoration(
                        labelText: _t('Address/Village', 'پتہ/گاؤں', 'Pata/Gaon'),
                        prefixIcon: const Icon(Icons.location_on_rounded),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: wageController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: _t('Daily Wage (PKR)', 'روزانہ اجرت', 'Rozana Ujrat'),
                        prefixIcon: const Icon(Icons.currency_rupee_rounded),
                        hintText: 'e.g. 1500',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _t('Role', 'کردار', 'Role'),
                      style: TextStyle(fontSize: 14, color: Colors.grey[600]),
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
                              color: isSelected ? primary.withValues(alpha: 0.15) : Colors.transparent,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isSelected ? primary : Colors.grey.withValues(alpha: 0.3),
                                width: 1.5,
                              ),
                            ),
                            child: Text(
                              displayName.toUpperCase(),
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
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () async {
                          if (nameController.text.isEmpty ||
                              phoneController.text.isEmpty ||
                              wageController.text.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(_t(
                                    'Please fill required fields',
                                    'ضروری خانے بھریں',
                                    'Zaroori fields bharein')),
                                backgroundColor: Colors.red,
                              ),
                            );
                            return;
                          }

                          final wage = double.tryParse(wageController.text) ?? 0;

                          if (worker == null) {
                            await appDatabase.insertWorker(
                              WorkersCompanion(
                                userPhone: Value(_userPhone),
                                name: Value(nameController.text),
                                phone: Value(phoneController.text),
                                address: Value(addressController.text),
                                role: Value(selectedRole),
                                wagePerDay: Value(wage),
                              ),
                            );
                          } else {
                            await appDatabase.updateWorker(
                              WorkersCompanion(
                                id: Value(worker.id),
                                userPhone: Value(_userPhone),
                                name: Value(nameController.text),
                                phone: Value(phoneController.text),
                                address: Value(addressController.text),
                                role: Value(selectedRole),
                                wagePerDay: Value(wage),
                                totalPaid: Value(worker.totalPaid),
                                totalPending: Value(worker.totalPending),
                              ),
                            );
                          }
                          if (mounted) Navigator.pop(context);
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
        return AlertDialog(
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
        );
      },
    );

    if (confirm == true) {
      try {
        _lastDeletedWorker = worker;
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
          wagePerDay: Value(_lastDeletedWorker!.wagePerDay),
          totalPaid: Value(_lastDeletedWorker!.totalPaid),
          totalPending: Value(_lastDeletedWorker!.totalPending),
        ),
      );
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_t('Worker restored!', 'مزدور واپس آ گیا!', 'Mazdoor wapas aa gaya!')),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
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
      _undoTimer?.cancel();
    }
  }

  void _showWorkerDetail(Worker worker, Color cardColor) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final roleDisplay = _getRoleDisplayName(worker.role);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.6,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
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
            Row(
              children: [
                Container(
                  width: 55,
                  height: 55,
                  decoration: BoxDecoration(
                    color: cardColor.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      worker.name[0].toUpperCase(),
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: cardColor),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(worker.name, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
                      Text('+92 ${worker.phone}', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                      Text(roleDisplay.toUpperCase(), style: TextStyle(fontSize: 12, color: cardColor, fontWeight: FontWeight.w600, fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _detailCard(
                    title: _t('Daily Wage', 'روزانہ اجرت', 'Rozana Ujrat'),
                    value: 'PKR ${worker.wagePerDay.toStringAsFixed(0)}',
                    color: cardColor,
                    icon: Icons.today_rounded,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _detailCard(
                    title: _t('Total Paid', 'کل ادائیگی', 'Kul Adaigi'),
                    value: 'PKR ${worker.totalPaid.toStringAsFixed(0)}',
                    color: Colors.green,
                    icon: Icons.payments_rounded,
                    isDark: isDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => _showPaymentHistory(worker, cardColor),
              icon: Icon(Icons.history_rounded, color: cardColor),
              label: Text(_t('Payment History', 'ادائیگی کی تاریخ', 'Payment History'), style: TextStyle(color: cardColor)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: cardColor),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _showPayDialog(worker, cardColor),
                icon: const Icon(Icons.payment_rounded),
                label: Text(_t('Pay Wages', 'اجرت ادا کریں', 'Ujrat Ada Karein')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: cardColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPaymentHistory(Worker worker, Color cardColor) async {
    final payments = await appDatabase.getWorkerPayments(worker.id);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.6,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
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
            const SizedBox(height: 16),
            Text(
              _t('Payment History', 'ادائیگی کی تاریخ', 'Payment History'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: payments.isEmpty
                  ? Center(child: Text(_t('No payments yet', 'ابھی کوئی ادائیگی نہیں', 'Abhi koi payment nahi'), style: TextStyle(color: Colors.grey[500])))
                  : ListView.separated(
                itemCount: payments.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final payment = payments[index];
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${payment.days} ${_t('days', 'دن', 'din')}', style: TextStyle(fontWeight: FontWeight.w600)),
                            Text('${payment.paidAt.day}/${payment.paidAt.month}/${payment.paidAt.year}', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                            if (payment.note.isNotEmpty) Text(payment.note, style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                          ],
                        ),
                        Text('PKR ${payment.amount.toStringAsFixed(0)}', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: cardColor)),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPayDialog(Worker worker, Color cardColor) {
    final daysController = TextEditingController();
    final noteController = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(_t('Pay Wages', 'اجرت ادا کریں', 'Ujrat Ada Karein')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${_t('Daily wage', 'روزانہ اجرت', 'Rozana ujrat')}: PKR ${worker.wagePerDay.toStringAsFixed(0)}', style: TextStyle(color: Colors.grey[500])),
            const SizedBox(height: 16),
            TextField(
              controller: daysController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: _t('Number of days', 'دنوں کی تعداد', 'Dinon ki tadad'),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              decoration: InputDecoration(
                labelText: _t('Note (optional)', 'نوٹ', 'Note'),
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
              final days = double.tryParse(daysController.text) ?? 0;
              final amount = days * worker.wagePerDay;

              await appDatabase.updateWorker(
                WorkersCompanion(
                  id: Value(worker.id),
                  userPhone: Value(_userPhone),
                  name: Value(worker.name),
                  phone: Value(worker.phone),
                  address: Value(worker.address),
                  role: Value(worker.role),
                  wagePerDay: Value(worker.wagePerDay),
                  totalPaid: Value(worker.totalPaid + amount),
                  totalPending: Value(worker.totalPending),
                ),
              );

              await appDatabase.insertWorkerPayment(
                WorkerPaymentsCompanion(
                  userPhone: Value(_userPhone),
                  workerId: Value(worker.id),
                  amount: Value(amount),
                  days: Value(days.toInt()),
                  note: Value(noteController.text),
                ),
              );

              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('✅ PKR ${amount.toStringAsFixed(0)} ${_t('paid to', 'ادا کیا', 'ada kiya')} ${worker.name}'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: cardColor, foregroundColor: Colors.white),
            child: Text(_t('Pay', 'ادا کریں', 'Pay')),
          ),
        ],
      ),
    );
  }

  Widget _detailCard({required String title, required String value, required Color color, required IconData icon, required bool isDark}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 6),
              Expanded(child: Text(title, style: TextStyle(fontSize: 12, color: Colors.grey[500]))),
            ],
          ),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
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
                decoration: InputDecoration(
                  hintText: _t('Search workers...', 'مزدور تلاش کریں...', 'Mazdoor talash karein...'),
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                    icon: const Icon(Icons.clear_rounded),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  )
                      : null,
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
                  ? Center(child: CircularProgressIndicator(color: primary))
                  : StreamBuilder<List<Worker>>(
                stream: appDatabase.watchAllWorkers(_userPhone),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator(color: primary));
                  }
                  var workers = snapshot.data ?? [];
                  if (_searchQuery.isNotEmpty) {
                    workers = workers.where((w) => w.name.toLowerCase().contains(_searchQuery) || w.phone.toLowerCase().contains(_searchQuery)).toList();
                  }
                  if (workers.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.engineering_outlined, size: 80, color: Colors.grey.withValues(alpha: 0.4)),
                          const SizedBox(height: 16),
                          Text(_t('No workers added yet', 'ابھی کوئی مزدور نہیں', 'Abhi koi mazdoor nahi'), style: TextStyle(fontSize: 16, color: Colors.grey[500])),
                        ],
                      ),
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: workers.length,
                    itemBuilder: (context, index) {
                      final worker = workers[index];
                      final colors = [const Color(0xFF7B1FA2), const Color(0xFF1976D2), const Color(0xFF2E7D32), const Color(0xFFF57C00), const Color(0xFFD32F2F)];
                      final cardColor = colors[index % colors.length];
                      final roleDisplay = _getRoleDisplayName(worker.role);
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
                            onTap: () => _showWorkerDetail(worker, cardColor),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 4))],
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 45,
                                    height: 45,
                                    decoration: BoxDecoration(color: cardColor.withValues(alpha: 0.12), shape: BoxShape.circle),
                                    child: Center(
                                      child: Text(
                                        worker.name.isNotEmpty ? worker.name[0].toUpperCase() : '?',
                                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: cardColor),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(worker.name, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: isDark ? Colors.white : Colors.black), overflow: TextOverflow.ellipsis),
                                        const SizedBox(height: 2),
                                        Text(
                                          roleDisplay,
                                          style: TextStyle(fontSize: 11, color: cardColor, fontWeight: FontWeight.w500, fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                                        ),
                                        Text(
                                          'PKR ${worker.wagePerDay.toStringAsFixed(0)}/day',
                                          style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                                        child: Text('PKR ${worker.totalPaid.toStringAsFixed(0)}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.green)),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(_t('Paid', 'ادا', 'Paid'), style: TextStyle(fontSize: 9, color: Colors.grey[500])),
                                    ],
                                  ),
                                  const SizedBox(width: 6),
                                  IconButton(
                                    onPressed: () => _showAddWorkerDialog(worker: worker),
                                    icon: Icon(Icons.edit_rounded, color: cardColor, size: 18),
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
          label: Text(_t('Add Worker', 'مزدور شامل کریں', 'Mazdoor Shamil Karein'), style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null)),
        ),
      ),
    );
  }
}