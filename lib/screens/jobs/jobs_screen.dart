import 'dart:async';
import 'package:flutter/material.dart';
import 'package:drift/drift.dart' show Value;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../db/database.dart';
import '../../utils/language_manager.dart';
import '../../db/database_instance.dart';

class JobsScreen extends StatefulWidget {
  const JobsScreen({super.key});

  @override
  State<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends State<JobsScreen>
    with TickerProviderStateMixin {
  String _selectedLang = 'en';
  String _userPhone = '';
  late AnimationController _fabController;
  late Animation<double> _fabAnim;

  // For undo functionality
  Job? _lastDeletedJob;
  List<JobWorker>? _lastDeletedJobWorkers;
  Timer? _undoTimer;

  // Get crop name in selected language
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

  // Get status in selected language
  String _getStatusText(String status) {
    if (status == 'completed') return _t('Completed', 'مکمل', 'Mukammal');
    if (status == 'in_progress') return _t('In Progress', 'جاری ہے', 'Jaari Hai');
    return _t('Pending', 'باقی', 'Baqi');
  }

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
    _undoTimer?.cancel();
    super.dispose();
  }

  Future<Map<String, dynamic>> _getJobRelatedData(int jobId) async {
    final jobWorkers = await appDatabase.getJobWorkers(jobId);
    return {'jobWorkers': jobWorkers};
  }

  void _showAddJobDialog(List<Farmer> farmers, {Job? job}) {
    String? selectedFarmerId = job != null ? job.farmerId.toString() : null;
    final cropController = TextEditingController(text: job?.cropType ?? '');
    final acresController = TextEditingController(
        text: job != null ? job.acres.toStringAsFixed(1) : '');
    final fuelLitersController = TextEditingController(
        text: job != null ? job.fuelLiters.toStringAsFixed(1) : '');
    final rateController = TextEditingController(
        text: job != null ? job.ratePerAcre.toStringAsFixed(0) : '');
    final fuelPriceController = TextEditingController(
        text: job != null ? job.fuelPricePerLiter.toStringAsFixed(0) : '');
    final otherExpenseController = TextEditingController(
        text: job != null ? job.otherExpenses.toStringAsFixed(0) : '');
    final partsCostController = TextEditingController(
        text: job != null ? job.partsCost.toStringAsFixed(0) : '');

    String selectedStatus = job?.status ?? 'pending';
    File? selectedImage;
    String? selectedPhotoPath = job?.photoPath;

    List<Map<String, dynamic>> assignedWorkers = [];
    double totalWorkerWages = job?.workerWages ?? 0;
    double totalPartsCost = job?.partsCost ?? 0;

    final cropTypes = [
      'Wheat', 'Rice', 'Cotton', 'Sugarcane',
      'Corn', 'Sunflower', 'Other'
    ];
    String selectedCrop = job?.cropType ?? 'Wheat';

    if (job != null) {
      _loadJobWorkers(job.id).then((workers) {
        assignedWorkers = workers;
        totalWorkerWages = workers.fold(0, (sum, w) => sum + (w['days'] * w['dailyWage']));
      });
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final primary = Theme.of(context).colorScheme.primary;

        return StatefulBuilder(
          builder: (context, setModalState) {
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

            return Container(
              height: MediaQuery.of(context).size.height * 0.9,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.agriculture_rounded, color: primary),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          job == null
                              ? _t('Add New Job', 'نیا کام شامل کریں', 'Naya Kaam Shamil Karein')
                              : _t('Edit Job', 'کام تبدیل کریں', 'Kaam Tabdeel Karein'),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSectionTitle(_t('Select Farmer', 'کسان منتخب کریں', 'Kisan Select Karein'), isDark),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: selectedFarmerId,
                                isExpanded: true,
                                hint: Text(_t('Choose farmer', 'کسان چنیں', 'Kisan chunein')),
                                dropdownColor: isDark ? const Color(0xFF2A2A2A) : Colors.white,
                                items: farmers.map((f) => DropdownMenuItem(
                                  value: f.id.toString(),
                                  child: Text(f.name),
                                )).toList(),
                                onChanged: (val) => setModalState(() => selectedFarmerId = val),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          _buildSectionTitle(_t('Crop Type', 'فصل کی قسم', 'Fasal Ki Qisam'), isDark),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: cropTypes.map((crop) {
                              final isSelected = selectedCrop == crop;
                              final displayCrop = _getCropName(crop);
                              return GestureDetector(
                                onTap: () => setModalState(() {
                                  selectedCrop = crop;
                                  cropController.text = crop;
                                }),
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
                                    displayCrop,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: isSelected ? primary : Colors.grey[600],
                                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                      fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 16),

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
                                  label: _t('Rate/Acre (PKR)', 'فی ایکڑ قیمت', 'Rate per Acre'),
                                  icon: Icons.attach_money_rounded,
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

                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.green.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.arrow_upward_rounded, color: Colors.green),
                                    const SizedBox(width: 8),
                                    Text(
                                      _t('Total Income', 'کل آمدن', 'Total Aamdani'),
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                                Text(
                                  'PKR ${totalIncome.toStringAsFixed(0)}',
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          _buildSectionTitle(_t('Fuel', 'ایندھن', 'Fuel/Tel'), isDark),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: _buildField(
                                  controller: fuelLitersController,
                                  label: _t('Fuel (Liters)', 'لیٹر', 'Liters'),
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
                                  label: _t('Price/Liter (PKR)', 'قیمت فی لیٹر', 'Price/Ltr'),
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

                          _buildSectionTitle(_t('Workers', 'مزدور', 'Mazdoor'), isDark),
                          const SizedBox(height: 8),
                          ElevatedButton.icon(
                            onPressed: () => _showWorkerSelectionDialog(
                              context,
                              setModalState,
                              assignedWorkers,
                                  (workers, totalWages) {
                                assignedWorkers = workers;
                                totalWorkerWages = totalWages;
                                setModalState(() {});
                              },
                              isDark,
                              primary,
                            ),
                            icon: const Icon(Icons.person_add_rounded, size: 18),
                            label: Text(_t('Assign Workers', 'مزدور شامل کریں', 'Mazdoor Shamil Karein')),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primary.withValues(alpha: 0.1),
                              foregroundColor: primary,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                          if (assignedWorkers.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(_t('Total Wages', 'کل اجرت', 'Total Ujrat'), style: const TextStyle(fontWeight: FontWeight.w600)),
                                      Text('PKR ${totalWorkerWages.toStringAsFixed(0)}', style: TextStyle(fontWeight: FontWeight.bold, color: primary)),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  ...assignedWorkers.map((w) => Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Row(
                                      children: [
                                        Icon(Icons.person, size: 14, color: Colors.grey[500]),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            '${w['name']} - ${w['days']} ${_t('days', 'دن', 'din')} × PKR ${w['dailyWage']}',
                                            style: const TextStyle(fontSize: 12),
                                          ),
                                        ),
                                        Text('PKR ${(w['days'] * w['dailyWage']).toStringAsFixed(0)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                      ],
                                    ),
                                  )),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),

                          _buildSectionTitle(_t('Machine Parts Cost', 'مشین پارٹس کی قیمت', 'Machine Parts Ki Qeemat'), isDark),
                          const SizedBox(height: 8),
                          _buildField(
                            controller: partsCostController,
                            label: _t('Parts Cost (PKR)', 'پرزوں کا خرچ', 'Purzon Ka Kharch'),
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
                            label: _t('Other Expenses (PKR)', 'دیگر اخراجات', 'Other Kharchay'),
                            icon: Icons.more_horiz_rounded,
                            hint: '0',
                            isDark: isDark,
                            primary: primary,
                            isNumber: true,
                            onChanged: (_) => setModalState(() {}),
                          ),
                          const SizedBox(height: 16),

                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: netProfit >= 0 ? Colors.green.withValues(alpha: 0.1) : Colors.red.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: netProfit >= 0 ? Colors.green.withValues(alpha: 0.3) : Colors.red.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(netProfit >= 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                                            color: netProfit >= 0 ? Colors.green : Colors.red),
                                        const SizedBox(width: 8),
                                        Text(_t('Net Profit', 'خالص منافع', 'Net Munafa'),
                                            style: const TextStyle(fontWeight: FontWeight.w600)),
                                      ],
                                    ),
                                    Text(
                                      'PKR ${netProfit.toStringAsFixed(0)}',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: netProfit >= 0 ? Colors.green : Colors.red,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Divider(color: Colors.grey.withValues(alpha: 0.2)),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        children: [
                                          Text(_t('Income', 'آمدن', 'Aamdani'), style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                                          Text('PKR ${totalIncome.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w600)),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      child: Column(
                                        children: [
                                          Text(_t('Expenses', 'اخراجات', 'Kharchay'), style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                                          Text('PKR ${totalExpense.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.w600)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          _buildSectionTitle(_t('Job Status', 'کام کی حالت', 'Kaam Ki Halat'), isDark),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              'pending', 'in_progress', 'completed'
                            ].map((status) {
                              final isSelected = selectedStatus == status;
                              final color = status == 'completed'
                                  ? Colors.green
                                  : status == 'in_progress'
                                  ? Colors.orange
                                  : Colors.grey;
                              final statusText = _getStatusText(status);
                              return Expanded(
                                child: GestureDetector(
                                  onTap: () => setModalState(() => selectedStatus = status),
                                  child: Container(
                                    margin: const EdgeInsets.only(right: 8),
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                    decoration: BoxDecoration(
                                      color: isSelected ? color.withValues(alpha: 0.15) : Colors.transparent,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: isSelected ? color : Colors.grey.withValues(alpha: 0.3)),
                                    ),
                                    child: Text(
                                      statusText,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isSelected ? color : Colors.grey[500],
                                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 16),

                          GestureDetector(
                            onTap: () async {
                              final picker = ImagePicker();
                              final picked = await picker.pickImage(
                                source: ImageSource.gallery,
                                imageQuality: 70,
                              );
                              if (picked != null) {
                                setModalState(() => selectedImage = File(picked.path));
                              }
                            },
                            child: Container(
                              width: double.infinity,
                              height: 100,
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: primary.withValues(alpha: 0.3)),
                              ),
                              child: selectedImage != null
                                  ? ClipRRect(
                                borderRadius: BorderRadius.circular(13),
                                child: Image.file(selectedImage!, fit: BoxFit.cover),
                              )
                                  : (selectedPhotoPath != null && File(selectedPhotoPath!).existsSync())
                                  ? ClipRRect(
                                borderRadius: BorderRadius.circular(13),
                                child: Image.file(File(selectedPhotoPath!), fit: BoxFit.cover),
                              )
                                  : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_photo_alternate_rounded, color: primary, size: 32),
                                  const SizedBox(height: 6),
                                  Text(_t('Add Photo', 'تصویر شامل کریں', 'Photo Shamil Karein'),
                                      style: TextStyle(color: primary, fontSize: 13)),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                if (selectedFarmerId == null) {
                                  _showSnackBar(_t('Please select a farmer', 'کسان منتخب کریں', 'Kisan select karein'));
                                  return;
                                }
                                if (acresController.text.isEmpty) {
                                  _showSnackBar(_t('Please enter acres', 'ایکڑ درج کریں', 'Acre darj karein'));
                                  return;
                                }
                                if (rateController.text.isEmpty) {
                                  _showSnackBar(_t('Please enter rate per acre', 'فی ایکڑ قیمت درج کریں', 'Rate per acre darj karein'));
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

                                final totalExpenseVal = fuelCostVal + totalWorkerWages + partsCostVal + otherExpenseVal;
                                final netProfitVal = totalIncomeVal - totalExpenseVal;

                                if (job == null) {
                                  final jobId = await appDatabase.insertJob(
                                    JobsCompanion(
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
                                } else {
                                  await appDatabase.updateJob(
                                    JobsCompanion(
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
                                }
                                if (mounted) Navigator.pop(context);
                                _showSnackBar(_t('Job saved successfully!', 'کام محفوظ ہو گیا!', 'Kaam save ho gaya!'));
                              },
                              icon: const Icon(Icons.save_rounded),
                              label: Text(
                                _t('Save Job', 'کام محفوظ کریں', 'Kaam Save Karein'),
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                              ),
                              style: ElevatedButton.styleFrom(
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showWorkerSelectionDialog(
      BuildContext context,
      StateSetter setModalState,
      List<Map<String, dynamic>> currentWorkers,
      Function(List<Map<String, dynamic>>, double) onWorkersAssigned,
      bool isDark,
      Color primary,
      ) async {
    List<Map<String, dynamic>> tempWorkers = List.from(currentWorkers);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return Container(
              height: MediaQuery.of(ctx).size.height * 0.7,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      _t('Assign Workers', 'مزدور شامل کریں', 'Mazdoor Shamil Karein'),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                      ),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        children: [
                          if (tempWorkers.isEmpty)
                            Container(
                              padding: const EdgeInsets.all(40),
                              child: Column(
                                children: [
                                  Icon(Icons.people_outline_rounded, size: 64, color: Colors.grey.withValues(alpha: 0.4)),
                                  const SizedBox(height: 12),
                                  Text(
                                    _t('No workers assigned yet', 'ابھی کوئی مزدور نہیں', 'Abhi koi mazdoor nahi'),
                                    style: TextStyle(color: Colors.grey[500]),
                                  ),
                                ],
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
                                  color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: primary.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(Icons.person, color: primary),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(w['name'], style: const TextStyle(fontWeight: FontWeight.w600)),
                                          Text('${w['days']} ${_t('days', 'دن', 'din')} × PKR ${w['dailyWage']}', style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                                        ],
                                      ),
                                    ),
                                    Text('PKR ${(w['days'] * w['dailyWage']).toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                                      onPressed: () => setState(() => tempWorkers.removeAt(idx)),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: () => _showAddWorkerDialog(ctx, setState, tempWorkers, isDark, primary),
                            icon: const Icon(Icons.add),
                            label: Text(_t('Add Worker', 'مزدور شامل کریں', 'Mazdoor Shamil Karein')),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: Colors.grey.withValues(alpha: 0.2))),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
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
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primary,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: Text(_t('Save', 'محفوظ', 'Save')),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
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
      bool isDark,
      Color primary,
      ) async {
    final workers = await appDatabase.getAllWorkers(_userPhone);
    if (workers.isEmpty) {
      ScaffoldMessenger.of(ctx).showSnackBar(
        SnackBar(
          content: Text(_t('No workers found. Add workers first!', 'کوئی مزدور نہیں۔ پہلے مزدور شامل کریں!', 'Koi mazdoor nahi. Pehle mazdoor shamil karein!')),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    int? selectedWorkerId;
    double days = 1;

    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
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
                    _t('Add Worker', 'مزدور شامل کریں', 'Mazdoor Shamil Karein'),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 20),
                  DropdownButtonFormField<int>(
                    decoration: InputDecoration(
                      labelText: _t('Select Worker', 'مزدور چنیں', 'Mazdoor Chunein'),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: workers.map((w) {
                      return DropdownMenuItem<int>(
                        value: w.id,
                        child: Text('${w.name} - PKR ${w.wagePerDay}/day'),
                      );
                    }).toList(),
                    onChanged: (val) => setDialogState(() => selectedWorkerId = val),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: _t('Number of Days', 'دنوں کی تعداد', 'Dinon ki tadad'),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onChanged: (val) => days = double.tryParse(val) ?? 1,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(dialogCtx),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text(_t('Cancel', 'منسوخ', 'Cancel')),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            if (selectedWorkerId != null) {
                              final selectedWorker = workers.firstWhere((w) => w.id == selectedWorkerId);
                              setState(() {
                                tempWorkers.add({
                                  'id': selectedWorker.id,
                                  'name': selectedWorker.name,
                                  'dailyWage': selectedWorker.wagePerDay,
                                  'days': days,
                                });
                              });
                            }
                            Navigator.pop(dialogCtx);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primary,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text(_t('Add', 'شامل کریں', 'Add')),
                        ),
                      ),
                    ],
                  ),
                ],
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
          'dailyWage': worker.wagePerDay,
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

  void _deleteJob(Job job) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(_t('Delete Job', 'کام حذف کریں', 'Kaam Hatao')),
          content: Text(_t('Are you sure you want to delete this job?', 'کیا آپ واقعی یہ کام حذف کرنا چاہتے ہیں؟', 'Kya aap waqai yeh kaam delete karna chahte hain?')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(_t('Cancel', 'منسوخ', 'Cancel'))),
            ElevatedButton(onPressed: () => Navigator.pop(context, true), style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white), child: Text(_t('Delete', 'حذف کریں', 'Delete'))),
          ],
        );
      },
    );

    if (confirm == true) {
      try {
        _lastDeletedJob = job;
        final relatedData = await _getJobRelatedData(job.id);
        _lastDeletedJobWorkers = relatedData['jobWorkers'] as List<JobWorker>?;
        await appDatabase.deleteJob(job.id);
        if (mounted) {
          setState(() {});
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${_t('Job deleted', 'کام حذف ہو گیا', 'Kaam delete ho gaya')}: ${_getCropName(job.cropType)}'),
              action: SnackBarAction(label: _t('UNDO', 'واپس', 'UNDO'), onPressed: () => _undoJobDelete(), textColor: Colors.orange),
              duration: const Duration(seconds: 5), behavior: SnackBarBehavior.floating,
            ),
          );
          _undoTimer?.cancel();
          _undoTimer = Timer(const Duration(seconds: 5), () { if (mounted) { _lastDeletedJob = null; _lastDeletedJobWorkers = null; } });
        }
      } catch (e) {
        if (mounted) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_t('Error deleting job', 'کام حذف کرنے میں خرابی', 'Error deleting job')), backgroundColor: Colors.red)); }
      }
    }
  }

  void _undoJobDelete() async {
    if (_lastDeletedJob == null) return;
    try {
      final newJobId = await appDatabase.insertJob(
        JobsCompanion(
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
        ),
      );
      if (_lastDeletedJobWorkers != null && _lastDeletedJobWorkers!.isNotEmpty) {
        for (final jw in _lastDeletedJobWorkers!) {
          await appDatabase.insertJobWorker(JobWorkersCompanion(jobId: Value(newJobId), workerId: Value(jw.workerId), daysWorked: Value(jw.daysWorked), wagesAmount: Value(jw.wagesAmount)));
        }
      }
      if (mounted) { setState(() {}); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_t('Job restored!', 'کام واپس آ گیا!', 'Kaam wapas aa gaya!')), backgroundColor: Colors.green, duration: const Duration(seconds: 2))); }
    } catch (e) {
      if (mounted) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_t('Error restoring job', 'کام واپس لانے میں خرابی', 'Error restoring job')), backgroundColor: Colors.red)); }
    } finally { _lastDeletedJob = null; _lastDeletedJobWorkers = null; _undoTimer?.cancel(); }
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
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white70 : Colors.grey[700],
            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          onChanged: onChanged,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: primary, size: 18),
            hintText: hint,
            filled: true,
            fillColor: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: primary, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
        ),
      ],
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green, behavior: SnackBarBehavior.floating),
    );
  }

  Color _statusColor(String status) {
    if (status == 'completed') return Colors.green;
    if (status == 'in_progress') return Colors.orange;
    return Colors.grey;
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
        child: _userPhone.isEmpty
            ? Center(child: CircularProgressIndicator(color: primary))
            : StreamBuilder<List<Farmer>>(
          stream: appDatabase.watchAllFarmers(_userPhone),
          builder: (context, farmerSnap) {
            final farmers = farmerSnap.data ?? [];
            return StreamBuilder<List<Job>>(
              stream: appDatabase.watchAllJobs(_userPhone),
              builder: (context, jobSnap) {
                if (jobSnap.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator(color: primary));
                }
                final jobs = jobSnap.data ?? [];
                if (jobs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.agriculture_outlined, size: 80, color: Colors.grey.withValues(alpha: 0.4)),
                        const SizedBox(height: 16),
                        Text(
                          _t('No jobs recorded yet', 'ابھی کوئی کام نہیں', 'Abhi koi kaam nahi'),
                          style: TextStyle(fontSize: 16, color: Colors.grey[500]),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _t('Tap + to record a job', '+ دبائیں کام درج کرنے کے لیے', '+ dabao kaam darj karein'),
                          style: TextStyle(fontSize: 13, color: Colors.grey[400]),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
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
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.delete_rounded, color: Colors.white, size: 28),
                              Text('Delete', style: TextStyle(color: Colors.white, fontSize: 12)),
                            ],
                          ),
                        ),
                        confirmDismiss: (_) async {
                          _deleteJob(job);
                          return false;
                        },
                        child: GestureDetector(
                          onTap: () => _showAddJobDialog(farmers, job: job),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 4))],
                            ),
                            child: Column(
                              children: [
                                if (job.photoPath != null && File(job.photoPath!).existsSync())
                                  ClipRRect(
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                                    child: Image.file(File(job.photoPath!), height: 120, width: double.infinity, fit: BoxFit.cover),
                                  ),
                                Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: primary.withValues(alpha: 0.1),
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Icon(Icons.agriculture_rounded, color: primary, size: 24),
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
                                                Text(farmer.name, style: TextStyle(fontSize: 13, color: Colors.grey[500])),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: _statusColor(job.status).withValues(alpha: 0.1),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              _getStatusText(job.status),
                                              style: TextStyle(fontSize: 12, color: _statusColor(job.status), fontWeight: FontWeight.w600),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          _infoChip(Icons.crop_square_rounded, '${job.acres.toStringAsFixed(1)} acres', isDark),
                                          const SizedBox(width: 8),
                                          _infoChip(Icons.local_gas_station_rounded, '${job.fuelLiters.toStringAsFixed(1)}L', isDark),
                                          const Spacer(),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                'PKR ${job.netProfit.toStringAsFixed(0)}',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                  color: job.netProfit >= 0 ? Colors.green : Colors.red,
                                                ),
                                              ),
                                              Text(
                                                '${_t('Income', 'آمدن', 'Aamdani')}: PKR ${job.totalIncome.toStringAsFixed(0)}',
                                                style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                                              ),
                                            ],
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
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: ScaleTransition(
        scale: _fabAnim,
        child: StreamBuilder<List<Farmer>>(
          stream: _userPhone.isNotEmpty ? appDatabase.watchAllFarmers(_userPhone) : const Stream.empty(),
          builder: (context, snapshot) {
            final farmers = snapshot.data ?? [];
            return FloatingActionButton.extended(
              onPressed: () => _showAddJobDialog(farmers),
              backgroundColor: primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: Text(
                _t('Add Job', 'کام شامل کریں', 'Kaam Shamil Karein'),
                style: TextStyle(fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null),
              ),
            );
          },
        ),
      ),
    );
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
          Text(text, style: TextStyle(fontSize: 12, color: Colors.grey[500])),
        ],
      ),
    );
  }
}