import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';

import '../db/database.dart';
import '../db/database_instance.dart';
import 'data_sync_notifier.dart';
import 'harvestmate_qr.dart';
import 'phone_normalize.dart';
import 'l10n_helper.dart';

/// Adds scanned farmer/worker profiles to the operator's local records.
class OperatorQrActions {
  static Future<bool> addFarmerFromPayload({
    required String operatorPhone,
    required HarvestMateQrPayload payload,
  }) async {
    if (payload.role != ProfileQrRole.farmer) return false;

    final phone = normalizePhone(payload.phone);
    final farmers = await appDatabase.getAllFarmers(operatorPhone);
    for (final f in farmers) {
      if (normalizePhone(f.phone) == phone) return false;
    }

    final address = payload.address.isNotEmpty
        ? payload.address
        : payload.location;

    await appDatabase.insertFarmer(
      FarmersCompanion(
        userPhone: Value(operatorPhone),
        name: Value(payload.name.isNotEmpty ? payload.name : 'Farmer'),
        phone: Value(phone),
        whatsapp: Value(
          payload.whatsapp.isNotEmpty ? normalizePhone(payload.whatsapp) : phone,
        ),
        address: Value(address),
      ),
    );
    return true;
  }

  static Future<bool> addWorkerFromPayload({
    required String operatorPhone,
    required HarvestMateQrPayload payload,
  }) async {
    if (payload.role != ProfileQrRole.worker) return false;

    if (payload.operatorPhone.isNotEmpty &&
        !phonesMatch(payload.operatorPhone, operatorPhone)) {
      return false;
    }

    final phone = normalizePhone(payload.phone);
    final workers = await appDatabase.getAllWorkers(operatorPhone);
    for (final w in workers) {
      if (normalizePhone(w.phone) == phone) return false;
    }

    final now = DateTime.now();
    final role = payload.headline.isNotEmpty ? payload.headline : 'helper';

    await appDatabase.insertWorker(
      WorkersCompanion(
        userPhone: Value(operatorPhone),
        name: Value(payload.name.isNotEmpty ? payload.name : 'Worker'),
        phone: Value(phone),
        whatsapp: Value(
          payload.whatsapp.isNotEmpty ? normalizePhone(payload.whatsapp) : phone,
        ),
        address: Value(payload.address),
        role: Value(role),
        seasonStart: Value(now),
        seasonEnd: Value(now.add(const Duration(days: 90))),
      ),
    );
    return true;
  }

  static Future<void> handleAddAction(
    BuildContext context, {
    required String operatorPhone,
    required HarvestMateQrPayload payload,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final added = payload.role == ProfileQrRole.farmer
        ? await addFarmerFromPayload(
            operatorPhone: operatorPhone,
            payload: payload,
          )
        : payload.role == ProfileQrRole.worker
            ? await addWorkerFromPayload(
                operatorPhone: operatorPhone,
                payload: payload,
              )
            : false;

    if (!context.mounted) return;
    Navigator.pop(context);

    if (added) {
      dataSyncNotifier.notifyDataChanged(screenName: 'OperatorQrScan');
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            payload.role == ProfileQrRole.farmer
                ? appTr('Farmer added', 'کسان شامل', 'Kisan shamil')
                : appTr('Worker added', 'مزدور شامل', 'Mazdoor shamil'),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            appTr(
              'Already saved or unsupported QR',
              'پہلے سے محفوظ یا غیر معاون QR',
              'Pehle se save ya unsupported QR',
            ),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}
