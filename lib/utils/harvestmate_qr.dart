import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'phone_normalize.dart';

export 'phone_normalize.dart' show normalizePhone, phonesMatch, formatPhoneDisplay;

/// Role embedded in HarvestMate profile QR codes.
enum ProfileQrRole { operator, farmer, worker }

/// Serializable crop line for farmer QR cards.
class QrCropEntry {
  final String type;
  final double acres;
  final String location;
  final double readyPercent;

  const QrCropEntry({
    required this.type,
    this.acres = 0,
    this.location = '',
    this.readyPercent = 0,
  });

  Map<String, dynamic> toJson() => {
        'type': type,
        'acres': acres,
        'location': location,
        'ready': readyPercent,
      };

  factory QrCropEntry.fromJson(Map<String, dynamic> json) => QrCropEntry(
        type: json['type']?.toString() ?? '',
        acres: (json['acres'] as num?)?.toDouble() ?? 0,
        location: json['location']?.toString() ?? '',
        readyPercent: (json['ready'] as num?)?.toDouble() ?? 0,
      );
}

/// Payload stored inside scannable QR codes.
class HarvestMateQrPayload {
  static const int currentVersion = 1;

  final ProfileQrRole role;
  final String name;
  final String phone;
  final String headline;
  final String location;
  final String address;
  final String about;
  final String experience;
  final List<String> services;
  final List<QrCropEntry> crops;
  final String whatsapp;
  final String operatorPhone;
  final int updatedAt;

  const HarvestMateQrPayload({
    required this.role,
    required this.name,
    required this.phone,
    this.headline = '',
    this.location = '',
    this.address = '',
    this.about = '',
    this.experience = '',
    this.services = const [],
    this.crops = const [],
    this.whatsapp = '',
    this.operatorPhone = '',
    this.updatedAt = 0,
  });

  /// Build a scannable card for a registered worker.
  factory HarvestMateQrPayload.forWorker({
    required String name,
    required String phone,
    required String roleLabel,
    required String operatorPhone,
    String address = '',
    String? whatsapp,
  }) {
    return HarvestMateQrPayload(
      role: ProfileQrRole.worker,
      name: name,
      phone: normalizePhone(phone),
      headline: roleLabel,
      address: address,
      whatsapp: normalizePhone(whatsapp ?? phone),
      operatorPhone: normalizePhone(operatorPhone),
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
  }

  String get contactPhone =>
      whatsapp.isNotEmpty ? whatsapp : phone;

  Map<String, dynamic> toJson() => {
        'v': currentVersion,
        'role': role.name,
        'name': name,
        'phone': phone,
        'headline': headline,
        'location': location,
        'address': address,
        'about': about,
        'experience': experience,
        'services': services,
        'crops': crops.map((c) => c.toJson()).toList(),
        if (whatsapp.isNotEmpty) 'whatsapp': whatsapp,
        if (operatorPhone.isNotEmpty) 'operatorPhone': operatorPhone,
        'ts': updatedAt,
      };

  factory HarvestMateQrPayload.fromJson(Map<String, dynamic> json) {
    final roleRaw = json['role']?.toString() ?? 'operator';
    final role = ProfileQrRole.values.firstWhere(
      (r) => r.name == roleRaw,
      orElse: () => ProfileQrRole.operator,
    );
    final cropList = (json['crops'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((e) => QrCropEntry.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final serviceList = (json['services'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .where((s) => s.isNotEmpty)
        .toList();

    return HarvestMateQrPayload(
      role: role,
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      headline: json['headline']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      about: json['about']?.toString() ?? '',
      experience: json['experience']?.toString() ?? '',
      services: serviceList,
      crops: cropList,
      whatsapp: json['whatsapp']?.toString() ?? '',
      operatorPhone: json['operatorPhone']?.toString() ?? '',
      updatedAt: json['ts'] as int? ?? 0,
    );
  }

  String encode() {
    final jsonStr = jsonEncode(toJson());
    return 'hmqr:${base64Url.encode(utf8.encode(jsonStr))}';
  }

  static HarvestMateQrPayload? tryDecode(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    try {
      String jsonStr;
      if (trimmed.startsWith('hmqr:')) {
        jsonStr = utf8.decode(base64Url.decode(trimmed.substring(5)));
      } else if (trimmed.startsWith('{')) {
        jsonStr = trimmed;
      } else {
        return null;
      }
      final decoded = jsonDecode(jsonStr);
      if (decoded is! Map) return null;
      final map = Map<String, dynamic>.from(decoded);
      if (!map.containsKey('role') || !map.containsKey('phone')) return null;
      final payload = HarvestMateQrPayload.fromJson(map);
      if (!payload.isValid) return null;
      return payload;
    } catch (_) {
      return null;
    }
  }

  /// Minimum fields for a trustworthy HarvestMate profile card.
  bool get isValid =>
      name.trim().length >= 2 && normalizePhone(phone).length >= 10;

  HarvestMateQrPayload copyWith({
    String? name,
    String? phone,
    String? headline,
    String? location,
    String? address,
    String? about,
    String? experience,
    List<String>? services,
    List<QrCropEntry>? crops,
    int? updatedAt,
  }) {
    return HarvestMateQrPayload(
      role: role,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      headline: headline ?? this.headline,
      location: location ?? this.location,
      address: address ?? this.address,
      about: about ?? this.about,
      experience: experience ?? this.experience,
      services: services ?? this.services,
      crops: crops ?? this.crops,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Draft form saved locally so users don't lose progress.
class QrProfileDraft {
  final String headline;
  final String displayName;
  final String location;
  final String address;
  final String about;
  final String experience;
  final List<String> services;
  final List<int> selectedCropIds;

  const QrProfileDraft({
    this.headline = '',
    this.displayName = '',
    this.location = '',
    this.address = '',
    this.about = '',
    this.experience = '',
    this.services = const [],
    this.selectedCropIds = const [],
  });

  Map<String, dynamic> toJson() => {
        'headline': headline,
        'displayName': displayName,
        'location': location,
        'address': address,
        'about': about,
        'experience': experience,
        'services': services,
        'selectedCropIds': selectedCropIds,
      };

  factory QrProfileDraft.fromJson(Map<String, dynamic> json) => QrProfileDraft(
        headline: json['headline']?.toString() ?? '',
        displayName: json['displayName']?.toString() ?? '',
        location: json['location']?.toString() ?? '',
        address: json['address']?.toString() ?? '',
        about: json['about']?.toString() ?? '',
        experience: json['experience']?.toString() ?? '',
        services: (json['services'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
        selectedCropIds: (json['selectedCropIds'] as List<dynamic>? ?? [])
            .map((e) => (e as num).toInt())
            .toList(),
      );

  QrProfileDraft copyWith({
    String? headline,
    String? displayName,
    String? location,
    String? address,
    String? about,
    String? experience,
    List<String>? services,
    List<int>? selectedCropIds,
  }) {
    return QrProfileDraft(
      headline: headline ?? this.headline,
      displayName: displayName ?? this.displayName,
      location: location ?? this.location,
      address: address ?? this.address,
      about: about ?? this.about,
      experience: experience ?? this.experience,
      services: services ?? this.services,
      selectedCropIds: selectedCropIds ?? this.selectedCropIds,
    );
  }
}

class QrProfileStorage {
  static String _key(ProfileQrRole role, String phone) =>
      'hm_qr_draft_${role.name}_$phone';

  static Future<QrProfileDraft?> loadDraft(
    ProfileQrRole role,
    String phone,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(role, phone));
    if (raw == null || raw.isEmpty) return null;
    try {
      return QrProfileDraft.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveDraft(
    ProfileQrRole role,
    String phone,
    QrProfileDraft draft,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(role, phone), jsonEncode(draft.toJson()));
  }

  static Future<void> clearDraft(ProfileQrRole role, String phone) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(role, phone));
  }
}

/// Operator service catalogue for QR cards.
class OperatorQrServices {
  static const List<Map<String, dynamic>> all = [
    {'key': 'wheat', 'en': 'Wheat Harvesting', 'ur': 'گندم کی کٹائی', 'roman': 'Gandum Ki Katai', 'emoji': '🌾', 'color': 0xFFD4A017},
    {'key': 'rice', 'en': 'Rice Harvesting', 'ur': 'چاول کی کٹائی', 'roman': 'Chawal Ki Katai', 'emoji': '🍚', 'color': 0xFF8FBC8F},
    {'key': 'cotton', 'en': 'Cotton Harvesting', 'ur': 'کپاس کی کٹائی', 'roman': 'Kapas Ki Katai', 'emoji': '🌿', 'color': 0xFF795548},
    {'key': 'corn', 'en': 'Corn Harvesting', 'ur': 'مکئی کی کٹائی', 'roman': 'Makai Ki Katai', 'emoji': '🌽', 'color': 0xFFFFD700},
    {'key': 'tractor', 'en': 'Tractor Service', 'ur': 'ٹریکٹر سروس', 'roman': 'Tractor Service', 'emoji': '🚜', 'color': 0xFF8B4513},
    {'key': 'plowing', 'en': 'Plowing Service', 'ur': 'ہل چلانے کی سروس', 'roman': 'Hal Chalaney Ki Service', 'emoji': '💧', 'color': 0xFFA0522D},
    {'key': 'transport', 'en': 'Transport Service', 'ur': 'ٹرانسپورٹ سروس', 'roman': 'Transport Service', 'emoji': '📦', 'color': 0xFF4682B4},
    {'key': 'repair', 'en': 'Machine Repair', 'ur': 'مشین مرمت', 'roman': 'Machine Marammat', 'emoji': '🛠️', 'color': 0xFF708090},
    {'key': 'spray', 'en': 'Spraying Service', 'ur': 'اسپرے سروس', 'roman': 'Spray Service', 'emoji': '💦', 'color': 0xFF00BFFF},
    {'key': 'seeding', 'en': 'Seed Planting', 'ur': 'بیج بونے کی سروس', 'roman': 'Beej Bone Ki Service', 'emoji': '🌱', 'color': 0xFF32CD32},
  ];

  static String label(String key, String lang) {
    final item = all.firstWhere((s) => s['key'] == key, orElse: () => all.first);
    if (lang == 'ur') return item['ur'] as String;
    if (lang == 'roman') return item['roman'] as String;
    return item['en'] as String;
  }
}

// normalizePhone / displayPhone live in phone_normalize.dart
String displayPhone(String phone) => formatPhoneDisplay(phone);

/// Colors and icons per QR role.
class QrRoleTheme {
  final Color primary;
  final Color accent;
  final IconData icon;

  const QrRoleTheme({
    required this.primary,
    required this.accent,
    required this.icon,
  });

  static QrRoleTheme forRole(ProfileQrRole role) {
    switch (role) {
      case ProfileQrRole.farmer:
        return const QrRoleTheme(
          primary: Color(0xFFF57C00),
          accent: Color(0xFFE87722),
          icon: Icons.agriculture,
        );
      case ProfileQrRole.worker:
        return const QrRoleTheme(
          primary: Color(0xFF7B1FA2),
          accent: Color(0xFF9C27B0),
          icon: Icons.badge_rounded,
        );
      case ProfileQrRole.operator:
        return const QrRoleTheme(
          primary: Color(0xFF2E7D32),
          accent: Color(0xFFE87722),
          icon: Icons.engineering,
        );
    }
  }
}
