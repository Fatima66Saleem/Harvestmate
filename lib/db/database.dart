import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'database.g.dart';

// ─── TABLES ───────────────────────────────────────────────────────────────────

class Farmers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get userPhone => text()();
  TextColumn get name => text()();
  TextColumn get phone => text()();
  TextColumn get address => text().withDefault(const Constant(''))();
  TextColumn get cnic => text().withDefault(const Constant(''))();
  RealColumn get totalCredit => real().withDefault(const Constant(0.0))();
  RealColumn get totalDebit => real().withDefault(const Constant(0.0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Workers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get userPhone => text()();
  TextColumn get name => text()();
  TextColumn get phone => text()();
  TextColumn get address => text().withDefault(const Constant(''))();
  TextColumn get cnic => text().withDefault(const Constant(''))();
  TextColumn get role => text().withDefault(const Constant('helper'))();
  TextColumn get photoPath => text().nullable()();
  RealColumn get wagePerDay => real().withDefault(const Constant(0.0))();
  RealColumn get totalPaid => real().withDefault(const Constant(0.0))();
  RealColumn get totalPending => real().withDefault(const Constant(0.0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Jobs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get userPhone => text()();
  IntColumn get farmerId => integer().references(Farmers, #id, onDelete: KeyAction.cascade)();
  TextColumn get cropType => text()();
  RealColumn get acres => real()();
  RealColumn get ratePerAcre => real().withDefault(const Constant(0.0))();
  RealColumn get totalIncome => real().withDefault(const Constant(0.0))();
  RealColumn get farmerPaid => real().withDefault(const Constant(0.0))();
  RealColumn get farmerRemaining => real().withDefault(const Constant(0.0))();
  RealColumn get fuelLiters => real().withDefault(const Constant(0.0))();
  RealColumn get fuelPricePerLiter => real().withDefault(const Constant(0.0))();
  RealColumn get fuelCost => real().withDefault(const Constant(0.0))();
  RealColumn get workerWages => real().withDefault(const Constant(0.0))();
  RealColumn get partsCost => real().withDefault(const Constant(0.0))();
  RealColumn get otherExpenses => real().withDefault(const Constant(0.0))();
  RealColumn get totalExpense => real().withDefault(const Constant(0.0))();
  RealColumn get netProfit => real().withDefault(const Constant(0.0))();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  TextColumn get photoPath => text().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get jobDate => dateTime().withDefault(currentDateAndTime)();
}

class JobWorkers extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get jobId => integer().references(Jobs, #id, onDelete: KeyAction.cascade)();
  IntColumn get workerId => integer().references(Workers, #id, onDelete: KeyAction.cascade)();
  IntColumn get daysWorked => integer().withDefault(const Constant(0))();
  RealColumn get wagesAmount => real().withDefault(const Constant(0.0))();
  BoolColumn get isPaid => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class MachineParts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get userPhone => text()();
  IntColumn get jobId => integer().nullable().references(Jobs, #id, onDelete: KeyAction.setNull)();
  TextColumn get partName => text()();
  TextColumn get photoPath => text().nullable()();
  RealColumn get cost => real().withDefault(const Constant(0.0))();
  TextColumn get shopName => text().withDefault(const Constant(''))();
  TextColumn get mechanicName => text().withDefault(const Constant(''))();
  TextColumn get mechanicPhone => text().withDefault(const Constant(''))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get repairDate => dateTime().withDefault(currentDateAndTime)();
}

class WorkerPayments extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get userPhone => text()();
  IntColumn get workerId => integer().references(Workers, #id, onDelete: KeyAction.cascade)();
  IntColumn get jobId => integer().nullable().references(Jobs, #id, onDelete: KeyAction.setNull)();
  RealColumn get amount => real()();
  IntColumn get days => integer().withDefault(const Constant(0))();
  TextColumn get note => text().withDefault(const Constant(''))();
  DateTimeColumn get paidAt => dateTime().withDefault(currentDateAndTime)();
}

class FarmerPayments extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get userPhone => text()();
  IntColumn get farmerId => integer().references(Farmers, #id, onDelete: KeyAction.cascade)();
  IntColumn get jobId => integer().nullable().references(Jobs, #id, onDelete: KeyAction.setNull)();
  RealColumn get totalAmount => real()();
  RealColumn get paidAmount => real()();
  RealColumn get remainingAmount => real()();
  TextColumn get note => text().withDefault(const Constant(''))();
  DateTimeColumn get paymentDate => dateTime().withDefault(currentDateAndTime)();
}

class FasalInfo extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get farmerPhone => text()();
  TextColumn get farmerName => text()();
  TextColumn get cropType => text()();
  RealColumn get acres => real().withDefault(const Constant(0.0))();
  RealColumn get readyPercent => real().withDefault(const Constant(0.0))();
  TextColumn get location => text().withDefault(const Constant(''))();
  TextColumn get photoPath => text().nullable()();
  TextColumn get notes => text().withDefault(const Constant(''))();
  BoolColumn get isAvailable => boolean().withDefault(const Constant(true))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class Deals extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get operatorPhone => text()();
  TextColumn get farmerPhone => text()();
  IntColumn get fasalInfoId => integer().references(FasalInfo, #id, onDelete: KeyAction.cascade)();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Reviews extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get fromPhone => text()();
  TextColumn get toPhone => text()();
  TextColumn get fromRole => text()();
  RealColumn get rating => real()();
  TextColumn get comment => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// ─── DATABASE ─────────────────────────────────────────────────────────────────

@DriftDatabase(tables: [
  Farmers,
  Workers,
  Jobs,
  JobWorkers,
  MachineParts,
  WorkerPayments,
  FarmerPayments,
  FasalInfo,
  Deals,
  Reviews,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      await m.createAll();
    },
  );

  // ── Farmers ─────────────────────────────────────────────────────
  Stream<List<Farmer>> watchAllFarmers(String userPhone) =>
      (select(farmers)
        ..where((t) => t.userPhone.equals(userPhone))
        ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .watch();

  Future<List<Farmer>> getAllFarmers(String userPhone) =>
      (select(farmers)..where((t) => t.userPhone.equals(userPhone)))
          .get();

  Future<int> insertFarmer(FarmersCompanion farmer) =>
      into(farmers).insert(farmer);

  Future<bool> updateFarmer(FarmersCompanion farmer) =>
      update(farmers).replace(farmer);

  Future<int> deleteFarmer(int id) =>
      (delete(farmers)..where((t) => t.id.equals(id))).go();

  Future<Farmer?> getFarmerById(int id) async {
    return (select(farmers)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  // ── Workers ─────────────────────────────────────────────────────
  Stream<List<Worker>> watchAllWorkers(String userPhone) =>
      (select(workers)
        ..where((t) => t.userPhone.equals(userPhone))
        ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .watch();

  Future<List<Worker>> getAllWorkers(String userPhone) =>
      (select(workers)..where((t) => t.userPhone.equals(userPhone)))
          .get();

  Future<int> insertWorker(WorkersCompanion worker) =>
      into(workers).insert(worker);

  Future<bool> updateWorker(WorkersCompanion worker) =>
      update(workers).replace(worker);

  Future<int> deleteWorker(int id) =>
      (delete(workers)..where((t) => t.id.equals(id))).go();

  // ── Jobs ─────────────────────────────────────────────────────────
  Stream<List<Job>> watchAllJobs(String userPhone) =>
      (select(jobs)
        ..where((t) => t.userPhone.equals(userPhone))
        ..orderBy([(t) => OrderingTerm.desc(t.jobDate)]))
          .watch();

  Future<List<Job>> getAllJobs(String userPhone) =>
      (select(jobs)..where((t) => t.userPhone.equals(userPhone)))
          .get();

  Future<int> insertJob(JobsCompanion job) =>
      into(jobs).insert(job);

  Future<bool> updateJob(JobsCompanion job) =>
      update(jobs).replace(job);

  Future<int> deleteJob(int id) =>
      (delete(jobs)..where((t) => t.id.equals(id))).go();

  // ── Job Workers ──────────────────────────────────────────────────
  Future<List<JobWorker>> getJobWorkers(int jobId) =>
      (select(jobWorkers)..where((t) => t.jobId.equals(jobId)))
          .get();

  Future<int> insertJobWorker(JobWorkersCompanion jw) =>
      into(jobWorkers).insert(jw);

  Future<int> deleteJobWorkers(int jobId) =>
      (delete(jobWorkers)..where((t) => t.jobId.equals(jobId))).go();

  // ── Machine Parts ────────────────────────────────────────────────
  Stream<List<MachinePart>> watchMachineParts(String userPhone) =>
      (select(machineParts)
        ..where((t) => t.userPhone.equals(userPhone))
        ..orderBy([(t) => OrderingTerm.desc(t.repairDate)]))
          .watch();

  Future<List<MachinePart>> getPartsByJob(int jobId) =>
      (select(machineParts)..where((t) => t.jobId.equals(jobId)))
          .get();

  Future<int> insertMachinePart(MachinePartsCompanion part) =>
      into(machineParts).insert(part);

  Future<int> deleteMachinePart(int id) =>
      (delete(machineParts)..where((t) => t.id.equals(id))).go();

  // ── Worker Payments ──────────────────────────────────────────────
  Future<List<WorkerPayment>> getWorkerPayments(int workerId) =>
      (select(workerPayments)
        ..where((t) => t.workerId.equals(workerId))
        ..orderBy([(t) => OrderingTerm.desc(t.paidAt)]))
          .get();

  Future<int> insertWorkerPayment(WorkerPaymentsCompanion payment) =>
      into(workerPayments).insert(payment);

  // ── Farmer Payments ──────────────────────────────────────────────
  Future<List<FarmerPayment>> getFarmerPayments(int farmerId) =>
      (select(farmerPayments)
        ..where((t) => t.farmerId.equals(farmerId))
        ..orderBy([(t) => OrderingTerm.desc(t.paymentDate)]))
          .get();

  Future<int> insertFarmerPayment(FarmerPaymentsCompanion payment) =>
      into(farmerPayments).insert(payment);

  // ── Fasal Info ───────────────────────────────────────────────────
  Stream<List<FasalInfoData>> watchAllFasalInfo() =>
      (select(fasalInfo)
        ..where((t) => t.isAvailable.equals(true))
        ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
          .watch();

  Future<List<FasalInfoData>> getAllFasalInfo() async {
    return await select(fasalInfo).get();
  }

  Future<int> insertFasalInfo(FasalInfoCompanion info) =>
      into(fasalInfo).insert(info);

  // ✅ Update fasal info (ADDED)
  Future<bool> updateFasalInfo(FasalInfoCompanion info) =>
      update(fasalInfo).replace(info);

  // ✅ Get fasal info list by farmer (returns List) (ADDED)
  Future<List<FasalInfoData>> getFasalInfoByFarmer(String farmerPhone) async {
    return await (select(fasalInfo)
      ..where((t) => t.farmerPhone.equals(farmerPhone))
      ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .get();
  }

  Future<int> deleteFasalInfo(int id) =>
      (delete(fasalInfo)..where((t) => t.id.equals(id))).go();

  // ── Deals ────────────────────────────────────────────────────────
  Stream<List<Deal>> watchDeals(String operatorPhone) =>
      (select(deals)
        ..where((t) => t.operatorPhone.equals(operatorPhone)))
          .watch();

  Future<List<Deal>> getAllDeals() async {
    return await select(deals).get();
  }

  Future<List<Deal>> getDealsByFarmer(String farmerPhone) async {
    return await (select(deals)..where((t) => t.farmerPhone.equals(farmerPhone))).get();
  }

  Future<List<Deal>> getAcceptedDealsByFarmer(String farmerPhone) async {
    return await (select(deals)..where((t) => t.farmerPhone.equals(farmerPhone) & t.status.equals('accepted'))).get();
  }

  Future<int> insertDeal(DealsCompanion deal) =>
      into(deals).insert(deal);

  Future<bool> updateDeal(DealsCompanion deal) =>
      update(deals).replace(deal);

  Future<int> deleteDeal(int id) =>
      (delete(deals)..where((t) => t.id.equals(id))).go();

  // ── Reviews ──────────────────────────────────────────────────────
  Future<List<Review>> getReviewsFor(String toPhone) =>
      (select(reviews)..where((t) => t.toPhone.equals(toPhone)))
          .get();

  Future<List<Review>> getAllReviews() async {
    return await select(reviews).get();
  }

  // ✅ Get reviews by farmer (reviews given by farmer) (ADDED)
  Future<List<Review>> getReviewsByFarmer(String fromPhone) async {
    return await (select(reviews)..where((t) => t.fromPhone.equals(fromPhone))).get();
  }

  Future<int> insertReview(ReviewsCompanion review) =>
      into(reviews).insert(review);

  // ✅ Delete review (ADDED)
  Future<int> deleteReview(int id) =>
      (delete(reviews)..where((t) => t.id.equals(id))).go();

  // ✅ Update review (ADDED)
  Future<bool> updateReview(ReviewsCompanion review) async {
    return await update(reviews).replace(review);
  }

  // ── Profit Calculation ───────────────────────────────────────────
  Future<Map<String, double>> getProfitStats(String userPhone) async {
    final allJobs = await getAllJobs(userPhone);
    double totalIncome = 0;
    double totalExpense = 0;
    double totalProfit = 0;
    double totalFuelCost = 0;
    double totalWorkerWages = 0;
    double totalPartsCost = 0;

    for (final job in allJobs) {
      totalIncome += job.totalIncome;
      totalExpense += job.totalExpense;
      totalProfit += job.netProfit;
      totalFuelCost += job.fuelCost;
      totalWorkerWages += job.workerWages;
      totalPartsCost += job.partsCost;
    }

    return {
      'totalIncome': totalIncome,
      'totalExpense': totalExpense,
      'totalProfit': totalProfit,
      'totalFuelCost': totalFuelCost,
      'totalWorkerWages': totalWorkerWages,
      'totalPartsCost': totalPartsCost,
    };
  }

  // Get all operators (all unique userPhones from farmers table)
  Future<List<String>> getAllOperatorPhones() async {
    final allFarmers = await (select(farmers)).get();
    final phones = allFarmers.map((f) => f.userPhone).toSet().toList();
    return phones;
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'harvestmate_v5.db'));
    return NativeDatabase.createInBackground(file);
  });
}