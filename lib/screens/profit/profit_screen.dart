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
  late Animation<double> _scaleAnim;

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
    _scaleAnim = Tween<double>(begin: 0.9, end: 1).animate(
      CurvedAnimation(parent: _animController, curve: Curves.elasticOut),
    );
    _animController.forward();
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
    if (_selectedLang == 'roman_ur') return roman;
    return en;
  }

  bool get isUrdu => _selectedLang == 'ur';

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

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF5F5F5),
          appBar: AppBar(
            title: Text(
              _t('Profit Analysis', 'منافع تجزیہ', 'Munafa Tajzia'),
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
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Hero Card with Multi-Color Gradient
                    ScaleTransition(
                      scale: _scaleAnim,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              primary,
                              orange,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: primary.withValues(alpha: 0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Text(
                              _t('Total Net Profit', 'کل خالص منافع', 'Kul Khalis Munafa'),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.9),
                                letterSpacing: 1,
                                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Rs ${_formatCurrency(totalProfit)}',
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                Expanded(
                                  child: _heroStat(
                                    _t('Income', 'آمدن', 'Aamdani'),
                                    'Rs ${_formatCurrency(totalIncome)}',
                                    Icons.arrow_upward_rounded,
                                    Colors.white,
                                  ),
                                ),
                                Container(
                                  width: 1,
                                  height: 40,
                                  color: Colors.white.withValues(alpha: 0.2),
                                ),
                                Expanded(
                                  child: _heroStat(
                                    _t('Expense', 'خرچہ', 'Kharcha'),
                                    'Rs ${_formatCurrency(totalExpense)}',
                                    Icons.arrow_downward_rounded,
                                    Colors.white,
                                  ),
                                ),
                                Container(
                                  width: 1,
                                  height: 40,
                                  color: Colors.white.withValues(alpha: 0.2),
                                ),
                                Expanded(
                                  child: _heroStat(
                                    _t('Acres', 'ایکڑ', 'Acre'),
                                    totalAcres.toStringAsFixed(1),
                                    Icons.crop_square_rounded,
                                    Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Stats Grid - Properly Aligned
                    Container(
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(child: _statCard(
                                title: _t('Total Jobs', 'کل کام', 'Kul Kaam'),
                                value: jobs.length.toString(),
                                icon: Icons.agriculture_rounded,
                                color: primary,
                                isDark: isDark,
                              )),
                              const SizedBox(width: 10),
                              Expanded(child: _statCard(
                                title: _t('Completed', 'مکمل', 'Mukammal'),
                                value: completedJobs.toString(),
                                icon: Icons.check_circle_rounded,
                                color: Colors.green,
                                isDark: isDark,
                              )),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(child: _statCard(
                                title: _t('In Progress', 'جاری', 'Jaari'),
                                value: inProgressJobs.toString(),
                                icon: Icons.pending_rounded,
                                color: Colors.orange,
                                isDark: isDark,
                              )),
                              const SizedBox(width: 10),
                              Expanded(child: _statCard(
                                title: _t('Pending', 'باقی', 'Baqi'),
                                value: pendingJobs.toString(),
                                icon: Icons.hourglass_empty_rounded,
                                color: Colors.grey,
                                isDark: isDark,
                              )),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(child: _statCard(
                                title: _t('Avg Profit/Job', 'اوسط منافع', 'Aosta Munafa'),
                                value: jobs.isEmpty ? 'Rs 0' : 'Rs ${_formatCurrency(totalProfit / jobs.length)}',
                                icon: Icons.trending_up_rounded,
                                color: Colors.blue,
                                isDark: isDark,
                              )),
                              const SizedBox(width: 10),
                              Expanded(child: _statCard(
                                title: _t('Avg Profit/Acre', 'فی ایکڑ', 'Fee Acre'),
                                value: totalAcres == 0 ? 'Rs 0' : 'Rs ${_formatCurrency(totalProfit / totalAcres)}',
                                icon: Icons.crop_square_rounded,
                                color: Colors.purple,
                                isDark: isDark,
                              )),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
// Profit by Crop Chart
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
                      const SizedBox(height: 6),
                      Text(
                        _t('Visual breakdown of profits across different crops',
                            'مختلف فصلوں کے منافع کی گرافیکل تفصیل',
                            'Mukhtalif fasalon ke munafa ki graphical tafseel'),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        height: 300,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 10,
                            ),
                          ],
                        ),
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
                                      fontSize: 12,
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
                                        padding: const EdgeInsets.only(top: 8),
                                        child: Text(
                                          _getDisplayCrop(cropName),
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: isDark ? Colors.white70 : Colors.grey[700],
                                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                          ),
                                        ),
                                      );
                                    }
                                    return const Text('');
                                  },
                                  reservedSize: 50,
                                ),
                              ),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 60,
                                  getTitlesWidget: (value, meta) {
                                    return Text(
                                      'Rs ${_formatCurrency(value)}',
                                      style: TextStyle(
                                        fontSize: 11,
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
                                  color: Colors.grey.withValues(alpha: 0.2),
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
                                    toY: crop.value,
                                    color: isPositive
                                        ? (crop.value == maxProfit
                                        ? const Color(0xFFF57C00)  // Orange for highest
                                        : const Color(0xFFFFB74D)) // Light orange for others
                                        : Colors.red,
                                    width: 40,
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(8),
                                    ),
                                    backDrawRodData: BackgroundBarChartRodData(
                                      show: true,
                                      toY: 0,
                                      color: Colors.grey.withValues(alpha: 0.1),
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

                    // Crop Performance List
                    if (sortedCrops.isNotEmpty) ...[
                      Text(
                        _t('Crop Performance', 'فصل کی کارکردگی', 'Fasal Ki Performance'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                          fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _t('Detailed breakdown of each crop\'s contribution',
                            'ہر فصل کے منافع کی تفصیلی خرابی',
                            'Har fasal ke munafa ki tafseeli tabeeri'),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 16),
                      ...sortedCrops.map((e) {
                        final maxProfitCrop = sortedCrops.first.value;
                        final percentage = maxProfitCrop > 0 ? e.value / maxProfitCrop : 0.0;
                        final isPositive = e.value >= 0;
                        final displayCrop = _getDisplayCrop(e.key);

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                            border: Border.all(
                              color: (isPositive ? Colors.green : Colors.red).withValues(alpha: 0.15),
                            ),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 50,
                                    height: 50,
                                    decoration: BoxDecoration(
                                      color: (isPositive ? const Color(0xFFF57C00) : Colors.red).withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Center(
                                      child: Text(
                                        '🌾',
                                        style: TextStyle(fontSize: 26),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          displayCrop,
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: isDark ? Colors.white : Colors.black,
                                            fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                                          ),
                                        ),
                                        Text(
                                          _t('Total Profit', 'کل منافع', 'Kul Munafa'),
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.grey[500],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: isPositive ? const Color(0xFFF57C00) : Colors.red,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      'Rs ${_formatCurrency(e.value)}',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: LinearProgressIndicator(
                                        value: percentage.clamp(0.0, 1.0),
                                        backgroundColor: Colors.grey.withValues(alpha: 0.15),
                                        valueColor: AlwaysStoppedAnimation<Color>(
                                          isPositive ? const Color(0xFFF57C00) : Colors.red,
                                        ),
                                        minHeight: 8,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  SizedBox(
                                    width: 50,
                                    child: Text(
                                      '${(percentage * 100).toStringAsFixed(1)}%',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: isPositive ? const Color(0xFFF57C00) : Colors.red,
                                      ),
                                      textAlign: TextAlign.end,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Icon(Icons.trending_up_rounded, size: 14, color: Colors.grey[500]),
                                  const SizedBox(width: 4),
                                  Text(
                                    _t('Share', 'حصہ', 'Hissa'),
                                    style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${(percentage * 100).toStringAsFixed(1)}%',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: isPositive ? const Color(0xFFF57C00) : Colors.red,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text('Rs', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.grey[500])),                                  const SizedBox(width: 4),
                                  Text(
                                    _t('Contribution', 'شراکت', 'Shirkat'),
                                    style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${((e.value / totalProfit) * 100).toStringAsFixed(1)}%',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: isPositive ? const Color(0xFFF57C00) : Colors.red,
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
                            const SizedBox(height: 60),
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF4CAF50).withValues(alpha: 0.2),
                                    blurRadius: 20,
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.bar_chart_rounded,
                                size: 70,
                                color: const Color(0xFF4CAF50).withValues(alpha: 0.5),
                              ),
                            ),
                            const SizedBox(height: 24),
                            Text(
                              _t('No Data Available', 'کوئی ڈیٹا دستیاب نہیں', 'Koi Data Dastiyab Nahi'),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.black,
                                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _t('Start adding jobs to see your profit analysis',
                                  'منافع تجزیہ دیکھنے کے لیے کام شامل کریں',
                                  'Munafa tajzia dekhne ke liye kaam shamil karein'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[500],
                                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                              ),
                            ),
                            const SizedBox(height: 40),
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
  }

  String _getDisplayCrop(String englishCrop) {
    if (_selectedLang == 'ur') {
      switch (englishCrop) {
        case 'Wheat': return 'گندم';
        case 'Rice': return 'چاول';
        case 'Cotton': return 'کپاس';
        case 'Sugarcane': return 'گنا';
        case 'Corn': return 'مکئی';
        case 'Sunflower': return 'سورج مکھی';
        default: return englishCrop;
      }
    } else if (_selectedLang == 'roman_ur') {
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

  Widget _heroStat(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.8),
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
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(
          color: color.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey[600],
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}