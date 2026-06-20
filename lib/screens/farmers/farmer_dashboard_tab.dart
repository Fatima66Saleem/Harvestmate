import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../db/database_instance.dart';
import '../../utils/data_sync_notifier.dart';
import '../../utils/format_helper.dart';
import '../../utils/harvestmate_qr.dart';
import '../../utils/language_manager.dart';
import '../../utils/l10n_helper.dart';
import '../../utils/ui_constants.dart';
import '../../widgets/dashboard_widgets.dart';
import '../shared/profile_qr_screen.dart';
import '../shared/harvestmate_qr_scanner_screen.dart';
import '../../widgets/worker_qr_sheet.dart';

/// Farmer home dashboard
class FarmerDashboard extends StatefulWidget {
  final String farmerName;
  final String farmerPhone;
  final dynamic profilePic;
  final ValueChanged<int> onNavigate;

  const FarmerDashboard({
    super.key,
    required this.farmerName,
    required this.farmerPhone,
    this.profilePic,
    required this.onNavigate,
  });

  @override
  State<FarmerDashboard> createState() => _FarmerDashboardState();
}

class _FarmerDashboardState extends State<FarmerDashboard> {
  int _activeCrops = 0;
  int _activeDeals = 0;
  int _pendingDeals = 0;
  int _totalReviews = 0;
  bool _loading = true;
  bool _error = false;
  List<Map<String, dynamic>> _recentDeals = [];

  @override
  void initState() {
    super.initState();
    languageNotifier.addListener(_onLangChanged);
    dataSyncNotifier.addListener(_onDataSync);
    _loadStats();
  }

  @override
  void dispose() {
    languageNotifier.removeListener(_onLangChanged);
    dataSyncNotifier.removeListener(_onDataSync);
    super.dispose();
  }

  void _onLangChanged() {
    if (mounted) setState(() {});
  }

  void _onDataSync() {
    if (mounted) _loadStats();
  }

  String? get _fontFamily => urduFontFamily();

  String _cropName(String en) {
    const urMap = {
      'Wheat': 'گندم',
      'Rice': 'چاول',
      'Cotton': 'کپاس',
      'Sugarcane': 'گنا',
      'Corn': 'مکئی',
    };
    const romanMap = {
      'Wheat': 'Gandum',
      'Rice': 'Chawal',
      'Cotton': 'Kapaas',
      'Sugarcane': 'Ganna',
      'Corn': 'Makai',
    };
    final lang = languageNotifier.value;
    if (lang == 'ur') return urMap[en] ?? en;
    if (lang == 'roman') return romanMap[en] ?? en;
    return en;
  }

  Future<void> _loadStats() async {
    setState(() {
      _loading = true;
      _error = false;
    });

    try {
      final crops =
          await appDatabase.getFasalInfoByFarmer(widget.farmerPhone);
      final deals = await appDatabase.getDealsByFarmer(widget.farmerPhone);
      final reviews =
          await appDatabase.getReviewsByFarmer(widget.farmerPhone);

      final accepted = deals.where((d) => d.status == 'accepted').length;
      final pending = deals.where((d) => d.status == 'pending').length;

      final fasalList =
          await appDatabase.getFasalInfoByFarmer(widget.farmerPhone);
      final fasalById = {for (final f in fasalList) f.id: f};

      final recent = deals.take(5).map((d) {
        final fasal = fasalById[d.fasalInfoId];
        final cropLabel = fasal?.cropType != null
            ? _cropName(fasal!.cropType)
            : appTr('Crop', 'فصل', 'Fasal');
        return {
          'crop': cropLabel,
          'status': d.status,
          'operator': d.operatorPhone,
        };
      }).toList();

      if (!mounted) return;
      setState(() {
        _activeCrops = crops.length;
        _activeDeals = accepted;
        _pendingDeals = pending;
        _totalReviews = reviews.length;
        _recentDeals = recent;
        _loading = false;
      });
    } catch (e) {
      debugPrint('ERROR in FarmerDashboard _loadStats: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  void _nav(int index) {
    try {
      HapticFeedback.lightImpact();
    } catch (_) {}
    widget.onNavigate(index);
  }

  String _statusLabel(String status) {
    return switch (status) {
      'accepted' => appTr('Accepted', 'منظور', 'Manzoor'),
      'rejected' => appTr('Rejected', 'مسترد', 'Mustarad'),
      _ => appTr('Pending', 'زیر التواء', 'Zair al-Tawa'),
    };
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: languageNotifier,
      builder: (context, lang, _) => _buildContent(context, lang),
    );
  }

  Widget _buildContent(BuildContext context, String lang) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    if (_loading && _recentDeals.isEmpty) {
      return Center(child: CircularProgressIndicator(color: primary));
    }

    return RefreshIndicator(
      onRefresh: _loadStats,
      color: primary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(UIConstants.paddingMedium),
        children: [
          if (_error) _errorBanner(isDark),
          _profileCard(isDark, primary, lang),
          const SizedBox(height: 16),
          if (_pendingDeals > 0) ...[
            _pendingSection(isDark, primary),
            const SizedBox(height: 16),
          ],
          _statsSection(isDark, primary),
          const SizedBox(height: 16),
          _quickActions(isDark, primary),
          if (_recentDeals.isNotEmpty) ...[
            const SizedBox(height: 16),
            _recentDealsSection(isDark, primary),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _errorBanner(bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: UIConstants.red.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: UIConstants.red.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: UIConstants.red),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                appTr(
                  'Could not refresh data',
                  'ڈیٹا ریفریش نہیں ہوا',
                  'Data refresh nahi hua',
                ),
              ),
            ),
            TextButton(
              onPressed: _loadStats,
              child: Text(appTr('Retry', 'دوبارہ', 'Dobara')),
            ),
          ],
        ),
      ),
    );
  }

  void _openFarmerQr() {
    try {
      HapticFeedback.lightImpact();
    } catch (_) {}
    showFarmerQrSheet(
      context: context,
      farmerPhone: widget.farmerPhone,
      farmerName: widget.farmerName,
      profilePhotoPath: widget.profilePic is File
          ? (widget.profilePic as File).path
          : (widget.profilePic is String ? widget.profilePic as String : null),
      onEditCard: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProfileQrScreen(
              role: ProfileQrRole.farmer,
              phone: widget.farmerPhone,
              name: widget.farmerName,
              profilePic: widget.profilePic,
            ),
          ),
        );
      },
    );
  }

  Widget _profileCard(bool isDark, Color primary, String lang) {
    final greeting = FormatHelper.greeting(lang);
    final completion = (_activeDeals + _pendingDeals) == 0
        ? 0.0
        : _activeDeals / (_activeDeals + _pendingDeals);
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1F2937);
    final subColor = isDark ? Colors.grey[400] : const Color(0xFF6B7280);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(UIConstants.paddingLarge),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(UIConstants.borderRadiusLarge),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
            blurRadius: 10,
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
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: primary, width: 2),
                ),
                child: CircleAvatar(
                  radius: 32,
                  backgroundColor: primary.withValues(alpha: 0.1),
                  backgroundImage: () {
                    final pic = widget.profilePic;
                    if (pic == null) return null;
                    if (pic is File) return FileImage(pic);
                    if (pic is String && pic.isNotEmpty) {
                      if (pic.startsWith('http://') || pic.startsWith('https://')) {
                        return NetworkImage(pic);
                      }
                      return FileImage(File(pic));
                    }
                    return null;
                  }() as ImageProvider<Object>?,
                  child: () {
                    final pic = widget.profilePic;
                    if (pic == null) return Icon(Icons.person_rounded, size: 32, color: primary);
                    if (pic is String && pic.isEmpty) return Icon(Icons.person_rounded, size: 32, color: primary);
                    return null;
                  }(),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      greeting,
                      style: TextStyle(
                        fontSize: 13,
                        color: subColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.farmerName,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                        fontFamily: _fontFamily,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.phone_rounded,
                            size: 13, color: subColor),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            FormatHelper.phone(widget.farmerPhone),
                            style: TextStyle(
                                fontSize: 12, color: subColor),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Material(
                color: primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: _openFarmerQr,
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Icon(Icons.qr_code_2_rounded,
                        color: primary, size: 28),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(Icons.calendar_today_rounded,
                  size: 14, color: subColor),
              const SizedBox(width: 8),
              Text(
                FormatHelper.date(DateTime.now(), lang: lang),
                style: TextStyle(color: textColor, fontSize: 13),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  appTr('Farmer', 'کسان', 'Kisan'),
                  style: TextStyle(
                    fontSize: 11,
                    color: primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          if (_activeDeals + _pendingDeals > 0) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: completion,
                minHeight: 6,
                backgroundColor: isDark ? Colors.grey[800] : Colors.grey[200],
                valueColor: AlwaysStoppedAnimation<Color>(primary),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _pendingSection(bool isDark, Color primary) {
    return DashboardSectionCard(
      isDark: isDark,
      icon: Icons.notifications_active_rounded,
      iconColor: UIConstants.red,
      title: appTr('Needs Attention', 'توجہ درکار', 'Tawajjo darkar'),
      titleFontFamily: _fontFamily,
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: UIConstants.red,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          '$_pendingDeals',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      child: DashboardListRow(
        isDark: isDark,
        icon: Icons.handshake_rounded,
        iconColor: primary,
        title: appTr('Pending deals', 'زیر التواء سودے', 'Zair-e-Iltawa saude'),
        subtitle: appTr(
          '$_pendingDeals waiting for reply',
          '$_pendingDeals جواب کے منتظر',
          '$_pendingDeals jawab ke intezar',
        ),
        subtitleColor: primary,
        onTap: () => _nav(3),
        titleFontFamily: _fontFamily,
      ),
    );
  }

  Widget _statsSection(bool isDark, Color primary) {
    return DashboardSectionCard(
      isDark: isDark,
      icon: Icons.analytics_rounded,
      iconColor: primary,
      title: appTr('Overview', 'جائزہ', 'Jaiza'),
      titleFontFamily: _fontFamily,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: DashboardStatTile(
                    isDark: isDark,
                    icon: Icons.eco_rounded,
                    color: UIConstants.green,
                    value: '$_activeCrops',
                    label: appTr('My crops', 'میری فصلیں', 'Meri fasalen'),
                    labelFontFamily: _fontFamily,
                    onTap: () => _nav(1),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DashboardStatTile(
                    isDark: isDark,
                    icon: Icons.handshake_rounded,
                    color: primary,
                    value: '$_activeDeals',
                    label: appTr('Active deals', 'فعال سودے', 'Faol saude'),
                    labelFontFamily: _fontFamily,
                    onTap: () => _nav(3),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DashboardStatTile(
                    isDark: isDark,
                    icon: Icons.agriculture_rounded,
                    color: UIConstants.blue,
                    value: '$_pendingDeals',
                    label: appTr('Pending', 'زیر التواء', 'Zair-e-Iltawa'),
                    labelFontFamily: _fontFamily,
                    onTap: () => _nav(3),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DashboardStatTile(
                    isDark: isDark,
                    icon: Icons.star_rounded,
                    color: UIConstants.amber,
                    value: '$_totalReviews',
                    label: appTr('Reviews', 'جائزے', 'Jaizay'),
                    labelFontFamily: _fontFamily,
                    onTap: () => _nav(3),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickActions(bool isDark, Color primary) {
    void openScan() {
      try {
        HapticFeedback.lightImpact();
      } catch (_) {}
      openHarvestMateQrScanFlow(context);
    }

    void openQr() => _openFarmerQr();

    final actions = <({IconData icon, Color color, String label, VoidCallback onTap})>[
      (
        icon: Icons.eco_rounded,
        color: UIConstants.green,
        label: appTr('Crop', 'فصل', 'Fasal'),
        onTap: () => _nav(1),
      ),
      (
        icon: Icons.qr_code_scanner_rounded,
        color: UIConstants.blue,
        label: appTr('Scan QR', 'QR سکین', 'QR Scan'),
        onTap: openScan,
      ),
      (
        icon: Icons.qr_code_2_rounded,
        color: UIConstants.primaryOrange,
        label: appTr('My QR', 'میرا QR', 'Mera QR'),
        onTap: openQr,
      ),
      (
        icon: Icons.handshake_rounded,
        color: primary,
        label: appTr('Deals', 'سودے', 'Saude'),
        onTap: () => _nav(3),
      ),
    ];

    return DashboardSectionCard(
      isDark: isDark,
      icon: Icons.flash_on_rounded,
      iconColor: primary,
      title: appTr('Quick Actions', 'فوری اقدامات', 'Fori iqdamat'),
      titleFontFamily: _fontFamily,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < actions.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: DashboardQuickAction(
                    isDark: isDark,
                    icon: actions[i].icon,
                    color: actions[i].color,
                    label: actions[i].label,
                    labelFontFamily: _fontFamily,
                    onTap: actions[i].onTap,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _recentDealsSection(bool isDark, Color primary) {
    return DashboardSectionCard(
      isDark: isDark,
      icon: Icons.history_rounded,
      iconColor: UIConstants.primaryOrange,
      title: appTr('Recent activity', 'حالیہ سرگرمی', 'Haali activity'),
      titleFontFamily: _fontFamily,
      child: Column(
        children: [
          for (final deal in _recentDeals)
            DashboardListRow(
              isDark: isDark,
              icon: Icons.eco_rounded,
              iconColor: primary,
              title: deal['crop'] as String,
              subtitle:
                  '${_statusLabel(deal['status'] as String)} · ${FormatHelper.phone(deal['operator'] as String)}',
              subtitleColor: Colors.grey,
              onTap: () => _nav(3),
              titleFontFamily: _fontFamily,
            ),
        ],
      ),
    );
  }
}
