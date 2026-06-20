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

class CropDetailScreen extends StatelessWidget {
  final dynamic crop;
  final bool isUrdu;
  final bool isRoman;

  const CropDetailScreen({
    super.key,
    required this.crop,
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

  String _getDisplayCrop(String englishCrop) {
    if (isUrdu) {
      switch (englishCrop) {
        case 'Wheat': return 'گندم';
        case 'Rice': return 'چاول';
        case 'Cotton': return 'کپاس';
        case 'Sugarcane': return 'گنا';
        case 'Corn': return 'مکئی';
        case 'Sunflower': return 'سورج مکھی';
        default: return englishCrop;
      }
    } else if (isRoman) {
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

  String _formatDateTime(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF2A2A2D) : Colors.white;
    const green = Color(0xFF2D7A45);
    const orange = Color(0xFFE87722);

    return Directionality(
      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor:
        isDark ? const Color(0xFF1C1C1E) : const Color(0xFFF6F3EE),
        appBar: AppBar(
          actions: const [LanguageMenuButton()],
          backgroundColor: green,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Text(
            _getDisplayCrop(crop.cropType as String),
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
                padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
                decoration: BoxDecoration(
                  color: green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: green.withValues(alpha: 0.25)),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: green.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.grass_rounded, color: green, size: 40),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _getDisplayCrop(crop.cropType as String),
                      style: _ts(size: 22, weight: FontWeight.w800, color: green),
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
                      Icons.square_foot_rounded,
                      _t('Area', 'رقبہ', 'Raqba'),
                      Text(
                        '${(crop.acres as double).toStringAsFixed(1)} ${_t('acres', 'ایکڑ', 'acres')}',
                        style: _ts(
                          size: 14,
                          weight: FontWeight.w600,
                          color: isDark ? Colors.white : const Color(0xFF1A1A1A),
                        ),
                      ),
                      isDark,
                      orange,
                    ),
                    _divider(isDark),
                    _infoRow(
                      Icons.location_on_rounded,
                      _t('Location', 'مقام', 'Maqam'),
                      Text(
                        crop.location as String,
                        style: _ts(
                          size: 14,
                          weight: FontWeight.w500,
                          color: isDark ? Colors.white70 : Colors.grey[700]!,
                        ),
                      ),
                      isDark,
                      orange,
                    ),
                    _divider(isDark),
                    _infoRow(
                      Icons.update_rounded,
                      _t('Last Updated', 'آخری اپ ڈیٹ', 'Aakhri Update'),
                      Text(
                        _formatDateTime(crop.updatedAt as DateTime),
                        style: _ts(
                          size: 14,
                          weight: FontWeight.w500,
                          color: isDark ? Colors.white70 : Colors.grey[700]!,
                        ),
                      ),
                      isDark,
                      orange,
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

  Widget _infoRow(
      IconData icon, String label, Widget valueWidget, bool isDark, Color accent) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: accent),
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


