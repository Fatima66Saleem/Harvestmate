import 'dart:async';
import 'package:flutter/material.dart';
import 'package:drift/drift.dart' show Value;
import 'package:shared_preferences/shared_preferences.dart';
import '../../db/database.dart';
import '../../utils/language_manager.dart';
import '../../db/database_instance.dart';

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
    _searchController.dispose();
    _undoTimer?.cancel();
    super.dispose();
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

  void _showAddFarmerDialog({Farmer? farmer}) {
    final nameController = TextEditingController(text: farmer?.name ?? '');
    final phoneController = TextEditingController(text: farmer?.phone ?? '');
    final addressController = TextEditingController(text: farmer?.address ?? '');
    final cnicController = TextEditingController(text: farmer?.cnic ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final primary = Theme.of(context).colorScheme.primary;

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
                  farmer == null
                      ? _t('Add Farmer', 'کسان شامل کریں', 'Kisan Shamil Karein')
                      : _t('Edit Farmer', 'کسان تبدیل کریں', 'Kisan Tabdeel Karein'),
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
                  controller: cnicController,
                  decoration: InputDecoration(
                    labelText: _t('CNIC (Optional)', 'شناختی کارڈ', 'Shanakhti Card'),
                    prefixIcon: const Icon(Icons.badge_rounded),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (nameController.text.isEmpty || phoneController.text.isEmpty) {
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

                      final cnicValue = cnicController.text.trim();

                      if (farmer == null) {
                        await appDatabase.insertFarmer(
                          FarmersCompanion(
                            userPhone: Value(_userPhone),
                            name: Value(nameController.text),
                            phone: Value(phoneController.text),
                            address: Value(addressController.text),
                            cnic: cnicValue.isEmpty ? const Value.absent() : Value(cnicValue),
                          ),
                        );
                      } else {
                        await appDatabase.updateFarmer(
                          FarmersCompanion(
                            id: Value(farmer.id),
                            userPhone: Value(_userPhone),
                            name: Value(nameController.text),
                            phone: Value(phoneController.text),
                            address: Value(addressController.text),
                            cnic: cnicValue.isEmpty ? const Value.absent() : Value(cnicValue),
                            totalCredit: Value(farmer.totalCredit),
                            totalDebit: Value(farmer.totalDebit),
                          ),
                        );
                      }
                      if (mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(_t('Farmer saved!', 'کسان محفوظ ہو گیا!', 'Kisan save ho gaya!')),
                            backgroundColor: Colors.green,
                          ),
                        );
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
        );
      },
    );
  }

  void _deleteFarmer(Farmer farmer) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange),
              const SizedBox(width: 10),
              Text(_t('Delete Farmer', 'کسان حذف کریں', 'Kisan Hatao')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_t('Are you sure you want to delete this farmer?', 'کیا آپ واقعی اس کسان کو حذف کرنا چاہتے ہیں؟', 'Kya aap waqai is kisan ko delete karna chahte hain?')),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, size: 16, color: Colors.red),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _t('Warning: All jobs and payments for this farmer will also be deleted!', 'خبردار: اس کسان کے تمام کام اور ادائیگیاں بھی حذف ہو جائیں گی!', 'Warning: Is kisan ke tamam kaam aur adaiygaan bhi delete ho jayengi!'),
                        style: const TextStyle(fontSize: 12, color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(_t('Cancel', 'منسوخ', 'Cancel')),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: Text(_t('Delete', 'حذف کریں', 'Delete')),
            ),
          ],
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
              action: SnackBarAction(
                label: _t('UNDO', 'واپس', 'UNDO'),
                onPressed: () => _undoFullDelete(),
                textColor: Colors.orange,
              ),
              duration: const Duration(seconds: 5),
              behavior: SnackBarBehavior.floating,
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
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_t('Error deleting farmer', 'کسان حذف کرنے میں خرابی', 'Error deleting farmer')),
              backgroundColor: Colors.red,
            ),
          );
        }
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
          address: Value(_lastDeletedFarmer!.address),
          cnic: Value(_lastDeletedFarmer!.cnic ?? ''),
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

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_t('Farmer and all related data restored!', 'کسان اور تمام متعلقہ ڈیٹا واپس آ گیا!', 'Kisan aur tamam mutaliqa data wapas aa gaya!')),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_t('Error restoring farmer & data', 'کسان اور ڈیٹا واپس لانے میں خرابی', 'Error restoring farmer and data')),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      _lastDeletedFarmer = null;
      _lastDeletedJobs = null;
      _lastDeletedPayments = null;
      _undoTimer?.cancel();
    }
  }

  Future<void> _refreshData() async {
    await Future.delayed(const Duration(milliseconds: 500));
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
                  hintText: _t('Search farmers...', 'کسان تلاش کریں...', 'Kisan talash karein...'),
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
                  : StreamBuilder<List<Farmer>>(
                stream: appDatabase.watchAllFarmers(_userPhone),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator(color: primary));
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }
                  var farmers = snapshot.data ?? [];
                  if (_searchQuery.isNotEmpty) {
                    farmers = farmers
                        .where((f) =>
                    f.name.toLowerCase().contains(_searchQuery) ||
                        f.phone.toLowerCase().contains(_searchQuery))
                        .toList();
                  }
                  if (farmers.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.people_outline_rounded,
                              size: 80, color: Colors.grey.withValues(alpha: 0.4)),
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
                    padding: const EdgeInsets.symmetric(horizontal: 16),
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
                                child: Dismissible(
                                  key: Key(farmer.id.toString()),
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
                                    _deleteFarmer(farmer);
                                    return false;
                                  },
                                  child: GestureDetector(
                                    onTap: () => _showAddFarmerDialog(farmer: farmer),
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
                                            children: [
                                              Container(
                                                width: 45,
                                                height: 45,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: cardColor.withValues(alpha: 0.12),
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
                                              const SizedBox(width: 10),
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
                                                    Text(
                                                      farmer.phone,
                                                      style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                                    ),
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
                                          const SizedBox(height: 10),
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
                                          const SizedBox(height: 8),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: [
                                              // Due Chip - ONLY PKR text, no icon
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
                                                onTap: () => _showPaymentSummary(farmer, totalDue, totalPaid, remaining),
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
      floatingActionButton: ScaleTransition(
        scale: _fabAnim,
        child: FloatingActionButton.extended(
          onPressed: () => _showAddFarmerDialog(),
          backgroundColor: primary,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.person_add_rounded),
          label: Text(
            _t('Add Farmer', 'کسان شامل کریں', 'Kisan Shamil Karein'),
            style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
          ),
        ),
      ),
    );
  }

  void _showPaymentSummary(Farmer farmer, double totalDue, double totalPaid, double remaining) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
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
              const SizedBox(height: 20),
              Text(
                farmer.name,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const SizedBox(height: 20),
              _summaryRow(_t('Total Due', 'کل واجب الادا', 'Total Due'), 'Rs ${totalDue.toStringAsFixed(0)}', Colors.blue, isDark),
              const SizedBox(height: 12),
              _summaryRow(_t('Total Paid', 'کل ادائیگی', 'Total Paid'), 'Rs ${totalPaid.toStringAsFixed(0)}', Colors.green, isDark),
              const SizedBox(height: 12),
              _summaryRow(_t('Remaining', 'باقی رقم', 'Remaining'), 'Rs ${remaining.toStringAsFixed(0)}', remaining > 0 ? Colors.orange : Colors.green, isDark),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                  label: Text(_t('Close', 'بند کریں', 'Close')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _summaryRow(String title, String value, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(fontSize: 14, color: isDark ? Colors.white70 : Colors.grey[700]),
          ),
          Text(
            value,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }
}