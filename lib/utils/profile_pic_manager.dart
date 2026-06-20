import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';

class ProfilePicManager {
  /// Canonical key: 'farmer_profile_pic_3001234567'
  static String _roleKey(String role, String phone) => '${role}_profile_pic_$phone';

  /// Legacy keys that older code may have written to.
  static List<String> _legacyKeys(String phone) => [
    'profile_pic_$phone',
    'profile_pic',
  ];

  /// Load profile pic for a given role + phone.
  /// Checks canonical key first, then falls back to legacy keys.
  /// Load profile pic path for a given role + phone.
  /// Can return either a local file path or a remote URL string.
  static Future<String?> loadPathForRole(String role, String phone) async {
    if (phone.isEmpty) return null;
    final prefs = await SharedPreferences.getInstance();
    final candidates = [
      prefs.getString(_roleKey(role, phone)),
      ...(_legacyKeys(phone).map((k) => prefs.getString(k))),
    ];
    for (final path in candidates) {
      if (path != null && path.isNotEmpty) {
        if (path.startsWith('http://') || path.startsWith('https://') || File(path).existsSync()) {
          return path;
        }
      }
    }
    return null;
  }

  /// Load profile pic for a given role + phone as a File.
  /// Only returns File if path is a local file and exists.
  static Future<File?> loadForRole(String role, String phone) async {
    final path = await loadPathForRole(role, phone);
    if (path != null && !path.startsWith('http://') && !path.startsWith('https://')) {
      return File(path);
    }
    return null;
  }

  /// Load operator profile pic (convenience).
  static Future<File?> getProfilePic(String phone) async {
    return loadForRole('operator', phone);
  }

  /// Load farmer profile pic (convenience).
  static Future<File?> getFarmerProfilePic(String phone) async {
    return loadForRole('farmer', phone);
  }

  /// Save profile pic — writes to canonical key AND legacy key for backward compat.
  static Future<void> saveProfilePic(String phone, String path, {String role = 'farmer'}) async {
    if (phone.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_roleKey(role, phone), path);
    // Also write legacy key so older screens still find it
    await prefs.setString('profile_pic_$phone', path);
  }

  /// Save operator profile pic (convenience).
  static Future<void> saveOperatorProfilePic(String phone, String path) async {
    return saveProfilePic(phone, path, role: 'operator');
  }

  /// Delete profile pic — removes both canonical and legacy keys.
  static Future<void> deleteProfilePic(String phone, {String role = 'farmer'}) async {
    if (phone.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_roleKey(role, phone));
    await prefs.remove('profile_pic_$phone');
  }
}