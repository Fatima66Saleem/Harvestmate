import 'package:flutter/material.dart';
import 'package:drift/drift.dart' show Value;
import 'package:shared_preferences/shared_preferences.dart';
import '../../db/database.dart';
import '../../utils/language_manager.dart';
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

  @override
  void dispose() {
    _fabController.dispose();
    super.dispose();
  }

  Future<Map<String, double>> _getFarmerSummary(int farmerId) async {
    final jobs = await appDatabase.getAllJobs(_userPhone);
    final farmerJobs = jobs.where((j) => j.farmerId == farmerId).toList();
    double totalDue = 0;
    for (final job in farmerJobs) {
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

  Future<void> _refreshData() async {
    await Future.delayed(const Duration(milliseconds: 500));
  }

  void _showAddPaymentDialog(Farmer farmer, double remaining) {
    final amountController = TextEditingController();
    final noteController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final primary = Theme.of(context).colorScheme.primary;

        return StatefulBuilder(
          builder: (context, setModalState) {
            final amount = double.tryParse(amountController.text) ?? 0;
            final isValid = amount > 0 && amount <= remaining;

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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _t('Add Payment', 'ادائیگی شامل کریں', 'Payment Shamil Karein'),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                      fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            farmer.name,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white : Colors.black,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '${_t('Due', 'باقی', 'Baqi')}: Rs ${remaining.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: remaining > 0 ? Colors.orange : Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: _t('Amount (Rs)', 'رقم', 'Raqam'),
                      prefixIcon: const Icon(Icons.currency_rupee_rounded),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onChanged: (_) => setModalState(() {}),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteController,
                    decoration: InputDecoration(
                      labelText: _t('Note (optional)', 'نوٹ', 'Note'),
                      prefixIcon: const Icon(Icons.note_rounded),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: isValid
                          ? () async {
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
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('✅ Rs ${amount.toStringAsFixed(0)} received from ${farmer.name}'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      }
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(
                        _t('Save Payment', 'ادائیگی محفوظ کریں', 'Payment Save Karein'),
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showPaymentHistory(Farmer farmer, Map<String, double> summary) async {
    final payments = await appDatabase.getFarmerPayments(farmer.id);
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
            const SizedBox(height: 16),
            Text(
              '${farmer.name} - ${_t('Payment History', 'ادائیگی کی تاریخ', 'Payment History')}',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (summary['remaining'] ?? 0) > 0 ? Colors.orange.withValues(alpha: 0.1) : Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Column(
                    children: [
                      Text(_t('Due', 'کل', 'Due'), style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                      Text('Rs ${(summary['totalDue'] ?? 0).toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Column(
                    children: [
                      Text(_t('Paid', 'ادا', 'Paid'), style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                      Text('Rs ${(summary['totalPaid'] ?? 0).toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                    ],
                  ),
                  Column(
                    children: [
                      Text(_t('Remaining', 'باقی', 'Baqi'), style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                      Text('Rs ${(summary['remaining'] ?? 0).toStringAsFixed(0)}', style: TextStyle(fontWeight: FontWeight.bold, color: (summary['remaining'] ?? 0) > 0 ? Colors.orange : Colors.green)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _t('Payment Records', 'ادائیگی کے ریکارڈ', 'Payment Records'),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : Colors.grey[700],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: payments.isEmpty
                  ? Center(
                child: Text(
                  _t('No payments recorded yet', 'ابھی کوئی ادائیگی نہیں', 'Abhi koi payment nahi'),
                  style: TextStyle(color: Colors.grey[500]),
                ),
              )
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
                            Text(
                              'Rs ${payment.paidAmount.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                            Text(
                              '${payment.paymentDate.day}/${payment.paymentDate.month}/${payment.paymentDate.year}',
                              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                            ),
                          ],
                        ),
                        if (payment.note.isNotEmpty)
                          Text(
                            payment.note,
                            style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                          ),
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
            title: Text(
              _t('Farmer Payments', 'کسان ادائیگیاں', 'Kisan Payments'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
            ),
            centerTitle: true,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.home_rounded),
              onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false),
              tooltip: _t('Home', 'ہوم', 'Home'),
            ),
          ),
      body: _userPhone.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _refreshData,
        color: primary,
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
                decoration: InputDecoration(
                  hintText: _t('Search farmers...', 'کسان تلاش کریں...', 'Kisan talash karein...'),
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                    icon: const Icon(Icons.clear_rounded),
                    onPressed: () => setState(() => _searchQuery = ''),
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
              child: StreamBuilder<List<Farmer>>(
                stream: appDatabase.watchAllFarmers(_userPhone),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }
                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.people_outline_rounded, size: 80, color: Colors.grey.withValues(alpha: 0.4)),
                          const SizedBox(height: 16),
                          Text(
                            _t('No farmers added yet', 'ابھی کوئی کسان نہیں', 'Abhi koi kisan nahi'),
                            style: TextStyle(fontSize: 16, color: Colors.grey[500]),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _t('Add farmers from Farmers tab', 'کسان ٹیب سے کسان شامل کریں', 'Kisan tab se kisan shamil karein'),
                            style: TextStyle(fontSize: 13, color: Colors.grey[400]),
                          ),
                        ],
                      ),
                    );
                  }

                  var farmers = snapshot.data!;
                  if (_searchQuery.isNotEmpty) {
                    farmers = farmers
                        .where((f) =>
                    f.name.toLowerCase().contains(_searchQuery) ||
                        f.phone.toLowerCase().contains(_searchQuery))
                        .toList();
                  }

                  if (farmers.isEmpty) {
                    return Center(
                      child: Text(
                        _t('No matching farmers found', 'کوئی مماثل کسان نہیں ملا', 'Koi matching kisan nahi mila'),
                        style: TextStyle(color: Colors.grey[500]),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                            duration: Duration(milliseconds: 300 + (index * 80)),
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
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.06),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Container(
                                        width: 48,
                                        height: 48,
                                        decoration: BoxDecoration(
                                          color: cardColor.withValues(alpha: 0.12),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Center(
                                          child: Text(
                                            farmer.name.isNotEmpty ? farmer.name[0].toUpperCase() : '?',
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
                                              farmer.name,
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w600,
                                                color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              farmer.phone,
                                              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        width: 65,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(10),
                                          color: remaining > 0 ? Colors.green : Colors.grey,
                                        ),
                                        child: Material(
                                          color: Colors.transparent,
                                          child: InkWell(
                                            onTap: remaining > 0
                                                ? () => _showAddPaymentDialog(farmer, remaining)
                                                : null,
                                            borderRadius: BorderRadius.circular(10),
                                            child: Center(
                                              child: Text(
                                                _t('Pay', 'ادا', 'Pay'),
                                                style: const TextStyle(
                                                  fontSize: 12,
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
                                  const SizedBox(height: 12),
                                  Container(
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: Colors.grey.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                    child: FractionallySizedBox(
                                      widthFactor: paidPercentage.clamp(0.0, 1.0),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: primary,
                                          borderRadius: BorderRadius.circular(3),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    alignment: WrapAlignment.spaceBetween,
                                    children: [
                                      // Due Chip - ONLY PKR text (no icon)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              'PKR',
                                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: Colors.grey[500]),
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              _t('Due', 'کل', 'Due'),
                                              style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              '${totalDue.toStringAsFixed(0)}',
                                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                            ),
                                          ],
                                        ),
                                      ),
                                      // Paid Chip - Tick icon + Rs
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.check_circle_rounded, size: 12, color: Colors.green),
                                            const SizedBox(width: 4),
                                            Text(
                                              _t('Paid', 'ادا', 'Paid'),
                                              style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Rs ${totalPaid.toStringAsFixed(0)}',
                                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.green),
                                            ),
                                          ],
                                        ),
                                      ),
                                      // Remaining Chip - History icon + Rs
                                      GestureDetector(
                                        onTap: () => _showPaymentHistory(farmer, summary),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: remaining > 0 ? Colors.orange.withValues(alpha: 0.1) : Colors.green.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.history_rounded, size: 12),
                                              const SizedBox(width: 4),
                                              Text(
                                                _t('Remaining', 'باقی', 'Baqi'),
                                                style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                'Rs ${remaining.toStringAsFixed(0)}',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: remaining > 0 ? Colors.orange : Colors.green,
                                                ),
                                              ),
                                            ],
                                          ),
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
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: ScaleTransition(
        scale: _fabAnim,
        child: FloatingActionButton.extended(
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(_t('Add farmers from Farmers tab first', 'پہلے کسان ٹیب سے کسان شامل کریں', 'Pehle Kisan tab se kisan shamil karein')),
                backgroundColor: Colors.orange,
              ),
            );
          },
          backgroundColor: primary,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.payments_rounded),
          label: Text(
            _t('Record Payment', 'ادائیگی درج کریں', 'Payment Darj Karein'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
          ),
        ),
      ),
    );
  }
}