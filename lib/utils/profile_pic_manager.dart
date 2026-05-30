import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';

class ProfilePicManager {
  static String prefsKey(String role, String phone) => '${role}_profile_pic_$phone';

  static Future<File?> loadForRole(String role, String phone) async {
    final prefs = await SharedPreferences.getInstance();
    final candidates = [
      prefs.getString(prefsKey(role, phone)),
      prefs.getString('profile_pic_$phone'),
      prefs.getString('profile_pic'),
    ];
    for (final path in candidates) {
      if (path != null && File(path).existsSync()) {
        return File(path);
      }
    }
    return null;
  }

  static Future<File?> getProfilePic(String phone) async {
    return loadForRole('operator', phone);
  }

  static Future<void> saveProfilePic(String phone, String path) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('profile_pic_$phone', path);
  }

  static Future<void> deleteProfilePic(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('profile_pic_$phone');
  }
}