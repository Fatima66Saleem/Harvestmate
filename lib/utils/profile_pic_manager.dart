import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';

class ProfilePicManager {
  static Future<File?> getProfilePic(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    final picPath = prefs.getString('profile_pic_$phone');
    if (picPath != null && File(picPath).existsSync()) {
      return File(picPath);
    }
    return null;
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