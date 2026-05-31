import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../main.dart';
import '../screens/login/role_selection_screen.dart';
import '../services/firebase_auth_service.dart';
import '../widgets/confirm_dialog.dart';
import 'phone_session.dart';

class SessionHelper {
  /// Clears login session but keeps language/theme/profile preferences.
  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await PhoneSession.clearPhoneKeys();
    await prefs.remove('role');
    await prefs.remove('name');
    await prefs.remove('address');
    await prefs.remove('firebase_uid');
    await FirebaseAuthService.signOut();
    updateUserRole('');
  }

  static void goToRoleSelection(BuildContext context) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
      (_) => false,
    );
  }

  static Future<void> logout(BuildContext context) async {
    await clearSession();
    if (context.mounted) {
      goToRoleSelection(context);
    }
  }

  /// Shows a shared confirm dialog, then logs out if confirmed.
  static Future<void> confirmLogout(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Logout',
    String cancelLabel = 'Cancel',
  }) async {
    final ok = await showAppConfirmDialog(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      isDestructive: true,
    );
    if (ok == true && context.mounted) {
      await logout(context);
    }
  }
}
