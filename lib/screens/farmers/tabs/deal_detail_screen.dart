import 'package:flutter/material.dart';
import '../../../widgets/language_menu_button.dart';

// ============================================================
// UTILITY EXTENSIONS
// ============================================================

extension StringExtension on String {
  String formatPhoneNumber() {
    String cleaned = replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.length == 10) {
      return cleaned;
    }
    if (cleaned.length == 11 && cleaned.startsWith('0')) {
      return cleaned.substring(1);
    }
    if (cleaned.length == 12 && cleaned.startsWith('92')) {
      return cleaned.substring(2);
    }
    return cleaned;
  }

  String getDisplayPhone() {
    return '+92 ${formatPhoneNumber()}';
  }
}

// ============================================================
// FARMER HOME SCREEN (MAIN CONTAINER)
// ============================================================

class DealDetailScreen extends StatelessWidget {
  final dynamic deal;
  final bool isUrdu;
  final bool isRoman;

  const DealDetailScreen({
    super.key,
    required this.deal,
    required this.isUrdu,
    required this.isRoman,
  });

  String _t(String en, String ur, String roman) {
    if (isUrdu) return ur;
    if (isRoman) return roman;
    return en;
  }

  TextStyle _ts({
    double size = 14,
    FontWeight weight = FontWeight.normal,
    Color? color,
  }) =>
      TextStyle(
        fontSize: size,
        fontWeight: weight,
        color: color,
        fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
        height: isUrdu ? 1.8 : 1.4,
      );

  Color get _statusColor {
    final s = (deal.status as String?) ?? '';
    if (s == 'accepted') return const Color(0xFF2D7A45);
    if (s == 'rejected') return const Color(0xFFCB3333);
    return const Color(0xFFD4870F);
  }

  String _statusText() {
    final s = (deal.status as String?) ?? '';
    if (s == 'accepted') return _t('Accepted', 'منظور', 'Manzoor');
    if (s == 'rejected') return _t('Rejected', 'مسترد', 'Mustard');
    return _t('Pending', 'زیر التواء', 'Zaer Iltawa');
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF2A2A2D) : Colors.white;
    const orange = Color(0xFFE87722);

    return Directionality(
      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor:
        isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF6F3EE),
        appBar: AppBar(
          actions: const [LanguageMenuButton()],
          backgroundColor: orange,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Text(
            _t('Deal Details', 'سودے کی تفصیل', 'Saude ki Tafseel'),
            style: _ts(size: 17, weight: FontWeight.w700, color: Colors.white),
          ),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                decoration: BoxDecoration(
                  color: _statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _statusColor.withValues(alpha: 0.3)),
                ),
                child: Column(
                  children: [
                    Icon(
                      deal.status == 'accepted'
                          ? Icons.check_circle_rounded
                          : deal.status == 'rejected'
                          ? Icons.cancel_rounded
                          : Icons.hourglass_top_rounded,
                      color: _statusColor,
                      size: 36,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _statusText(),
                      style: _ts(size: 18, weight: FontWeight.w700, color: _statusColor),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _infoRow(
                      Icons.phone_rounded,
                      _t('Operator', 'آپریٹر', 'Operator'),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          (deal.operatorPhone as String).getDisplayPhone(),
                          textDirection: TextDirection.ltr,
                          style: _ts(
                            size: 14,
                            weight: FontWeight.w600,
                            color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                          ),
                        ),
                      ),
                      isDark,
                    ),
                    _divider(isDark),
                    _infoRow(
                      Icons.calendar_today_rounded,
                      _t('Date', 'تاریخ', 'Tarikh'),
                      Text(
                        _formatDateTime(deal.createdAt as DateTime),
                        style: _ts(
                          size: 14,
                          weight: FontWeight.w500,
                          color: isDark ? Colors.white70 : Colors.grey[700]!,
                        ),
                      ),
                      isDark,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, Widget valueWidget, bool isDark) {
    const orange = Color(0xFFE87722);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: orange.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: orange),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment:
              isUrdu ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[500],
                    fontFamily: isUrdu ? 'NotoNastaliqUrdu' : null,
                  ),
                ),
                const SizedBox(height: 2),
                valueWidget,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider(bool isDark) => Divider(
    height: 1,
    thickness: 0.5,
    color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.07),
  );
}


