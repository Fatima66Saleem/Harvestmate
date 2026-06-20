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

    try {
      final contact = await FlutterContacts.openExternalPick();
      if (contact == null) return null;

      final fullContact = await FlutterContacts.getContact(contact.id) ?? contact;

      final name = fullContact.displayName.trim();
      if (fullContact.phones.isEmpty) {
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

      String phone = '';
      for (final p in fullContact.phones) {
        final normalized = _normalizeStoredPhone(p.number);
        if (normalized.isNotEmpty) {
          phone = normalized;
          break;
        }
      }

      if (phone.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Invalid phone number: ${fullContact.phones.first.number}'),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return null;
      }

      String? photoPath;
      if (fullContact.photo != null && fullContact.photo!.isNotEmpty) {
        photoPath = await savePhotoBytes(fullContact.photo!, photoPrefix);
      }

      return ContactPickResult(
        name: name.isNotEmpty ? name : phone,
        phone: phone,
        photoPath: photoPath,
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error picking contact: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
          ),
        );
      }
      return null;
    }
  }

  static String _normalizeStoredPhone(String raw) {
    String cleaned = raw.replaceAll(RegExp(r'[^\d\+]'), ''); 
    bool isInternational = cleaned.startsWith('+') && !cleaned.startsWith('+92');
    
    cleaned = cleaned.replaceAll('+', ''); 

    if (isInternational) {
      return '+$cleaned'; 
    }

    if (cleaned.startsWith('92')) {
      cleaned = cleaned.substring(2);
    }
    if (cleaned.startsWith('0')) {
      cleaned = cleaned.substring(1);
    }
    
    // Just return whatever digits are left, even if it's less than 10 or more than 10!
    // This allows short landlines, UAN numbers, and weirdly formatted local numbers to be picked.
    return cleaned;
  }
}
