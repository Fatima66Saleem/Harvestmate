import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class WhatsAppHelper {
  static bool isWhatsAppLink(String input) {
    final lower = input.toLowerCase().trim();
    return lower.contains('wa.me') ||
        lower.contains('whatsapp.com') ||
        lower.startsWith('whatsapp://');
  }

  static String normalizePakistanPhone(String input) {
    bool isInternational = input.trim().startsWith('+') && !input.trim().startsWith('+92');
    String cleanNumber = input.replaceAll(RegExp(r'[^\d]'), '');
    if (cleanNumber.isEmpty) return '';
    
    if (isInternational) {
      return cleanNumber; // Return full digits with its own country code
    }

    if (cleanNumber.startsWith('0')) cleanNumber = cleanNumber.substring(1);
    if (!cleanNumber.startsWith('92')) cleanNumber = '92$cleanNumber';
    return cleanNumber;
  }

  /// Builds https://wa.me/... URL from link, full URL, or phone number.
  static String? resolveWaMeUrl(String link) {
    final trimmed = link.trim();
    if (trimmed.isEmpty) return null;

    if (isWhatsAppLink(trimmed)) {
      var url = trimmed;
      if (url.startsWith('whatsapp://')) {
        final phone = normalizePakistanPhone(url);
        return phone.isEmpty ? null : 'https://wa.me/$phone';
      }
      if (!url.startsWith('http')) {
        url = 'https://$url';
      }
      return url;
    }

    if (RegExp(r'^[\d\s\+\(\)\-]+$').hasMatch(trimmed)) {
      final phone = normalizePakistanPhone(trimmed);
      if (phone.length < 12) return null;
      return 'https://wa.me/$phone';
    }

    final match = RegExp(r'\d{10,}').firstMatch(trimmed);
    if (match != null) {
      final phone = normalizePakistanPhone(match.group(0)!);
      if (phone.length < 12) return null;
      return 'https://wa.me/$phone';
    }

    return null;
  }

  static Future<bool> _tryLaunch(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static Future<void> openWhatsApp(
    String link, {
    required BuildContext context,
    String? successMessage,
    String? errorMessage,
  }) async {
    if (link.trim().isEmpty) {
      _showSnackBar(context, 'No link provided', Colors.red);
      return;
    }

    final waUrl = resolveWaMeUrl(link);
    if (waUrl == null) {
      _showSnackBar(context, errorMessage ?? 'Invalid WhatsApp link or number', Colors.red);
      return;
    }

    final httpsUri = Uri.parse(waUrl);
    if (await _tryLaunch(httpsUri)) {
      if (!context.mounted) return;
      _showSnackBar(context, successMessage ?? 'Opening WhatsApp...', Colors.green);
      return;
    }

    final phone = normalizePakistanPhone(waUrl);
    if (phone.isNotEmpty) {
      final waScheme = Uri.parse('whatsapp://send?phone=$phone');
      if (await _tryLaunch(waScheme)) {
        if (!context.mounted) return;
        _showSnackBar(context, successMessage ?? 'Opening WhatsApp...', Colors.green);
        return;
      }
    }

    if (!context.mounted) return;
    _showSnackBar(context, errorMessage ?? 'Cannot open WhatsApp', Colors.red);
  }

  static Future<void> openWhatsAppForPhone(
    String phoneNumber, {
    required BuildContext context,
    String? successMessage,
    String? errorMessage,
  }) async {
    if (phoneNumber.trim().isEmpty) {
      _showSnackBar(context, 'No number available', Colors.red);
      return;
    }
    await openWhatsApp(
      phoneNumber,
      context: context,
      successMessage: successMessage,
      errorMessage: errorMessage,
    );
  }

  static void _showSnackBar(BuildContext context, String message, Color color) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
