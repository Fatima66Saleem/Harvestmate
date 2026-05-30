import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';

class ContactPickResult {
  final String name;
  final String phone;
  final String? photoPath;

  const ContactPickResult({
    required this.name,
    required this.phone,
    this.photoPath,
  });
}

class ContactPickerHelper {
  /// Picks a contact from the phone's contact list.
  /// Returns normalized Pakistan mobile (10 digits without 92) for storage.
  static Future<ContactPickResult?> pickContact({
    required BuildContext context,
    required Future<String?> Function(List<int> photoBytes, String prefix) savePhotoBytes,
    String photoPrefix = 'contact',
  }) async {
    final granted = await FlutterContacts.requestPermission(readonly: true);
    if (!granted) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Contacts permission is required'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return null;
    }

    final contact = await FlutterContacts.openExternalPick();
    if (contact == null) return null;

    final name = contact.displayName.trim();
    if (contact.phones.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This contact has no phone number'),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return null;
    }

    final phone = _normalizeStoredPhone(contact.phones.first.number);
    if (phone.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invalid phone number'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return null;
    }

    String? photoPath;
    if (contact.photo != null && contact.photo!.isNotEmpty) {
      photoPath = await savePhotoBytes(contact.photo!, photoPrefix);
    }

    return ContactPickResult(
      name: name.isNotEmpty ? name : phone,
      phone: phone,
      photoPath: photoPath,
    );
  }

  static String _normalizeStoredPhone(String raw) {
    String cleaned = raw.replaceAll(RegExp(r'[^\d]'), '');
    if (cleaned.startsWith('92') && cleaned.length >= 12) {
      cleaned = cleaned.substring(2);
    }
    if (cleaned.startsWith('0')) {
      cleaned = cleaned.substring(1);
    }
    if (cleaned.length > 10) {
      cleaned = cleaned.substring(cleaned.length - 10);
    }
    return cleaned.length >= 10 ? cleaned : '';
  }
}
