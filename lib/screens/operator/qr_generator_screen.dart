import 'dart:io';

import 'package:flutter/material.dart';

import '../shared/profile_qr_screen.dart';
import '../../utils/harvestmate_qr.dart';

/// Operator business QR — delegates to [ProfileQrScreen].
class QRGeneratorScreen extends StatelessWidget {
  final String operatorPhone;
  final String operatorName;
  final File? profilePic;

  const QRGeneratorScreen({
    super.key,
    required this.operatorPhone,
    required this.operatorName,
    this.profilePic,
  });

  @override
  Widget build(BuildContext context) {
    return ProfileQrScreen(
      role: ProfileQrRole.operator,
      phone: operatorPhone,
      name: operatorName,
      profilePic: profilePic,
    );
  }
}
