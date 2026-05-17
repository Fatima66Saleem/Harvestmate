import 'package:flutter/material.dart';

extension StringExtension on String {
  String getDisplayPhone() {
    String cleaned = replaceAll(RegExp(r'[^0-9]'), '');
    if (cleaned.length == 10) return '+92 $cleaned';
    if (cleaned.length == 11 && cleaned.startsWith('0')) return '+92 ${cleaned.substring(1)}';
    if (cleaned.length == 12 && cleaned.startsWith('92')) return '+92 ${cleaned.substring(2)}';
    return '+92 $cleaned';
  }
}