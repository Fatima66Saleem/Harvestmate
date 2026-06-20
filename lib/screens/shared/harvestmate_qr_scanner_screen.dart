import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../utils/harvestmate_qr.dart';
import '../../utils/l10n_helper.dart';
import '../../widgets/worker_qr_sheet.dart';
import '../../widgets/language_menu_button.dart';

/// Scans HarvestMate profile QR codes (operator, farmer, worker).
/// Returns [HarvestMateQrPayload] to the route that opened this screen.
class HarvestMateQrScannerScreen extends StatefulWidget {
  const HarvestMateQrScannerScreen({super.key, this.operatorPhone});

  /// When set, scanned farmer/worker cards show "Add to my list" actions.
  final String? operatorPhone;

  @override
  State<HarvestMateQrScannerScreen> createState() =>
      _HarvestMateQrScannerScreenState();
}

class _HarvestMateQrScannerScreenState extends State<HarvestMateQrScannerScreen> {
  final MobileScannerController _controller = MobileScannerController();
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw == null || raw.isEmpty) continue;

      final payload = HarvestMateQrPayload.tryDecode(raw);
      if (payload == null) continue;

      _handled = true;
      Navigator.pop(context, payload);
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
          actions: const [LanguageMenuButton()],
          foregroundColor: Colors.white,
        title: Text(
          appTr('Scan HarvestMate QR', 'QR سکین', 'QR Scan'),
          style: const TextStyle(color: Colors.white),
        ),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: MobileScanner(
        controller: _controller,
        onDetect: _onDetect,
      ),
    );
  }
}

/// Opens scanner and shows profile sheet when a code is read.
Future<void> openHarvestMateQrScanFlow(
  BuildContext context, {
  String? operatorPhone,
}) async {
  final payload = await Navigator.push<HarvestMateQrPayload>(
    context,
    MaterialPageRoute(
      builder: (_) => HarvestMateQrScannerScreen(operatorPhone: operatorPhone),
    ),
  );
  if (payload != null && context.mounted) {
    showHarvestMateQrProfileSheet(
      context,
      payload,
      operatorPhone: operatorPhone,
    );
  }
}
