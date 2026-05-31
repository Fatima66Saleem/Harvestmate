import 'package:drift/drift.dart' show Value;

import '../db/database.dart';
import '../db/database_instance.dart';

class WorkerBalanceHelper {
  /// Aligns each worker's `seasonalWagePaid` with payment records.
  static Future<void> syncOperatorLedger(String userPhone) async {
    final workers = await appDatabase.getAllWorkers(userPhone);
    if (workers.isEmpty) return;

    for (final worker in workers) {
      final totalPaid = await appDatabase.getTotalPaidToWorker(worker.id);
      if ((worker.seasonalWagePaid - totalPaid).abs() <= 0.01) continue;

      await appDatabase.updateWorker(
        WorkersCompanion(
          id: Value(worker.id),
          userPhone: Value(worker.userPhone),
          name: Value(worker.name),
          phone: Value(worker.phone),
          whatsapp: Value(worker.whatsapp),
          address: Value(worker.address),
          cnic: Value(worker.cnic),
          role: Value(worker.role),
          seasonalWageTotal: Value(worker.seasonalWageTotal),
          seasonalWagePaid: Value(totalPaid),
          seasonStart: Value(worker.seasonStart),
          seasonEnd: Value(worker.seasonEnd),
          photoPath: Value(worker.photoPath),
        ),
      );
    }
  }

  static Future<void> syncWorker(int workerId) async {
    final worker = await appDatabase.getWorkerById(workerId);
    if (worker == null) return;

    final totalPaid = await appDatabase.getTotalPaidToWorker(workerId);
    if ((worker.seasonalWagePaid - totalPaid).abs() <= 0.01) return;

    await appDatabase.updateWorker(
      WorkersCompanion(
        id: Value(worker.id),
        userPhone: Value(worker.userPhone),
        name: Value(worker.name),
        phone: Value(worker.phone),
        whatsapp: Value(worker.whatsapp),
        address: Value(worker.address),
        cnic: Value(worker.cnic),
        role: Value(worker.role),
        seasonalWageTotal: Value(worker.seasonalWageTotal),
        seasonalWagePaid: Value(totalPaid),
        seasonStart: Value(worker.seasonStart),
        seasonEnd: Value(worker.seasonEnd),
        photoPath: Value(worker.photoPath),
      ),
    );
  }
}
