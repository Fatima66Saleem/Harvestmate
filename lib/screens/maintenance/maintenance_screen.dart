import 'dart:io';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:drift/drift.dart' show Value;
import '../../db/database.dart';
import '../../db/database_instance.dart';
import '../../utils/format_helper.dart';
import '../../utils/person_photo_helper.dart';
import '../../utils/auth_session.dart';
import '../../utils/pdf_export_helper.dart';
import '../base_screen.dart';
import 'service_reminders_tab.dart';

class MaintenanceScreen extends StatefulWidget {
  const MaintenanceScreen({super.key});

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends BaseScreen<MaintenanceScreen> with SingleTickerProviderStateMixin {
  String _userPhone = '';
  List<Job> _jobsList = [];
  Map<int, String> _jobDescriptions = {};
  String _selectedFilter = 'All';
  bool _loading = true;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _initScreen();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _initScreen() async {
    final phone = await AuthSession.operatorPhoneKey();
    if (!mounted) return;
    setState(() {
      _userPhone = phone;
    });
    await _loadJobsAndFarmers();
  }

  Future<void> _loadJobsAndFarmers() async {
    try {
      final farmers = await appDatabase.getAllFarmers(_userPhone);
      final jobs = await appDatabase.getAllJobs(_userPhone);
      
      final farmerMap = {for (var f in farmers) f.id: f.name};
      final jobMap = <int, String>{};
      for (var j in jobs) {
        final farmerName = farmerMap[j.farmerId] ?? t('Farmer', 'کسان', 'Farmer');
        jobMap[j.id] = '$farmerName - ${j.cropType} (${FormatHelper.money(j.acres)} ac)';
      }
      
      if (mounted) {
        setState(() {
          _jobDescriptions = jobMap;
          _jobsList = jobs;
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading jobs and farmers: $e');
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  String _getCategoryFromNotes(String notes) {
    if (notes.startsWith('[Fuel]')) return 'Fuel';
    if (notes.startsWith('[Repair]')) return 'Repair';
    if (notes.startsWith('[Spare Part]')) return 'Spare Part';
    if (notes.startsWith('[Other]')) return 'Other';
    return 'Other';
  }

  String _getCleanNotes(String notes) {
    if (notes.startsWith('[Fuel]')) return notes.replaceFirst('[Fuel]', '').trim();
    if (notes.startsWith('[Repair]')) return notes.replaceFirst('[Repair]', '').trim();
    if (notes.startsWith('[Spare Part]')) return notes.replaceFirst('[Spare Part]', '').trim();
    if (notes.startsWith('[Other]')) return notes.replaceFirst('[Other]', '').trim();
    return notes;
  }

  String _getCategoryLabel(String category) {
    switch (category) {
      case 'Fuel':
        return t('Fuel', 'ڈیزل / فیول', 'Fuel');
      case 'Repair':
        return t('Repair & Service', 'مرمت اور سروس', 'Repair & Service');
      case 'Spare Part':
        return t('Spare Part', 'اسپیئر پارٹ', 'Spare Part');
      default:
        return t('Other', 'دیگر', 'Other');
    }
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Fuel':
        return Colors.orange[700]!;
      case 'Repair':
        return Colors.blue[700]!;
      case 'Spare Part':
        return Colors.purple[700]!;
      default:
        return Colors.teal[700]!;
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Fuel':
        return Icons.local_gas_station_rounded;
      case 'Repair':
        return Icons.handyman_rounded;
      case 'Spare Part':
        return Icons.settings_suggest_rounded;
      default:
        return Icons.miscellaneous_services_rounded;
    }
  }

  Future<void> _exportToPdf() async {
    final parts = await appDatabase.getAllMachineParts(_userPhone);
    final filteredList = parts.where((item) {
      if (_selectedFilter == 'All') return true;
      return _getCategoryFromNotes(item.notes) == _selectedFilter;
    }).toList();

    double totalCost = 0;
    double fuelCost = 0;
    double repairCost = 0;
    double sparePartCost = 0;
    double otherCost = 0;

    for (final item in filteredList) {
      totalCost += item.cost;
      final cat = _getCategoryFromNotes(item.notes);
      if (cat == 'Fuel') {
        fuelCost += item.cost;
      } else if (cat == 'Repair') {
        repairCost += item.cost;
      } else if (cat == 'Spare Part') {
        sparePartCost += item.cost;
      } else {
        otherCost += item.cost;
      }
    }

    try {
      await PdfExportHelper.exportMaintenanceLog(
        filteredList,
        totalCost,
        fuelCost,
        repairCost + sparePartCost + otherCost,
        _userPhone,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error generating PDF: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    if (_loading) {
      return Scaffold(
        appBar: AppBar(
          title: Text(t('Maintenance Log', 'دیکھ بھال لاگ', 'Maintenance Log')),
          centerTitle: true,
        ),
        body: const Center(child: CircularProgressIndicator(color: Colors.orange)),
      );
    }

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF5F8F5),
      appBar: AppBar(
        title: Text(
          t('Maintenance & Fuel Log', 'مشین کی دیکھ بھال اور ڈیزل لاگ', 'Machine Maintenance & Fuel Log'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.orange[800],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_rounded),
            tooltip: t('Export to PDF', 'پی ڈی ایف بنائیں', 'PDF Banayein'),
            onPressed: () => _exportToPdf(),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: [
            Tab(text: t('Parts & Repairs', 'پارٹس اور مرمت', 'Parts & Repairs')),
            Tab(text: t('Service Reminders', 'سروس ریمائنڈرز', 'Service Reminders')),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPartsTab(isDark),
          ServiceRemindersTab(userPhone: _userPhone, isDark: isDark),
        ],
      ),
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton.extended(
              onPressed: () => _showAddEditDialog(),
              backgroundColor: Colors.orange[800],
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: Text(
                t('Add Record', 'نیا ریکارڈ', 'Naya Record'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            )
          : null,
    );
  }

  Widget _buildPartsTab(bool isDark) {
    return StreamBuilder<List<MachinePart>>(
        stream: appDatabase.watchMachineParts(_userPhone),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.orange));
          }

          final list = snapshot.data ?? [];
          final filteredList = list.where((item) {
            if (_selectedFilter == 'All') return true;
            return _getCategoryFromNotes(item.notes) == _selectedFilter;
          }).toList();

          // Calculate stats
          double totalCost = 0;
          double fuelCost = 0;
          double repairCost = 0;
          double sparePartCost = 0;
          double otherCost = 0;

          for (final item in list) {
            totalCost += item.cost;
            final cat = _getCategoryFromNotes(item.notes);
            if (cat == 'Fuel') {
              fuelCost += item.cost;
            } else if (cat == 'Repair') {
              repairCost += item.cost;
            } else if (cat == 'Spare Part') {
              sparePartCost += item.cost;
            } else {
              otherCost += item.cost;
            }
          }

          return Column(
            children: [
              // Top Stats Cards
              _buildStatsSection(isDark, totalCost, fuelCost, repairCost + sparePartCost + otherCost),

              // Filter Pills
              _buildFilterPills(isDark),

              // Logs List
              Expanded(
                child: filteredList.isEmpty
                    ? _buildEmptyState(isDark)
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                        itemCount: filteredList.length,
                        itemBuilder: (context, index) {
                          final item = filteredList[index];
                          return _buildLogCard(isDark, item);
                        },
                      ),
              ),
            ],
          );
        },
      );
  }

  Widget _buildStatsSection(bool isDark, double total, double fuel, double maintenance) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _statCard(
                  title: t('Total Spend', 'کل خرچہ', 'Total Kharcha'),
                  value: 'Rs ${FormatHelper.money(total)}',
                  icon: Icons.account_balance_wallet_rounded,
                  gradient: LinearGradient(
                    colors: isDark 
                        ? [const Color(0xFFE65100), const Color(0xFFFF8F00)]
                        : [Colors.orange[900]!, Colors.orange[600]!],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _miniStatCard(
                  isDark: isDark,
                  title: t('Fuel Cost', 'ڈیزل کا خرچہ', 'Diesel Cost'),
                  value: 'Rs ${FormatHelper.money(fuel)}',
                  icon: Icons.local_gas_station_rounded,
                  color: Colors.amber[800]!,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _miniStatCard(
                  isDark: isDark,
                  title: t('Repairs & Parts', 'مرمت و پرزے', 'Repairs & Parts'),
                  value: 'Rs ${FormatHelper.money(maintenance)}',
                  icon: Icons.handyman_rounded,
                  color: Colors.blue[700]!,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
    required Gradient gradient,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniStatCard({
    required bool isDark,
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: color.withValues(alpha: 0.15), width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: Colors.grey[500], fontSize: 10, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPills(bool isDark) {
    final filters = ['All', 'Fuel', 'Repair', 'Spare Part', 'Other'];
    return Container(
      height: 40,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        itemBuilder: (context, index) {
          final filter = filters[index];
          final isSelected = _selectedFilter == filter;
          
          Color color = Colors.orange[800]!;
          if (filter != 'All') color = _getCategoryColor(filter);

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(
                filter == 'All' ? t('All', 'سب', 'Sab') : _getCategoryLabel(filter),
                style: TextStyle(
                  color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              selected: isSelected,
              selectedColor: color,
              backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              onSelected: (selected) {
                if (selected) {
                  setState(() => _selectedFilter = filter);
                }
              },
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: isSelected ? Colors.transparent : (isDark ? Colors.white24 : Colors.grey[300]!),
                ),
              ),
              showCheckmark: false,
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.build_rounded, size: 64, color: Colors.orange[700]),
            ),
            const SizedBox(height: 24),
            Text(
              t('No Records Found', 'کوئی ریکارڈ نہیں ملا', 'Koi Record Nahi Mila'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              t(
                'Add maintenance logs, diesel purchases, or parts replacements to track your machine expenses.',
                'مشین کے اخراجات کو ٹریک کرنے کے لیے دیکھ بھال، ڈیزل کی خریداری، یا اسپیئر پارٹس کے ریکارڈ شامل کریں۔',
                'Machine ke akhrajaat ko track karne ke liye maintenance, diesel kharidari, ya spare parts ke record shamil karein.',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[500],
                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogCard(bool isDark, MachinePart item) {
    final category = _getCategoryFromNotes(item.notes);
    final cleanNotes = _getCleanNotes(item.notes);
    final categoryColor = _getCategoryColor(category);
    final categoryIcon = _getCategoryIcon(category);
    final hasPhoto = PersonPhotoHelper.hasPhoto(item.photoPath);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: categoryColor.withAlpha(isDark ? 30 : 15),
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
          color: isDark ? Colors.white.withAlpha(15) : categoryColor.withAlpha(20),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showDetailSheet(item),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Category Icon
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: categoryColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(categoryIcon, color: categoryColor, size: 24),
              ),
              const SizedBox(width: 14),
              
              // Detail Text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.partName,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_getCategoryLabel(category)} • ${_formatDate(item.repairDate)}',
                      style: TextStyle(color: Colors.grey[500], fontSize: 11),
                    ),
                    if (cleanNotes.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        cleanNotes,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white70 : Colors.black54,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              
              // Trailing (Price + Photo Thumbnail)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasPhoto) ...[
                    GestureDetector(
                      onTap: () => PersonPhotoHelper.showFullScreen(context, item.photoPath!),
                      child: Container(
                        width: 38,
                        height: 38,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(7),
                          child: PersonPhotoHelper.isRemoteUrl(item.photoPath)
                              ? Image.network(item.photoPath!, fit: BoxFit.cover)
                              : Image.file(File(item.photoPath!), fit: BoxFit.cover),
                        ),
                      ),
                    ),
                  ],
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Rs ${FormatHelper.money(item.cost)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: categoryColor,
                        ),
                      ),
                      if (item.jobId != null) ...[
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.link_rounded, size: 10, color: Colors.grey[600]),
                              const SizedBox(width: 2),
                              Text(
                                t('Job', 'کام', 'Kaam'),
                                style: TextStyle(color: Colors.grey[600], fontSize: 9, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  void _showDetailSheet(MachinePart item) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final category = _getCategoryFromNotes(item.notes);
    final cleanNotes = _getCleanNotes(item.notes);
    final color = _getCategoryColor(category);
    final hasPhoto = PersonPhotoHelper.hasPhoto(item.photoPath);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.viewPaddingOf(ctx).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Bottom Sheet handle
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
              const SizedBox(height: 20),
              
              // Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(_getCategoryIcon(category), color: color, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.partName,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _getCategoryLabel(category),
                          style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    'Rs ${FormatHelper.money(item.cost)}',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ],
              ),
              const Divider(height: 32),
              
              // Details
              _detailRow(isDark, Icons.calendar_today_rounded, t('Date', 'تاریخ', 'Tareekh'), _formatDate(item.repairDate)),
              
              if (item.shopName.isNotEmpty)
                _detailRow(isDark, Icons.storefront_rounded, t('Shop', 'دکان', 'Dukan'), item.shopName),
              
              if (item.mechanicName.isNotEmpty)
                _detailRow(isDark, Icons.engineering_rounded, t('Mechanic', 'مکینک', 'Mechanic'), item.mechanicName),
              
              if (item.mechanicPhone.isNotEmpty)
                _detailRow(
                  isDark,
                  Icons.phone_rounded,
                  t('Phone', 'فون نمبر', 'Phone Number'),
                  item.mechanicPhone,
                  trailing: IconButton(
                    icon: Icon(Icons.call_rounded, color: Colors.green[700]),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () async {
                      final url = Uri.parse('tel:${item.mechanicPhone}');
                      if (await canLaunchUrl(url)) {
                        await launchUrl(url);
                      }
                    },
                  ),
                ),

              if (item.jobId != null)
                _detailRow(
                  isDark,
                  Icons.link_rounded,
                  t('Linked Job', 'منسلک کام', 'Mansalik Kaam'),
                  _jobDescriptions[item.jobId] ?? 'Job #${item.jobId}',
                ),

              if (cleanNotes.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  t('Notes', 'تفصیل', 'Tafseel'),
                  style: TextStyle(color: Colors.grey[500], fontSize: 12, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF2A2A2A) : Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    cleanNotes,
                    style: TextStyle(color: isDark ? Colors.white70 : Colors.black87, fontSize: 13),
                  ),
                ),
              ],

              if (hasPhoto) ...[
                const SizedBox(height: 20),
                Text(
                  t('Receipt/Photo', 'رسید / تصویر', 'Receipt / Tasveer'),
                  style: TextStyle(color: Colors.grey[500], fontSize: 12, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => PersonPhotoHelper.showFullScreen(context, item.photoPath!),
                  child: Container(
                    height: 160,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: PersonPhotoHelper.isRemoteUrl(item.photoPath)
                          ? Image.network(item.photoPath!, fit: BoxFit.cover)
                          : Image.file(File(item.photoPath!), fit: BoxFit.cover),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showAddEditDialog(item);
                      },
                      icon: const Icon(Icons.edit_rounded, color: Colors.orange),
                      label: Text(t('Edit', 'ترمیم', 'Tarmeem'), style: const TextStyle(color: Colors.orange)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(color: Colors.orange.withValues(alpha: 0.5)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _confirmDelete(item);
                      },
                      icon: const Icon(Icons.delete_rounded, color: Colors.white),
                      label: Text(t('Delete', 'حذف کریں', 'Delete')),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _detailRow(bool isDark, IconData icon, String label, String value, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.grey[500], size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  void _showAddEditDialog([MachinePart? toEdit]) async {
    final isEdit = toEdit != null;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final partNameController = TextEditingController(text: toEdit?.partName ?? '');
    final costController = TextEditingController(text: toEdit?.cost != null ? toEdit!.cost.toStringAsFixed(0) : '');
    final shopController = TextEditingController(text: toEdit?.shopName ?? '');
    final mechanicController = TextEditingController(text: toEdit?.mechanicName ?? '');
    final phoneController = TextEditingController(text: toEdit?.mechanicPhone ?? '');
    
    // Parse notes and category
    String selectedCategory = 'Fuel';
    String initialNotes = '';
    if (toEdit != null) {
      selectedCategory = _getCategoryFromNotes(toEdit.notes);
      initialNotes = _getCleanNotes(toEdit.notes);
    }
    final notesController = TextEditingController(text: initialNotes);

    DateTime selectedDate = toEdit?.repairDate ?? DateTime.now();
    int? selectedJobId = toEdit?.jobId;
    String? receiptPhotoPath = toEdit?.photoPath;

    final formKey = GlobalKey<FormState>();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Handle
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
                      
                      // Title
                      Text(
                        isEdit 
                            ? t('Edit Record', 'ریکارڈ میں ترمیم', 'Edit Record')
                            : t('Add Maintenance Record', 'دیکھ بھال کا ریکارڈ درج کریں', 'Add Maintenance Record'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black87,
                          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Category Dropdown
                      DropdownButtonFormField<String>(
                        initialValue: selectedCategory,
                        decoration: _inputDecoration(
                          label: t('Category', 'زمرہ', 'Category'),
                          icon: Icons.category_rounded,
                        ),
                        items: ['Fuel', 'Repair', 'Spare Part', 'Other'].map((cat) {
                          return DropdownMenuItem<String>(
                            value: cat,
                            child: Text(_getCategoryLabel(cat)),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => selectedCategory = val);
                          }
                        },
                      ),
                      const SizedBox(height: 16),

                      // Item/Part Name
                      TextFormField(
                        controller: partNameController,
                        decoration: _inputDecoration(
                          label: t('Item/Part Name', 'آئٹم / پرزے کا نام', 'Item / Part Name'),
                          hint: selectedCategory == 'Fuel' ? 'e.g. Diesel Refill' : 'e.g. Cutter bar replacement',
                          icon: Icons.edit_rounded,
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return t('Please enter name', 'براہ کرم نام درج کریں', 'Please enter name');
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Cost (Rs)
                      TextFormField(
                        controller: costController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: _inputDecoration(
                          label: t('Cost (Rs)', 'خرچہ (روپے)', 'Cost (Rs)'),
                          icon: Icons.money_rounded,
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return t('Please enter cost', 'براہ کرم رقم درج کریں', 'Please enter cost');
                          }
                          final parsed = double.tryParse(val.trim());
                          if (parsed == null || parsed <= 0) {
                            return t('Enter valid cost', 'صحیح رقم درج کریں', 'Enter valid cost');
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Date Picker Button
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
                                      t('Date', 'تاریخ', 'Date'),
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

                      // Receipt Photo Picker Tile
                      PersonPhotoHelper.photoPickerTile(
                        context: context,
                        photoPath: receiptPhotoPath,
                        onPick: () async {
                          final path = await PersonPhotoHelper.pickPersonPhoto(context);
                          if (path != null) {
                            setDialogState(() => receiptPhotoPath = path);
                          }
                        },
                        onRemove: receiptPhotoPath != null 
                            ? () => setDialogState(() => receiptPhotoPath = null) 
                            : null,
                        addLabel: t('Add Receipt Photo', 'رسید کی تصویر شامل کریں', 'Add Receipt Photo'),
                        changeLabel: t('Change Receipt Photo', 'رسید کی تصویر تبدیل کریں', 'Change Receipt Photo'),
                      ),
                      const SizedBox(height: 16),

                      // Optional Link to Job Dropdown
                      if (_jobsList.isNotEmpty) ...[
                        DropdownButtonFormField<int?>(
                          initialValue: selectedJobId,
                          decoration: _inputDecoration(
                            label: t('Link to Job (Optional)', 'کام کے ساتھ منسلک کریں (اختیاری)', 'Link to Job (Optional)'),
                            icon: Icons.link_rounded,
                          ),
                          items: [
                            DropdownMenuItem<int?>(
                              value: null,
                              child: Text(t('Do not link to job', 'کسی کام سے منسلک نہ کریں', 'Do not link to job')),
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

                      // Shop Name (Optional)
                      TextFormField(
                        controller: shopController,
                        decoration: _inputDecoration(
                          label: t('Shop Name (Optional)', 'دکان کا نام (اختیاری)', 'Shop Name (Optional)'),
                          icon: Icons.storefront_rounded,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Mechanic Name (Optional)
                      TextFormField(
                        controller: mechanicController,
                        decoration: _inputDecoration(
                          label: t('Mechanic Name (Optional)', 'مکینک کا نام (اختیاری)', 'Mechanic Name (Optional)'),
                          icon: Icons.engineering_rounded,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Mechanic Phone (Optional)
                      TextFormField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: _inputDecoration(
                          label: t('Mechanic Phone (Optional)', 'مکینک کا فون نمبر (اختیاری)', 'Mechanic Phone (Optional)'),
                          icon: Icons.phone_rounded,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Notes (Optional)
                      TextFormField(
                        controller: notesController,
                        maxLines: 3,
                        decoration: _inputDecoration(
                          label: t('Notes (Optional)', 'تفصیل (اختیاری)', 'Notes (Optional)'),
                          icon: Icons.note_rounded,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Submit Button
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: () async {
                            if (formKey.currentState!.validate()) {
                              final costVal = double.tryParse(costController.text.trim()) ?? 0.0;
                              final notesField = '[$selectedCategory] ${notesController.text.trim()}';

                              if (isEdit) {
                                final updatedItem = toEdit.copyWith(
                                  partName: partNameController.text.trim(),
                                  cost: costVal,
                                  shopName: shopController.text.trim(),
                                  mechanicName: mechanicController.text.trim(),
                                  mechanicPhone: phoneController.text.trim(),
                                  notes: notesField,
                                  repairDate: selectedDate,
                                  photoPath: Value(receiptPhotoPath),
                                  jobId: Value(selectedJobId),
                                );
                                await appDatabase.update(appDatabase.machineParts).replace(updatedItem);
                                showSnackBar(t('Record updated successfully', 'ریکارڈ کامیابی سے اپ ڈیٹ ہو گیا', 'Record update ho gaya'));
                              } else {
                                final companion = MachinePartsCompanion(
                                  userPhone: Value(_userPhone),
                                  partName: Value(partNameController.text.trim()),
                                  cost: Value(costVal),
                                  shopName: Value(shopController.text.trim()),
                                  mechanicName: Value(mechanicController.text.trim()),
                                  mechanicPhone: Value(phoneController.text.trim()),
                                  notes: Value(notesField),
                                  repairDate: Value(selectedDate),
                                  photoPath: Value(receiptPhotoPath),
                                  jobId: Value(selectedJobId),
                                );
                                await appDatabase.insertMachinePart(companion);
                                showSnackBar(t('Record added successfully', 'ریکارڈ کامیابی سے شامل ہو گیا', 'Record shamil ho gaya'));
                              }
                                if (!ctx.mounted) return;
                                Navigator.pop(ctx);
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange[800],
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 2,
                          ),
                          child: Text(
                            isEdit 
                                ? t('Update Record', 'اپ ڈیٹ کریں', 'Update Record')
                                : t('Save Record', 'محفوظ کریں', 'Save Record'),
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

  InputDecoration _inputDecoration({required String label, required IconData icon, String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: Colors.orange[800], size: 20),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }

  void _confirmDelete(MachinePart item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text(t('Delete Record', 'ریکارڈ حذف کریں', 'Delete Record')),
        content: Text(
          t(
            'Are you sure you want to delete this maintenance record?',
            'کیا آپ واقعی اس دیکھ بھال کے ریکارڈ کو حذف کرنا چاہتے ہیں؟',
            'Kya aap waqai is maintenance record ko delete karna chahte hain?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t('Cancel', 'منسوخ', 'Cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text(t('Delete', 'حذف کریں', 'Delete')),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await appDatabase.deleteMachinePart(item.id);
      showSnackBar(t('Record deleted successfully', 'ریکارڈ کامیابی سے حذف ہو گیا', 'Record delete ho gaya'), backgroundColor: Colors.red);
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day} ${_getMonthLabel(date.month)} ${date.year}';
  }

  String _getMonthLabel(int month) {
    switch (month) {
      case 1: return t('Jan', 'جنوری', 'Jan');
      case 2: return t('Feb', 'فروری', 'Feb');
      case 3: return t('Mar', 'مارچ', 'Mar');
      case 4: return t('Apr', 'اپریل', 'Apr');
      case 5: return t('May', 'مئی', 'May');
      case 6: return t('Jun', 'جون', 'Jun');
      case 7: return t('Jul', 'جولائی', 'Jul');
      case 8: return t('Aug', 'اگست', 'Aug');
      case 9: return t('Sep', 'ستمبر', 'Sep');
      case 10: return t('Oct', 'اکتوبر', 'Oct');
      case 11: return t('Nov', 'نومبر', 'Nov');
      case 12: return t('Dec', 'دسمبر', 'Dec');
      default: return '';
    }
  }
}
