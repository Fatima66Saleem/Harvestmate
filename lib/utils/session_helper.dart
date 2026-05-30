import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../main.dart';
import '../screens/login/role_selection_screen.dart';

class SessionHelper {
  /// Clears login session but keeps language/theme/profile preferences.
  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('phone');
    await prefs.remove('role');
    await prefs.remove('name');
    await prefs.remove('address');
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
}
