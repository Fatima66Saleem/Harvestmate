import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class CallHelper {
  /// Launches the system phone dialer directly with the given phone number.
  static Future<void> makeDirectCall(
    String phoneNumber, {
    required BuildContext context,
    String? successMessage,
    String? errorMessage,
  }) async {
    // Keep digits and '+' if present (e.g. +923001234567)
    final cleanPhone = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
    if (cleanPhone.isEmpty) {
      _showSnackBar(context, 'No phone number provided', Colors.red);
      return;
    }

    final Uri callUri = Uri(
      scheme: 'tel',
      path: cleanPhone,
    );

    try {
      final launched = await launchUrl(callUri);
      if (launched) {
        if (successMessage != null && context.mounted) {
          _showSnackBar(context, successMessage, Colors.green);
        }
      } else {
        if (context.mounted) {
          _showSnackBar(context, errorMessage ?? 'Could not launch phone dialer', Colors.red);
        }
      }
    } catch (e) {
      if (context.mounted) {
        _showSnackBar(context, errorMessage ?? 'Error making call: $e', Colors.red);
      }
    }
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
