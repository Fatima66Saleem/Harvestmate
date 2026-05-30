import '../db/database.dart';
import '../db/database_instance.dart';
import 'package:drift/drift.dart' show Value;

class FarmerBalanceSummary {
  final double totalDue;
  final double totalPaid;
  final double remaining;

  const FarmerBalanceSummary({
    required this.totalDue,
    required this.totalPaid,
    required this.remaining,
  });

  Map<String, double> toMap() => {
        'totalDue': totalDue,
        'totalPaid': totalPaid,
        'remaining': remaining,
      };
}

class FarmerBalanceHelper {
  /// Due = sum of job income; paid = sum of payment records; remaining = due - paid.
  static FarmerBalanceSummary calculate({
    required Iterable<Job> jobs,
    required Iterable<FarmerPayment> payments,
  }) {
    final totalDue = jobs.fold<double>(0, (sum, job) => sum + job.totalIncome);
    final totalPaid = payments.fold<double>(0, (sum, payment) => sum + payment.paidAmount);
    return FarmerBalanceSummary(
      totalDue: totalDue,
      totalPaid: totalPaid,
      remaining: totalDue - totalPaid,
    );
  }

  static FarmerBalanceSummary forFarmer({
    required int farmerId,
    required List<Job> allJobs,
    required List<FarmerPayment> allPayments,
  }) {
    return calculate(
      jobs: allJobs.where((job) => job.farmerId == farmerId),
      payments: allPayments.where((payment) => payment.farmerId == farmerId),
    );
  }

  /// Aligns stored farmer ledger with jobs + payment records.
  static Future<void> syncOperatorLedger(String userPhone) async {
    final farmers = await appDatabase.getAllFarmers(userPhone);
    if (farmers.isEmpty) return;

    final jobs = await appDatabase.getAllJobs(userPhone);
    final payments = await appDatabase.getAllFarmerPayments(userPhone);

    for (final farmer in farmers) {
      final summary = forFarmer(
        farmerId: farmer.id,
        allJobs: jobs,
        allPayments: payments,
      );
      final debitDiff = (farmer.totalDebit - summary.totalDue).abs();
      final creditDiff = (farmer.totalCredit - summary.totalPaid).abs();
      if (debitDiff > 0.01 || creditDiff > 0.01) {
        await appDatabase.updateFarmer(
          FarmersCompanion(
            id: Value(farmer.id),
            userPhone: Value(farmer.userPhone),
            name: Value(farmer.name),
            phone: Value(farmer.phone),
            address: Value(farmer.address),
            cnic: Value(farmer.cnic),
            totalDebit: Value(summary.totalDue),
            totalCredit: Value(summary.totalPaid),
          ),
        );
      }
    }
  }
}
