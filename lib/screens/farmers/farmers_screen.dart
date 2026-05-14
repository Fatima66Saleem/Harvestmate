import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:drift/drift.dart' show Value;
import 'package:shared_preferences/shared_preferences.dart';
import '../../db/database.dart';
import '../../utils/language_manager.dart';
import '../../main.dart';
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

  @override
  void dispose() {
    languageNotifier.removeListener(_onLanguageChange);
    _fabController.dispose();
    _searchController.dispose();
    _undoTimer?.cancel();
    super.dispose();
  }

  String _formatPhoneForDisplay(String phone) {
    String cleaned = phone.replaceAll(RegExp(r'^\+?92'), '');
    if (cleaned.startsWith('0')) {
      cleaned = cleaned.substring(1);
    }
    return cleaned;
  }

  String _getFullPhoneNumber(String phoneWithoutCode) {
    String cleaned = phoneWithoutCode.replaceAll(RegExp(r'[^\d]'), '');
    if (cleaned.startsWith('0')) {
      cleaned = cleaned.substring(1);
    }
    return cleaned;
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
    String initialPhone = farmer?.phone ?? '';
    String displayPhone = _formatPhoneForDisplay(initialPhone);
    final phoneController = TextEditingController(text: displayPhone);
    final addressController = TextEditingController(text: farmer?.address ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;

        return StatefulBuilder(
          builder: (context, setStateBottomSheet) {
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

                      // Name Field
                      TextField(
                        controller: nameController,
                        textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                        decoration: InputDecoration(
                          labelText: _t('Full Name', 'پورا نام', 'Pura Naam'),
                          labelStyle: TextStyle(
                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                          ),
                          prefixIcon: isUrdu ? null : const Icon(Icons.person_rounded),
                          suffixIcon: isUrdu ? const Icon(Icons.person_rounded) : null,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Phone Field - Fixed for RTL
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: TextField(
                          controller: phoneController,
                          keyboardType: TextInputType.phone,
                          textAlign: TextAlign.left,
                          decoration: InputDecoration(
                            labelText: _t('Phone Number', 'فون نمبر', 'Phone Number'),
                            labelStyle: TextStyle(
                              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                            ),
                            prefixIcon: const Icon(Icons.phone_rounded),
                            prefixText: '+92 ',
                            prefixStyle: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                            hintText: '3XX XXXXXXX',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Address Field
                      TextField(
                        controller: addressController,
                        textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                        decoration: InputDecoration(
                          labelText: _t('Address/Village', 'پتہ/گاؤں', 'Pata/Gaon'),
                          labelStyle: TextStyle(
                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                          ),
                          prefixIcon: isUrdu ? null : const Icon(Icons.location_on_rounded),
                          suffixIcon: isUrdu ? const Icon(Icons.location_on_rounded) : null,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Save Button
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: () async {
                            if (nameController.text.trim().isEmpty || phoneController.text.trim().isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    _t('Please fill required fields', 'ضروری خانے بھریں', 'Zaroori fields bharein'),
                                    style: TextStyle(
                                      fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                    ),
                                  ),
                                  backgroundColor: Colors.red,
                                ),
                              );
                              return;
                            }

                            String fullPhone = _getFullPhoneNumber(phoneController.text.trim());

                            if (farmer == null) {
                              await appDatabase.insertFarmer(
                                FarmersCompanion(
                                  userPhone: Value(_userPhone),
                                  name: Value(nameController.text.trim()),
                                  phone: Value(fullPhone),
                                  address: Value(addressController.text.trim()),
                                ),
                              );
                            } else {
                              await appDatabase.updateFarmer(
                                FarmersCompanion(
                                  id: Value(farmer.id),
                                  userPhone: Value(_userPhone),
                                  name: Value(nameController.text.trim()),
                                  phone: Value(fullPhone),
                                  address: Value(addressController.text.trim()),
                                  totalCredit: Value(farmer.totalCredit),
                                  totalDebit: Value(farmer.totalDebit),
                                ),
                              );
                            }
                            if (mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    _t('Farmer saved!', 'کسان محفوظ ہو گیا!', 'Kisan save ho gaya!'),
                                    style: TextStyle(
                                      fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                    ),
                                  ),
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
              ),
            );
          },
        );
      },
    );
  }

  void _showFarmerDetails(Farmer farmer, double totalDue, double totalPaid, double remaining) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    String displayPhone = _formatPhoneForDisplay(farmer.phone);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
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
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),

                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                    border: Border.all(color: primary, width: 2),
                  ),
                  child: Center(
                    child: Text(
                      farmer.name.isNotEmpty ? farmer.name[0].toUpperCase() : '?',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                Text(
                  farmer.name,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                ),

                const SizedBox(height: 4),

                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    '+92 $displayPhone',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),

                if (farmer.address.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  // Fixed: Address with proper center alignment and icon position
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (!isUrdu) ...[
                        Icon(Icons.location_on_rounded, size: 16, color: Colors.grey[500]),
                        const SizedBox(width: 6),
                      ],
                      Expanded(
                        child: Text(
                          farmer.address,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                          ),
                          textAlign: TextAlign.center,
                          softWrap: true,
                        ),
                      ),
                      if (isUrdu) ...[
                        const SizedBox(width: 6),
                        Icon(Icons.location_on_rounded, size: 16, color: Colors.grey[500]),
                      ],
                    ],
                  ),
                ],
                const SizedBox(height: 20),
                Divider(color: Colors.grey.withOpacity(0.2)),
                const SizedBox(height: 16),
                _summaryRow(_t('Total Due', 'کل واجب الادا', 'Total Due'), 'Rs ${totalDue.toStringAsFixed(0)}', const Color(0xFF2196F3), isDark),
                const SizedBox(height: 12),
                _summaryRow(_t('Total Paid', 'کل ادائیگی', 'Total Paid'), 'Rs ${totalPaid.toStringAsFixed(0)}', const Color(0xFF4CAF50), isDark),
                const SizedBox(height: 12),
                _summaryRow(_t('Remaining', 'باقی رقم', 'Remaining'), 'Rs ${remaining.toStringAsFixed(0)}', remaining > 0 ? const Color(0xFFFF9800) : const Color(0xFF4CAF50), isDark),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _showAddFarmerDialog(farmer: farmer);
                        },
                        icon: isUrdu ? null : const Icon(Icons.edit_rounded, size: 18),
                        label: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (isUrdu) const Icon(Icons.edit_rounded, size: 18),
                            if (isUrdu) const SizedBox(width: 4),
                            Text(_t('Edit', 'ترمیم', 'Edit')),
                          ],
                        ),
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: isUrdu ? null : const Icon(Icons.close_rounded, size: 18),
                        label: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (isUrdu) const Icon(Icons.close_rounded, size: 18),
                            if (isUrdu) const SizedBox(width: 4),
                            Text(_t('Close', 'بند کریں', 'Close')),
                          ],
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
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
        return Directionality(
          textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: AlertDialog(
            backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.orange),
                const SizedBox(width: 10),
                Text(
                  _t('Delete Farmer', 'کسان حذف کریں', 'Kisan Hatao'),
                  style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _t('Are you sure you want to delete this farmer?', 'کیا آپ واقعی اس کسان کو حذف کرنا چاہتے ہیں؟', 'Kya aap waqai is kisan ko delete karna chahte hain?'),
                  style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded, size: 16, color: Colors.red),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _t('Warning: All jobs and payments will be deleted!', 'خبردار: تمام کام اور ادائیگیاں حذف ہو جائیں گی!', 'Warning: Tamam kaam aur adaiygaan delete ho jayengi!'),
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
          ),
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
            content: Text(_t('Farmer restored!', 'کسان واپس آ گیا!', 'Kisan wapas aa gaya!')),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_t('Error restoring farmer', 'کسان واپس لانے میں خرابی', 'Error restoring farmer')),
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
    if (mounted) {
      setState(() {});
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
        child: Directionality(
          textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: Column(
            children: [
              // Search Bar
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
                  textAlign: isUrdu ? TextAlign.right : TextAlign.left,
                  decoration: InputDecoration(
                    hintText: _t('Search farmers...', 'کسان تلاش کریں...', 'Kisan talash karein...'),
                    hintStyle: TextStyle(
                      fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                    ),
                    prefixIcon: isUrdu && _searchQuery.isNotEmpty
                        ? IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                        : (isUrdu ? null : const Icon(Icons.search_rounded)),
                    suffixIcon: !isUrdu && _searchQuery.isNotEmpty
                        ? IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                        : (isUrdu ? const Icon(Icons.search_rounded) : null),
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
                    : StreamBuilder<List<Farmer>>(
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
                                size: 80, color: Colors.grey.withOpacity(0.4)),
                            const SizedBox(height: 16),
                            Text(
                              _t('No farmers added yet', 'ابھی کوئی کسان نہیں', 'Abhi koi kisan nahi'),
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
                                final displayPhone = _formatPhoneForDisplay(farmer.phone);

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
                                      onTap: () => _showFarmerDetails(farmer, totalDue, totalPaid, remaining),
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
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Container(
                                                  width: 50,
                                                  height: 50,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: cardColor.withOpacity(0.12),
                                                    border: Border.all(color: cardColor, width: 1.5),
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
                                                          fontSize: 16,
                                                          fontWeight: FontWeight.w600,
                                                          color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                                                          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                                        ),
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                      Directionality(
                                                        textDirection: TextDirection.ltr,
                                                        child: Text(
                                                          '+92 $displayPhone',
                                                          style: const TextStyle(fontSize: 12),
                                                        ),
                                                      ),
                                                      if (farmer.address.isNotEmpty)
                                                        Text(
                                                          farmer.address,
                                                          style: TextStyle(
                                                            fontSize: 11,
                                                            color: Colors.grey[500],
                                                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                                          ),
                                                          overflow: TextOverflow.ellipsis,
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
                                            const SizedBox(height: 12),
                                            Container(
                                              height: 6,
                                              decoration: BoxDecoration(
                                                color: Colors.grey.withOpacity(0.2),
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
                                              children: [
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
                                                        style: TextStyle(
                                                          fontSize: 10,
                                                          color: Colors.grey[500],
                                                          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        '${totalDue.toStringAsFixed(0)}',
                                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                                      ),
                                                    ],
                                                  ),
                                                ),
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
                                                        style: TextStyle(
                                                          fontSize: 10,
                                                          color: Colors.grey[500],
                                                          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        'Rs ${totalPaid.toStringAsFixed(0)}',
                                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.green),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                GestureDetector(
                                                  onTap: () => _showFarmerDetails(farmer, totalDue, totalPaid, remaining),
                                                  child: Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                    decoration: BoxDecoration(
                                                      color: remaining > 0 ? Colors.orange.withOpacity(0.1) : Colors.green.withOpacity(0.1),
                                                      borderRadius: BorderRadius.circular(20),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        const Icon(Icons.history_rounded, size: 12),
                                                        const SizedBox(width: 4),
                                                        Text(
                                                          _t('Remaining', 'باقی', 'Baqi'),
                                                          style: TextStyle(
                                                            fontSize: 10,
                                                            color: Colors.grey[500],
                                                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                                          ),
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
      ),
      floatingActionButton: ScaleTransition(
        scale: _fabAnim,
        child: FloatingActionButton.extended(
          onPressed: () => _showAddFarmerDialog(),
          backgroundColor: primary,
          foregroundColor: Colors.white,
          icon: isUrdu ? null : const Icon(Icons.person_add_rounded),
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isUrdu) const Icon(Icons.person_add_rounded),
              if (isUrdu) const SizedBox(width: 4),
              Text(
                _t('Add Farmer', 'کسان شامل کریں', 'Kisan Shamil Karein'),
                style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
              ),
            ],
          ),
        ),
      ),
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
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.white70 : Colors.grey[700],
              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
            ),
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