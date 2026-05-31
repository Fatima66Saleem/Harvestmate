import 'package:flutter/material.dart';

import '../utils/contact_picker_helper.dart';
import '../widgets/voice_text_field.dart';

/// Phone row: text field + contacts + optional QR scan.
class PhoneFieldActions extends StatelessWidget {
  final TextEditingController phoneController;
  final Color primaryColor;
  final VoidCallback? onQrScan;
  final Future<void> Function(ContactPickResult result)? onContactPicked;
  final Future<String?> Function(List<int> photoBytes, String prefix) saveContactPhoto;
  final String phoneLabel;
  final String phoneHint;

  const PhoneFieldActions({
    super.key,
    required this.phoneController,
    required this.primaryColor,
    required this.saveContactPhoto,
    required this.phoneLabel,
    this.phoneHint = '3XX XXXXXXX',
    this.onQrScan,
    this.onContactPicked,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: VoiceTextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              textAlign: TextAlign.left,
              decoration: InputDecoration(
                labelText: phoneLabel,
                prefixIcon: const Icon(Icons.phone),
                prefixText: '+92 ',
                prefixStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                hintText: phoneHint,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: primaryColor, width: 2),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _ActionButton(
          color: Colors.blue,
          icon: Icons.contacts,
          onPressed: () async {
            final result = await ContactPickerHelper.pickContact(
              context: context,
              savePhotoBytes: saveContactPhoto,
            );
            if (result != null && onContactPicked != null) {
              await onContactPicked!(result);
            }
          },
        ),
        if (onQrScan != null) ...[
          const SizedBox(width: 8),
          _ActionButton(
            color: primaryColor,
            icon: Icons.qr_code_scanner,
            onPressed: onQrScan ?? () {},
          ),
        ],
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final Color color;
  final IconData icon;
  final VoidCallback onPressed;

  const _ActionButton({
    required this.color,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      width: 56,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
      child: IconButton(onPressed: onPressed, icon: Icon(icon, color: Colors.white, size: 26)),
    );
  }
}
