import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../db/database.dart';
import '../../utils/language_manager.dart';
import '../../db/database_instance.dart';

class ProfitScreen extends StatefulWidget {
  const ProfitScreen({super.key});

  @override
  State<ProfitScreen> createState() => _ProfitScreenState();
}

class _ProfitScreenState extends State<ProfitScreen>
    with TickerProviderStateMixin {
  String _selectedLang = 'en';
  String _userPhone = '';
  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _loadLanguage();
    _loadUserPhone();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeIn),
    );
    _animController.forward();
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
    _animController.dispose();
    super.dispose();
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
        child: FadeTransition(
          opacity: _fadeAnim,
          child: _userPhone.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : StreamBuilder<List<Job>>(
            stream: appDatabase.watchAllJobs(_userPhone),
            builder: (context, snapshot) {
              final jobs = snapshot.data ?? [];

              double totalIncome = 0;
              double totalExpense = 0;
              double totalProfit = 0;
              double totalAcres = 0;
              int completedJobs = 0;
              int pendingJobs = 0;
              int inProgressJobs = 0;

              for (final job in jobs) {
                totalIncome += job.totalIncome;
                totalExpense += job.totalExpense;
                totalProfit += job.netProfit;
                totalAcres += job.acres;
                if (job.status == 'completed') completedJobs++;
                if (job.status == 'pending') pendingJobs++;
                if (job.status == 'in_progress') inProgressJobs++;
              }

              // Group crops by type for category chart
              final Map<String, double> cropProfit = {};
              for (final job in jobs) {
                cropProfit[job.cropType] =
                    (cropProfit[job.cropType] ?? 0) + job.netProfit;
              }

              // Sort crops by profit
              final sortedCrops = cropProfit.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value));

              // Get top 5 crops for chart
              final topCrops = sortedCrops.take(6).toList();
              final maxProfit = topCrops.isEmpty
                  ? 100
                  : topCrops.map((e) => e.value).reduce((a, b) => a > b ? a : b);

              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Hero Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isDark
                              ? [const Color(0xFF1B5E20), const Color(0xFF2E7D32)]
                              : [const Color(0xFF2E7D32), const Color(0xFF66BB6A)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        children: [
                          Text(
                            _t('Total Net Profit', 'کل خالص منافع', 'Kul Khalis Munafa'),
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.white.withValues(alpha: 0.8),
                              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Rs ${totalProfit.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _heroStat(
                                _t('Income', 'آمدن', 'Aamdani'),
                                'Rs ${totalIncome.toStringAsFixed(0)}',
                                Icons.arrow_upward_rounded,
                                isDark,
                              ),
                              Container(
                                width: 1,
                                height: 40,
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                              _heroStat(
                                _t('Expense', 'خرچہ', 'Kharcha'),
                                'Rs ${totalExpense.toStringAsFixed(0)}',
                                Icons.arrow_downward_rounded,
                                isDark,
                              ),
                              Container(
                                width: 1,
                                height: 40,
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                              _heroStat(
                                _t('Acres', 'ایکڑ', 'Acre'),
                                totalAcres.toStringAsFixed(1),
                                Icons.crop_square_rounded,
                                isDark,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Stats Row
                    Row(
                      children: [
                        Expanded(
                          child: _statCard(
                            title: _t('Total Jobs', 'کل کام', 'Kul Kaam'),
                            value: jobs.length.toString(),
                            icon: Icons.agriculture_rounded,
                            color: primary,
                            isDark: isDark,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _statCard(
                            title: _t('Completed', 'مکمل', 'Mukammal'),
                            value: completedJobs.toString(),
                            icon: Icons.check_circle_rounded,
                            color: Colors.green,
                            isDark: isDark,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _statCard(
                            title: _t('In Progress', 'جاری', 'Jaari'),
                            value: inProgressJobs.toString(),
                            icon: Icons.pending_rounded,
                            color: Colors.orange,
                            isDark: isDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _statCard(
                            title: _t('Pending', 'باقی', 'Baqi'),
                            value: pendingJobs.toString(),
                            icon: Icons.pending_rounded,
                            color: Colors.grey,
                            isDark: isDark,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _statCard(
                            title: _t('Avg Profit/Job', 'اوسط منافع', 'Aosta Munafa'),
                            value: jobs.isEmpty
                                ? 'Rs 0'
                                : 'Rs ${(totalProfit / jobs.length).toStringAsFixed(0)}',
                            icon: Icons.trending_up_rounded,
                            color: Colors.blue,
                            isDark: isDark,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _statCard(
                            title: _t('Avg Profit/Acre', 'فی ایکڑ منافع', 'Fee Acre Munafa'),
                            value: totalAcres == 0
                                ? 'Rs 0'
                                : 'Rs ${(totalProfit / totalAcres).toStringAsFixed(0)}',
                            icon: Icons.crop_square_rounded,
                            color: Colors.purple,
                            isDark: isDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Category-wise Bar Chart
                    if (topCrops.isNotEmpty) ...[
                      Text(
                        _t('Profit by Crop', 'فصل کے مطابق منافع', 'Fasal Kay Mutabiq Munafa'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 280,
                        child: BarChart(
                          BarChartData(
                            alignment: BarChartAlignment.spaceAround,
                            maxY: maxProfit * 1.2,
                            barTouchData: BarTouchData(enabled: true),
                            titlesData: FlTitlesData(
                              show: true,
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (value, meta) {
                                    final index = value.toInt();
                                    if (index >= 0 && index < topCrops.length) {
                                      final cropName = topCrops[index].key;
                                      return Transform.rotate(
                                        angle: -0.5,
                                        child: Text(
                                          cropName.length > 8
                                              ? '${cropName.substring(0, 6)}..'
                                              : cropName,
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: Colors.grey[500],
                                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                          ),
                                        ),
                                      );
                                    }
                                    return const Text('');
                                  },
                                  reservedSize: 60,
                                ),
                              ),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 45,
                                  getTitlesWidget: (value, meta) {
                                    return Text(
                                      'Rs ${(value / 1000).toStringAsFixed(0)}k',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.grey[500],
                                      ),
                                    );
                                  },
                                ),
                              ),
                              topTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false)),
                              rightTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false)),
                            ),
                            gridData: FlGridData(
                              show: true,
                              drawVerticalLine: false,
                              getDrawingHorizontalLine: (value) {
                                return FlLine(
                                  color: Colors.grey.withValues(alpha: 0.15),
                                  strokeWidth: 1,
                                );
                              },
                            ),
                            borderData: FlBorderData(show: false),
                            barGroups: topCrops.asMap().entries.map((entry) {
                              final index = entry.key;
                              final crop = entry.value;
                              return BarChartGroupData(
                                x: index,
                                barRods: [
                                  BarChartRodData(
                                    toY: crop.value,
                                    color: crop.value >= 0 ? primary : Colors.red,
                                    width: 30,
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(6),
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Crop Details List
                    if (sortedCrops.isNotEmpty) ...[
                      Text(
                        _t('Crop Details', 'فصل کی تفصیل', 'Fasal Ki Tafseel'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...sortedCrops.map((e) {
                        final maxProfitCrop = sortedCrops.first.value;
                        final percentage = maxProfitCrop > 0 ? e.value / maxProfitCrop : 0.0;
                        final isPositive = e.value >= 0;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: (isPositive ? primary : Colors.red).withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Center(
                                          child: Text(
                                            '🌾',
                                            style: const TextStyle(fontSize: 22),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        e.key,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: isDark ? Colors.white : Colors.black,
                                          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: isPositive ? Colors.green.withValues(alpha: 0.1) : Colors.red.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      'Rs ${e.value.toStringAsFixed(0)}',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: isPositive ? Colors.green : Colors.red,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: percentage.clamp(0.0, 1.0),
                                  backgroundColor: Colors.grey.withValues(alpha: 0.15),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    isPositive ? primary : Colors.red,
                                  ),
                                  minHeight: 6,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    _t('Share', 'حصہ', 'Hissa'),
                                    style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                  ),
                                  Text(
                                    '${(percentage * 100).toStringAsFixed(1)}%',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: isDark ? Colors.white70 : Colors.grey[700],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                    ],

                    // Empty State
                    if (jobs.isEmpty)
                      Center(
                        child: Column(
                          children: [
                            const SizedBox(height: 40),
                            Icon(Icons.bar_chart_rounded,
                                size: 80, color: Colors.grey.withValues(alpha: 0.4)),
                            const SizedBox(height: 16),
                            Text(
                              _t('No data yet', 'ابھی کوئی ڈیٹا نہیں', 'Abhi koi data nahi'),
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey[500],
                                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _t('Add jobs to see profit analysis', 'منافع دیکھنے کے لیے کام شامل کریں', 'Munafa dekhne ke liye kaam shamil karein'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[400],
                                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                              ),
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
      ),
    );
  }

  Widget _heroStat(String label, String value, IconData icon, bool isDark) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 18),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 11,
            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
          ),
        ),
      ],
    );
  }

  Widget _statCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withValues(alpha: 0.9), color.withValues(alpha: 0.7)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 22),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          Text(
            title,
            style: TextStyle(
              fontSize: 9,
              color: Colors.white.withValues(alpha: 0.9),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}