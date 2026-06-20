class FormatHelper {
  /// Compact amount: K / L / Cr (e.g. 1.5L = 1.5 lakh)
  static String money(double v) {
    if (v == 0) return '0';
    final abs = v.abs();
    final sign = v < 0 ? '-' : '';
    if (abs >= 10000000) return '$sign${(abs / 10000000).toStringAsFixed(1)}Cr';
    if (abs >= 100000) return '$sign${(abs / 100000).toStringAsFixed(1)}L';
    if (abs >= 1000) return '$sign${(abs / 1000).toStringAsFixed(1)}K';
    return '$sign${abs.toStringAsFixed(0)}';
  }

  static String rupees(double v) {
    final formatted = money(v);
    if (formatted.startsWith('-')) {
      return '-Rs ${formatted.substring(1)}';
    }
    return 'Rs $formatted';
  }

  /// Exact amount with commas: Rs 1,633,150
  static String formatCurrency(double v) {
    final abs = v.abs();
    final sign = v < 0 ? '-' : '';
    final str = abs.toStringAsFixed(0);
    // Add commas
    final formatted = str.replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (Match m) => '${m[1]},');
    return '$sign' 'Rs $formatted';
  }

  static String date(DateTime d, {String lang = 'en'}) {
    if (lang == 'ur') {
      const months = [
        'جنوری', 'فروری', 'مارچ', 'اپریل', 'مئی', 'جون',
        'جولائی', 'اگست', 'ستمبر', 'اکتوبر', 'نومبر', 'دسمبر',
      ];
      return '${d.day} ${months[d.month - 1]} ${d.year}';
    }
    if (lang == 'roman') {
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      return '${d.day} ${months[d.month - 1]} ${d.year}';
    }
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  static String greeting(String lang) {
    final hour = DateTime.now().hour;
    if (lang == 'ur') {
      if (hour < 12) return 'صبح بخیر';
      if (hour < 17) return 'دوپہر بخیر';
      return 'شام بخیر';
    }
    if (lang == 'roman') {
      if (hour < 12) return 'Subh Bakhair';
      if (hour < 17) return 'Dopahar Bakhair';
      return 'Shaam Bakhair';
    }
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  static String phone(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return raw;
    if (digits.startsWith('92') && digits.length >= 12) {
      return '+92 ${digits.substring(2, 5)} ${digits.substring(5)}';
    }
    if (digits.length == 11 && digits.startsWith('0')) {
      return '+92 ${digits.substring(1, 4)} ${digits.substring(4)}';
    }
    if (digits.length == 10) {
      return '+92 ${digits.substring(0, 3)} ${digits.substring(3)}';
    }
    return raw;
  }
}
