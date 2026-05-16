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
  String _userPhone = '';
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _loadUserPhone();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeIn),
    );
    _scaleAnim = Tween<double>(begin: 0.9, end: 1).animate(
      CurvedAnimation(parent: _animController, curve: Curves.elasticOut),
    );
    _animController.forward();
  }

  Future<void> _loadUserPhone() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => _userPhone = prefs.getString('phone') ?? '');
  }

  // ✅ FIX: Get current language directly from notifier
  String _t(String en, String ur, String roman) {
    final lang = languageNotifier.value;
    if (lang == 'ur') return ur;
    if (lang == 'roman') return roman;
    return en;
  }

  bool get isUrdu => languageNotifier.value == 'ur';
  bool get isRoman => languageNotifier.value == 'roman';

  Future<void> _refreshData() async {
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) setState(() {});
  }

  String _formatCurrency(double amount) {
    if (amount >= 10000000) {
      return '${(amount / 10000000).toStringAsFixed(1)}Cr';
    } else if (amount >= 100000) {
      return '${(amount / 100000).toStringAsFixed(1)}Lac';
    } else if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(1)}k';
    }
    return amount.toStringAsFixed(0);
  }

  String _getDisplayCrop(String englishCrop) {
    final lang = languageNotifier.value;
    if (lang == 'ur') {
      switch (englishCrop) {
        case 'Wheat': return 'گندم';
        case 'Rice': return 'چاول';
        case 'Cotton': return 'کپاس';
        case 'Sugarcane': return 'گنا';
        case 'Corn': return 'مکئی';
        case 'Sunflower': return 'سورج مکھی';
        default: return englishCrop;
      }
    } else if (lang == 'roman') {
      switch (englishCrop) {
        case 'Wheat': return 'Gandum';
        case 'Rice': return 'Chawal';
        case 'Cotton': return 'Kapas';
        case 'Sugarcane': return 'Ganna';
        case 'Corn': return 'Makai';
        case 'Sunflower': return 'Suraj Mukhi';
        default: return englishCrop;
      }
    }
    return englishCrop;
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = const Color(0xFF2E7D32);
    final orange = const Color(0xFFF57C00);

    // ✅ FIX: Listen to language changes and rebuild
    return ValueListenableBuilder(
      valueListenable: languageNotifier,
      builder: (context, language, child) {
        return Scaffold(
          backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF8F9FA),
          body: RefreshIndicator(
            onRefresh: _refreshData,
            color: primary,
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

                  final Map<String, double> cropProfit = {};
                  for (final job in jobs) {
                    cropProfit[job.cropType] =
                        (cropProfit[job.cropType] ?? 0) + job.netProfit;
                  }

                  final sortedCrops = cropProfit.entries.toList()
                    ..sort((a, b) => b.value.compareTo(a.value));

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
                        ScaleTransition(
                          scale: _scaleAnim,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF2E7D32), Color(0xFFF57C00)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(28),
                              boxShadow: [
                                BoxShadow(
                                  color: primary.withAlpha(76),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Text(
                                  _t('Total Net Profit', 'کل خالص منافع', 'Kul Khalis Munafa'),
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.white.withAlpha(230),
                                    letterSpacing: 1,
                                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Rs ${_formatCurrency(totalProfit)}',
                                  style: const TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    letterSpacing: 1,
                                  ),
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                  children: [
                                    Expanded(
                                      child: _heroStat(
                                        _t('Income', 'آمدن', 'Aamdani'),
                                        'Rs ${_formatCurrency(totalIncome)}',
                                        Icons.arrow_upward_rounded,
                                      ),
                                    ),
                                    Container(
                                      width: 1,
                                      height: 45,
                                      color: Colors.white.withAlpha(51),
                                    ),
                                    Expanded(
                                      child: _heroStat(
                                        _t('Expense', 'خرچہ', 'Kharcha'),
                                        'Rs ${_formatCurrency(totalExpense)}',
                                        Icons.arrow_downward_rounded,
                                      ),
                                    ),
                                    Container(
                                      width: 1,
                                      height: 45,
                                      color: Colors.white.withAlpha(51),
                                    ),
                                    Expanded(
                                      child: _heroStat(
                                        _t('Acres', 'ایکڑ', 'Acre'),
                                        totalAcres.toStringAsFixed(1),
                                        Icons.crop_square_rounded,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Stats Grid - Icon on Top (Fixed Overflow)
                        GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.2,
                          children: [
                            _statCardVertical(
                              title: _t('Total Jobs', 'کل کام', 'Kul Kaam'),
                              value: jobs.length.toString(),
                              icon: Icons.agriculture_rounded,
                              color: primary,
                              isDark: isDark,
                            ),
                            _statCardVertical(
                              title: _t('Completed', 'مکمل', 'Mukammal'),
                              value: completedJobs.toString(),
                              icon: Icons.check_circle_rounded,
                              color: Colors.green,
                              isDark: isDark,
                            ),
                            _statCardVertical(
                              title: _t('In Progress', 'جاری', 'Jari'),
                              value: inProgressJobs.toString(),
                              icon: Icons.pending_rounded,
                              color: Colors.orange,
                              isDark: isDark,
                            ),
                            _statCardVertical(
                              title: _t('Pending', 'باقی', 'Baqi'),
                              value: pendingJobs.toString(),
                              icon: Icons.hourglass_empty_rounded,
                              color: Colors.grey,
                              isDark: isDark,
                            ),
                            _statCardVertical(
                              title: _t('Avg Profit/Job', 'اوسط منافع', 'Aosta Munafa'),
                              value: jobs.isEmpty ? 'Rs 0' : 'Rs ${_formatCurrency(totalProfit / jobs.length)}',
                              icon: Icons.trending_up_rounded,
                              color: Colors.blue,
                              isDark: isDark,
                            ),
                            _statCardVertical(
                              title: _t('Avg Profit/Acre', 'فی ایکڑ', 'Fee Acre'),
                              value: totalAcres == 0 ? 'Rs 0' : 'Rs ${_formatCurrency(totalProfit / totalAcres)}',
                              icon: Icons.crop_square_rounded,
                              color: Colors.purple,
                              isDark: isDark,
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Profit by Crop Chart - GREEN THEME
                        if (topCrops.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: isDark ? [const Color(0xFF1E1E1E), const Color(0xFF2A2A2A)] : [Colors.white, const Color(0xFFF8F9FA)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withAlpha(13),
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
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: primary.withAlpha(25),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Icon(Icons.bar_chart_rounded, color: primary, size: 22),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      _t('Profit by Crop', 'فصل کے مطابق منافع', 'Fasal Kay Mutabiq Munafa'),
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                        color: isDark ? Colors.white : Colors.black87,
                                        letterSpacing: -0.3,
                                        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _t('Visual breakdown of profits across different crops',
                                      'مختلف فصلوں کے منافع کی گرافیکل تفصیل',
                                      'Mukhtalif fasalon ke munafa ki graphical tafseel'),
                                  style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                                ),
                                const SizedBox(height: 20),
                                SizedBox(
                                  height: 260,
                                  child: BarChart(
                                    BarChartData(
                                      alignment: BarChartAlignment.spaceAround,
                                      maxY: maxProfit * 1.15,
                                      barTouchData: BarTouchData(
                                        enabled: true,
                                        touchTooltipData: BarTouchTooltipData(
                                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                            return BarTooltipItem(
                                              'Rs ${rod.toY.toStringAsFixed(0)}',
                                              const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 11,
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                      titlesData: FlTitlesData(
                                        show: true,
                                        bottomTitles: AxisTitles(
                                          sideTitles: SideTitles(
                                            showTitles: true,
                                            getTitlesWidget: (value, meta) {
                                              final index = value.toInt();
                                              if (index >= 0 && index < topCrops.length) {
                                                final cropName = topCrops[index].key;
                                                return Padding(
                                                  padding: const EdgeInsets.only(top: 6),
                                                  child: Text(
                                                    _getDisplayCrop(cropName),
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.w600,
                                                      color: isDark ? Colors.white70 : Colors.grey[700],
                                                      fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                                    ),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                );
                                              }
                                              return const Text('');
                                            },
                                            reservedSize: 45,
                                          ),
                                        ),
                                        leftTitles: AxisTitles(
                                          sideTitles: SideTitles(
                                            showTitles: true,
                                            reservedSize: 55,
                                            getTitlesWidget: (value, meta) {
                                              return Text(
                                                'Rs ${_formatCurrency(value)}',
                                                style: TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w600,
                                                  color: isDark ? Colors.white70 : Colors.grey[700],
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                        topTitles: const AxisTitles(
                                          sideTitles: SideTitles(showTitles: false),
                                        ),
                                        rightTitles: const AxisTitles(
                                          sideTitles: SideTitles(showTitles: false),
                                        ),
                                      ),
                                      gridData: FlGridData(
                                        show: true,
                                        drawVerticalLine: false,
                                        getDrawingHorizontalLine: (value) {
                                          return FlLine(
                                            color: Colors.grey.withAlpha(51),
                                            strokeWidth: 1,
                                          );
                                        },
                                      ),
                                      borderData: FlBorderData(show: false),
                                      barGroups: topCrops.asMap().entries.map((entry) {
                                        final index = entry.key;
                                        final crop = entry.value;
                                        final isPositive = crop.value >= 0;
                                        return BarChartGroupData(
                                          x: index,
                                          barRods: [
                                            BarChartRodData(
                                              toY: crop.value.abs(),
                                              color: isPositive ? primary : Colors.red,
                                              width: 30,
                                              borderRadius: const BorderRadius.vertical(
                                                top: Radius.circular(6),
                                              ),
                                              backDrawRodData: BackgroundBarChartRodData(
                                                show: true,
                                                toY: 0,
                                                color: Colors.grey.withAlpha(25),
                                              ),
                                            ),
                                          ],
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],

                        // Crop Performance List - GREEN THEME
                        if (sortedCrops.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: isDark ? [const Color(0xFF1E1E1E), const Color(0xFF2A2A2A)] : [Colors.white, const Color(0xFFF8F9FA)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withAlpha(13),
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
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: primary.withAlpha(25),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Icon(Icons.agriculture_rounded, color: primary, size: 22),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      _t('Crop Performance', 'فصل کی کارکردگی', 'Fasal Ki Performance'),
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                        color: isDark ? Colors.white : Colors.black87,
                                        letterSpacing: -0.3,
                                        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _t('Detailed breakdown of each crop\'s contribution',
                                      'ہر فصل کے منافع کی تفصیلی خرابی',
                                      'Har fasal ke munafa ki tafseeli tabeeri'),
                                  style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                                ),
                                const SizedBox(height: 16),
                                ...sortedCrops.map((e) {
                                  final maxProfitCrop = sortedCrops.first.value;
                                  final percentage = maxProfitCrop > 0 ? e.value / maxProfitCrop : 0.0;
                                  final isPositive = e.value >= 0;
                                  final displayCrop = _getDisplayCrop(e.key);
                                  final contribution = totalProfit != 0 ? (e.value / totalProfit) * 100 : 0;

                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: isDark ? const Color(0xFF2A2A2A) : const Color(0xFFF5F5F5),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: primary.withAlpha(38),
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              width: 45,
                                              height: 45,
                                              decoration: BoxDecoration(
                                                color: primary.withAlpha(25),
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: Center(
                                                child: Text(
                                                  '🌾',
                                                  style: TextStyle(fontSize: 22),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    displayCrop,
                                                    style: TextStyle(
                                                      fontSize: 15,
                                                      fontWeight: FontWeight.bold,
                                                      color: isDark ? Colors.white : Colors.black,
                                                      fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                                    ),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                  Text(
                                                    _t('Total Profit', 'کل منافع', 'Kul Munafa'),
                                                    style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                              decoration: BoxDecoration(
                                                color: primary,
                                                borderRadius: BorderRadius.circular(16),
                                              ),
                                              child: Text(
                                                'Rs ${_formatCurrency(e.value)}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: ClipRRect(
                                                borderRadius: BorderRadius.circular(6),
                                                child: LinearProgressIndicator(
                                                  value: percentage.clamp(0.0, 1.0),
                                                  backgroundColor: Colors.grey.withAlpha(38),
                                                  valueColor: AlwaysStoppedAnimation<Color>(
                                                    primary,
                                                  ),
                                                  minHeight: 6,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            SizedBox(
                                              width: 45,
                                              child: Text(
                                                '${(percentage * 100).toStringAsFixed(1)}%',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: primary,
                                                ),
                                                textAlign: TextAlign.end,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        Row(
                                          children: [
                                            Icon(Icons.trending_up_rounded, size: 12, color: Colors.grey[500]),
                                            const SizedBox(width: 4),
                                            Text(
                                              _t('Share', 'حصہ', 'Hissa'),
                                              style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              '${(percentage * 100).toStringAsFixed(1)}%',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w600,
                                                color: primary,
                                              ),
                                            ),
                                            const Spacer(),
                                            Text(
                                              _t('Contribution', 'شراکت', 'Shirkat'),
                                              style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              '${contribution.toStringAsFixed(1)}%',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w600,
                                                color: primary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ],

                        // Empty State
                        if (jobs.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(30),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: isDark ? [const Color(0xFF1E1E1E), const Color(0xFF2A2A2A)] : [Colors.white, const Color(0xFFF8F9FA)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: primary.withAlpha(25),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.bar_chart_rounded,
                                    size: 60,
                                    color: primary.withAlpha(128),
                                  ),
                                ),
                                const SizedBox(height: 20),
                                Text(
                                  _t('No Data Available', 'کوئی ڈیٹا دستیاب نہیں', 'Koi Data Dastiyab Nahi'),
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? Colors.white : Colors.black,
                                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _t('Start adding jobs to see your profit analysis',
                                      'منافع تجزیہ دیکھنے کے لیے کام شامل کریں',
                                      'Munafa tajzia dekhne ke liye kaam shamil karein'),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[500],
                                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _heroStat(String label, String value, IconData icon) {
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(51),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withAlpha(204),
              fontSize: 9,
              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // Vertical stat card with icon on top - No overflow
  Widget _statCardVertical({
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
          colors: isDark ? [const Color(0xFF1E1E1E), const Color(0xFF2A2A2A)] : [Colors.white, const Color(0xFFF8F9FA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: color.withAlpha(15),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(
          color: color.withAlpha(30),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withAlpha(20),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Icon(icon, color: color, size: 22),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: TextStyle(
              fontSize: 9,
              color: Colors.grey[500],
              fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}