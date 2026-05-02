import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../../main.dart';
import '../../utils/language_manager.dart';
import '../farmers/farmers_screen.dart';
import '../workers/workers_screen.dart';
import '../jobs/jobs_screen.dart';
import '../profit/profit_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  String _selectedLang = 'en';

  @override
  void initState() {
    super.initState();
    _loadLanguage();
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

  List<Widget> get _screens => [
    HomeDashboard(selectedLang: _selectedLang, t: _t),
    const FarmersScreen(),
    const WorkersScreen(),
    const JobsScreen(),
    const ProfitScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'HarvestMate 🌾',
          style: TextStyle(
            fontFamily:
            _selectedLang == 'ur' ? 'NotoNastaliqUrdu' : null,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              isDark ? Icons.wb_sunny_rounded : Icons.nightlight_round,
            ),
            onPressed: toggleTheme,
            tooltip: _t('Toggle Theme', 'تھیم', 'Theme Badlein'),
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: KeyedSubtree(
          key: ValueKey(_currentIndex),
          child: _screens[_currentIndex],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF2E7D32),
        unselectedItemColor: Colors.grey,
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.home_rounded),
            label: _t('Home', 'ہوم', 'Ghar'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.people_rounded),
            label: _t('Farmers', 'کسان', 'Kisan'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.engineering_rounded),
            label: _t('Workers', 'مزدور', 'Mazdoor'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.agriculture_rounded),
            label: _t('Jobs', 'کام', 'Kaam'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.bar_chart_rounded),
            label: _t('Profit', 'منافع', 'Munafa'),
          ),
        ],
      ),
    );
  }
}

// ── Home Dashboard ─────────────────────────────────────────────────────────
class HomeDashboard extends StatefulWidget {
  final String selectedLang;
  final String Function(String, String, String) t;

  const HomeDashboard({
    super.key,
    required this.selectedLang,
    required this.t,
  });

  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<HomeDashboard>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  bool get isUrdu => widget.selectedLang == 'ur';

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeIn),
    );
    _slideAnim =
        Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(
          CurvedAnimation(parent: _slideController, curve: Curves.easeOut),
        );
    _fadeController.forward();
    _slideController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return FadeTransition(
      opacity: _fadeAnim,
      child: SlideTransition(
        position: _slideAnim,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Hero Lottie + Welcome ──────────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [
                      const Color(0xFF1B5E20),
                      const Color(0xFF2E7D32)
                    ]
                        : [
                      const Color(0xFF2E7D32),
                      const Color(0xFF66BB6A)
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF2E7D32).withValues(alpha: 0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Lottie animation
                    Lottie.asset(
                      'assets/animations/harvest.json',
                      height: 160,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stack) => const Icon(
                        Icons.agriculture_rounded,
                        size: 80,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      widget.t(
                        '🌾 Welcome to HarvestMate!',
                        '🌾 ہارویسٹ میٹ میں خوش آمدید!',
                        '🌾 HarvestMate mein Khush Amdeed!',
                      ),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.t(
                        'Your smart harvesting companion',
                        'آپ کا ذہین فصل کاری ساتھی',
                        'Aapka smart harvesting saathi',
                      ),
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.85),
                        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    // Stats row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _statChip(
                          widget.t('Jobs', 'کام', 'Kaam'),
                          '0',
                          Icons.agriculture_rounded,
                        ),
                        const SizedBox(width: 12),
                        _statChip(
                          widget.t('Profit', 'منافع', 'Munafa'),
                          'Rs 0',
                          Icons.trending_up_rounded,
                        ),
                        const SizedBox(width: 12),
                        _statChip(
                          widget.t('Farmers', 'کسان', 'Kisan'),
                          '0',
                          Icons.people_rounded,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ── Quick Actions ──────────────────────────────────────
              _sectionTitle(
                widget.t('Quick Actions', 'فوری اقدامات', 'Quick Actions'),
                isDark,
              ),

              const SizedBox(height: 12),

              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.25,
                children: [
                  _actionCard(
                    context,
                    icon: Icons.people_rounded,
                    color: const Color(0xFF1976D2),
                    title: widget.t('Farmers', 'کسان', 'Kisan'),
                    subtitle: widget.t(
                        'Manage records', 'ریکارڈ دیکھیں', 'Record dekhein'),
                    onTap: () {},
                  ),
                  _actionCard(
                    context,
                    icon: Icons.engineering_rounded,
                    color: const Color(0xFF7B1FA2),
                    title: widget.t('Workers', 'مزدور', 'Mazdoor'),
                    subtitle: widget.t(
                        'Manage wages', 'اجرت دیکھیں', 'Ujrat dekhein'),
                    onTap: () {},
                  ),
                  _actionCard(
                    context,
                    icon: Icons.agriculture_rounded,
                    color: const Color(0xFF2E7D32),
                    title: widget.t('New Job', 'نیا کام', 'Naya Kaam'),
                    subtitle: widget.t(
                        'Record job', 'کام درج کریں', 'Kaam darj karein'),
                    onTap: () {},
                  ),
                  _actionCard(
                    context,
                    icon: Icons.receipt_long_rounded,
                    color: const Color(0xFFF57C00),
                    title: widget.t('Expenses', 'اخراجات', 'Kharcha'),
                    subtitle: widget.t(
                        'Track costs', 'اخراجات دیکھیں', 'Kharcha dekhein'),
                    onTap: () {},
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // ── Today summary ──────────────────────────────────────
              _sectionTitle(
                widget.t("Today's Summary", 'آج کا خلاصہ', 'Aaj ka Khulasa'),
                isDark,
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _summaryCard(
                      context,
                      title: widget.t('Income', 'آمدن', 'Aamdani'),
                      value: 'Rs 0',
                      icon: Icons.arrow_upward_rounded,
                      color: const Color(0xFF2E7D32),
                      isDark: isDark,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _summaryCard(
                      context,
                      title: widget.t('Expense', 'خرچہ', 'Kharcha'),
                      value: 'Rs 0',
                      icon: Icons.arrow_downward_rounded,
                      color: Colors.red,
                      isDark: isDark,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Net profit card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1E1E1E)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFF2E7D32).withValues(alpha: 0.3),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2E7D32)
                                .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.account_balance_wallet_rounded,
                            color: Color(0xFF2E7D32),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          widget.t(
                              'Net Profit', 'خالص منافع', 'Net Munafa'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF1A1A1A),
                            fontFamily:
                            isUrdu ? 'NotoNastaliqUrdu' : null,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Rs 0',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E7D32),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ── Recent Activity ────────────────────────────────────
              _sectionTitle(
                widget.t(
                    'Recent Activity', 'حالیہ سرگرمی', 'Haalia Kaam'),
                isDark,
              ),

              const SizedBox(height: 12),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color:
                  isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Lottie.asset(
                      'assets/animations/harvest.json',
                      height: 100,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stack) => Icon(
                        Icons.inbox_rounded,
                        size: 48,
                        color: Colors.grey.withValues(alpha: 0.5),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.t(
                        'No activity yet\nStart by adding a farmer!',
                        'ابھی کوئی سرگرمی نہیں\nکسان شامل کریں!',
                        'Abhi koi kaam nahi\nKisan shamil karein!',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, bool isDark) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: isDark ? Colors.white : const Color(0xFF1A1A1A),
        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
      ),
    );
  }

  Widget _statChip(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _actionCard(
      BuildContext context, {
        required IconData icon,
        required Color color,
        required String title,
        required String subtitle,
        required VoidCallback onTap,
      }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.15),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
              ),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: Colors.grey[500],
                fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(
      BuildContext context, {
        required String title,
        required String value,
        required IconData icon,
        required Color color,
        required bool isDark,
      }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 16),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[500],
                  fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}