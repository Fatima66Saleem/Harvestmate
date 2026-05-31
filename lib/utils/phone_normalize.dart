/// Canonical Pakistan phone digits (10 digits, no leading 0 / 92).
String normalizePhone(String phone) {
  var digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.length == 11 && digits.startsWith('0')) {
    digits = digits.substring(1);
  }
  if (digits.length == 12 && digits.startsWith('92')) {
    digits = digits.substring(2);
  }
  return digits;
}

/// Display for UI (e.g. login card).
String formatPhoneDisplay(String phone) {
  final p = normalizePhone(phone);
  if (p.length == 10) return p;
  return phone.trim();
}

/// E.164 for Firebase (+923001234567).
String toE164Pakistan(String phone) {
  final p = normalizePhone(phone);
  if (p.length == 10) return '+92$p';
  final trimmed = phone.trim();
  if (trimmed.startsWith('+')) return trimmed;
  return '+92$p';
}

bool phonesMatch(String a, String b) =>
    normalizePhone(a) == normalizePhone(b) &&
    normalizePhone(a).length >= 10;
