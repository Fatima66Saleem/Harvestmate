// lib/db/database.dart
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import '../utils/phone_normalize.dart';

part 'database.g.dart';

// ─── TABLES ───────────────────────────────────────────────────────────────────

class Farmers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get userPhone => text()();
  TextColumn get name => text()();
  TextColumn get phone => text()();
  TextColumn get whatsapp => text().nullable()();
  TextColumn get address => text().withDefault(const Constant(''))();
  TextColumn get cnic => text().withDefault(const Constant(''))();
  TextColumn get photoPath => text().nullable()();
  RealColumn get totalCredit => real().withDefault(const Constant(0.0))();
  RealColumn get totalDebit => real().withDefault(const Constant(0.0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class Workers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get userPhone => text()();
  TextColumn get name => text()();
  TextColumn get phone => text()();
  TextColumn get whatsapp => text().nullable()();// ✅ WHATSAPP FIELD FOR WORKERS
  TextColumn get address => text().withDefault(const Constant(''))();
  TextColumn get cnic => text().withDefault(const Constant(''))();
  TextColumn get role => text().withDefault(const Constant('helper'))();
  TextColumn get photoPath => text().nullable()();

  // Seasonal wage system
  RealColumn get seasonalWageTotal => real().withDefault(const Constant(0.0))();
  RealColumn get seasonalWagePaid => real().withDefault(const Constant(0.0))();

  // Season dates
  DateTimeColumn get seasonStart => dateTime().nullable()();
  DateTimeColumn get seasonEnd => dateTime().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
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

  // Job season dates
  DateTimeColumn get jobStartDate => dateTime().nullable()();
  DateTimeColumn get jobEndDate => dateTime().nullable()();
  IntColumn get dealId => integer().nullable().references(Deals, #id, onDelete: KeyAction.setNull)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class JobWorkers extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get jobId => integer().references(Jobs, #id, onDelete: KeyAction.cascade)();
  IntColumn get workerId => integer().references(Workers, #id, onDelete: KeyAction.cascade)();
  IntColumn get daysWorked => integer().withDefault(const Constant(0))();
  RealColumn get wagesAmount => real().withDefault(const Constant(0.0))();
  BoolColumn get isPaid => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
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
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class WorkerPayments extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get userPhone => text()();
  IntColumn get workerId => integer().references(Workers, #id, onDelete: KeyAction.cascade)();
  IntColumn get jobId => integer().nullable().references(Jobs, #id, onDelete: KeyAction.setNull)();
  RealColumn get amount => real()();
  TextColumn get note => text().withDefault(const Constant(''))();
  DateTimeColumn get paidAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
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
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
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
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class Deals extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get operatorPhone => text()();
  TextColumn get farmerPhone => text()();
  IntColumn get fasalInfoId => integer().nullable().references(FasalInfo, #id, onDelete: KeyAction.setNull)();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  TextColumn get notes => text().withDefault(const Constant(''))();
  TextColumn get cropType => text().withDefault(const Constant(''))();
  RealColumn get acres => real().withDefault(const Constant(0.0))();
  TextColumn get location => text().withDefault(const Constant(''))();
  RealColumn get readyPercent => real().withDefault(const Constant(0.0))();
  RealColumn get offerPrice => real().withDefault(const Constant(0.0))();
  TextColumn get farmerName => text().withDefault(const Constant(''))();
  TextColumn get message => text().withDefault(const Constant(''))();
  TextColumn get voiceNotePath => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class Reviews extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get fromPhone => text()();
  TextColumn get toPhone => text()();
  TextColumn get fromRole => text()();
  RealColumn get rating => real()();
  TextColumn get comment => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class EngineHours extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get userPhone => text()();
  RealColumn get currentHours => real().withDefault(const Constant(0.0))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class ServiceReminders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get userPhone => text()();
  TextColumn get serviceName => text()();
  RealColumn get intervalHours => real()();
  RealColumn get lastServicedHours => real()();
  BoolColumn get isEnabled => boolean().withDefault(const Constant(true))();
}

class Messages extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get senderPhone => text()();
  TextColumn get receiverPhone => text()();
  IntColumn get dealId => integer().nullable().references(Deals, #id, onDelete: KeyAction.setNull)();
  TextColumn get message => text().withDefault(const Constant(''))();
  TextColumn get photoPath => text().nullable()();
  TextColumn get voiceNotePath => text().nullable()();
  BoolColumn get isRead => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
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
  EngineHours,
  ServiceReminders,
  Messages,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 18;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      // Migration for version 6: Add soft delete columns to FasalInfo
      if (from < 6) {
        await m.addColumn(fasalInfo, fasalInfo.isDeleted);
        await m.addColumn(fasalInfo, fasalInfo.deletedAt);
      }

      // Migration for version 7: Add photoPath to Farmers
      if (from < 7) {
        await m.addColumn(farmers, farmers.photoPath);
      }

      // Migration for version 8: Add seasonal wage columns to Workers
      if (from < 8) {
        await m.addColumn(workers, workers.seasonalWageTotal);
        await m.addColumn(workers, workers.seasonalWagePaid);
      }

      // Migration for version 9: Add season dates to Workers
      if (from < 9) {
        await m.addColumn(workers, workers.seasonStart);
        await m.addColumn(workers, workers.seasonEnd);
      }

      // Migration for version 10: Add job start/end dates to Jobs
      if (from < 10) {
        await m.addColumn(jobs, jobs.jobStartDate);
        await m.addColumn(jobs, jobs.jobEndDate);
      }

      // Migration for version 11: Add whatsapp column to Farmers
      if (from < 11) {
        await m.addColumn(farmers, farmers.whatsapp);
      }

      // ✅ MIGRATION FOR VERSION 12: Add whatsapp column to Workers
      if (from < 12) {
        await m.addColumn(workers, workers.whatsapp);
      }

      if (from < 13) {
        await m.addColumn(workers, workers.photoPath);
      }

      if (from < 14) {
        await m.addColumn(deals, deals.cropType);
        await m.addColumn(deals, deals.acres);
        await m.addColumn(deals, deals.location);
        await m.addColumn(deals, deals.readyPercent);
        await m.addColumn(deals, deals.offerPrice);
        await m.addColumn(deals, deals.farmerName);
        await m.addColumn(deals, deals.message);
        await m.addColumn(jobs, jobs.dealId);
      }

      // Migration for version 15: Add EngineHours and ServiceReminders
      if (from < 15) {
        await m.createTable(engineHours);
        await m.createTable(serviceReminders);
      }

      // Migration for version 16: Add voice notes
      if (from < 16) {
        await m.addColumn(deals, deals.voiceNotePath);
      }
      
      if (from < 17) {
        await m.createTable(messages);
      }

      if (from < 18) {
        await m.alterTable(TableMigration(farmers, columnTransformer: {farmers.updatedAt: currentDateAndTime}));
        await m.alterTable(TableMigration(workers, columnTransformer: {workers.updatedAt: currentDateAndTime}));
        await m.alterTable(TableMigration(jobs, columnTransformer: {jobs.updatedAt: currentDateAndTime}));
        await m.alterTable(TableMigration(jobWorkers, columnTransformer: {jobWorkers.updatedAt: currentDateAndTime}));
        await m.alterTable(TableMigration(machineParts, columnTransformer: {machineParts.updatedAt: currentDateAndTime}));
        await m.alterTable(TableMigration(workerPayments, columnTransformer: {workerPayments.updatedAt: currentDateAndTime}));
        await m.alterTable(TableMigration(farmerPayments, columnTransformer: {farmerPayments.updatedAt: currentDateAndTime}));
        await m.alterTable(TableMigration(deals, columnTransformer: {deals.updatedAt: currentDateAndTime}));
        await m.alterTable(TableMigration(reviews, columnTransformer: {reviews.updatedAt: currentDateAndTime}));
        await m.alterTable(TableMigration(messages, columnTransformer: {messages.updatedAt: currentDateAndTime}));
      }
    },
  );

  // ═══════════════════════════════════════════════════════════════════════════
  // FARMERS
  // ═══════════════════════════════════════════════════════════════════════════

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

  // ═══════════════════════════════════════════════════════════════════════════
  // WORKERS
  // ═══════════════════════════════════════════════════════════════════════════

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

  Future<Worker?> getWorkerById(int id) async {
    return (select(workers)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // JOBS
  // ═══════════════════════════════════════════════════════════════════════════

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

  Future<Job?> getJobByDealId(int dealId) async {
    return await (select(jobs)..where((t) => t.dealId.equals(dealId)))
        .getSingleOrNull();
  }

  Future<int> deleteJob(int id) =>
      (delete(jobs)..where((t) => t.id.equals(id))).go();

  Future<Job?> getJobById(int id) async {
    return (select(jobs)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // JOB WORKERS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<List<JobWorker>> getJobWorkers(int jobId) =>
      (select(jobWorkers)..where((t) => t.jobId.equals(jobId)))
          .get();

  Future<List<JobWorker>> getWorkersByJob(int jobId) async {
    return await (select(jobWorkers)..where((t) => t.jobId.equals(jobId))).get();
  }

  Future<List<JobWorker>> getJobsByWorker(int workerId) async {
    return await (select(jobWorkers)..where((t) => t.workerId.equals(workerId))).get();
  }

  Future<int> insertJobWorker(JobWorkersCompanion jw) =>
      into(jobWorkers).insert(jw);

  Future<bool> updateJobWorker(JobWorkersCompanion jw) =>
      update(jobWorkers).replace(jw);

  Future<int> deleteJobWorkers(int jobId) =>
      (delete(jobWorkers)..where((t) => t.jobId.equals(jobId))).go();

  Future<int> deleteJobWorkerById(int id) =>
      (delete(jobWorkers)..where((t) => t.id.equals(id))).go();

  // ═══════════════════════════════════════════════════════════════════════════
  // MACHINE PARTS
  // ═══════════════════════════════════════════════════════════════════════════

  Stream<List<MachinePart>> watchMachineParts(String userPhone) =>
      (select(machineParts)
        ..where((t) => t.userPhone.equals(userPhone))
        ..orderBy([(t) => OrderingTerm.desc(t.repairDate)]))
          .watch();

  Future<List<MachinePart>> getAllMachineParts(String userPhone) =>
      (select(machineParts)
        ..where((t) => t.userPhone.equals(userPhone))
        ..orderBy([(t) => OrderingTerm.desc(t.repairDate)]))
          .get();

  Future<List<MachinePart>> getPartsByJob(int jobId) =>
      (select(machineParts)..where((t) => t.jobId.equals(jobId)))
          .get();

  Future<int> insertMachinePart(MachinePartsCompanion part) =>
      into(machineParts).insert(part);

  Future<int> deleteMachinePart(int id) =>
      (delete(machineParts)..where((t) => t.id.equals(id))).go();

  // ═══════════════════════════════════════════════════════════════════════════
  // WORKER PAYMENTS (COMPLETE)
  // ═══════════════════════════════════════════════════════════════════════════

  Future<List<WorkerPayment>> getWorkerPayments(int workerId) =>
      (select(workerPayments)
        ..where((t) => t.workerId.equals(workerId))
        ..orderBy([(t) => OrderingTerm.desc(t.paidAt)]))
          .get();

  Future<List<WorkerPayment>> getAllWorkerPayments(String userPhone) =>
      (select(workerPayments)..where((t) => t.userPhone.equals(userPhone)))
          .get();

  Future<List<WorkerPayment>> getWorkerPaymentsByJob(int jobId) =>
      (select(workerPayments)
        ..where((t) => t.jobId.equals(jobId))
        ..orderBy([(t) => OrderingTerm.desc(t.paidAt)]))
          .get();

  Future<int> insertWorkerPayment(WorkerPaymentsCompanion payment) =>
      into(workerPayments).insert(payment);

  Future<bool> updateWorkerPayment(WorkerPaymentsCompanion payment) =>
      update(workerPayments).replace(payment);

  Future<int> deleteWorkerPayment(int id) =>
      (delete(workerPayments)..where((t) => t.id.equals(id))).go();

  Future<int> deleteWorkerPaymentsByWorker(int workerId) =>
      (delete(workerPayments)..where((t) => t.workerId.equals(workerId))).go();

  Future<double> getTotalPaidToWorker(int workerId) async {
    final payments = await getWorkerPayments(workerId);
    double total = 0.0;
    for (final payment in payments) {
      if (payment.amount > 0) {
        total += payment.amount;
      }
    }
    return total;
  }

  Future<double> getTotalEarnedByWorker(int workerId) async {
    final payments = await getWorkerPayments(workerId);
    double total = 0.0;
    for (final payment in payments) {
      if (payment.amount < 0) {
        total += payment.amount.abs();
      }
    }
    return total;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // FARMER PAYMENTS (COMPLETE)
  // ═══════════════════════════════════════════════════════════════════════════

  Future<List<FarmerPayment>> getFarmerPayments(int farmerId) =>
      (select(farmerPayments)
        ..where((t) => t.farmerId.equals(farmerId))
        ..orderBy([(t) => OrderingTerm.desc(t.paymentDate)]))
          .get();

  Future<List<FarmerPayment>> getAllFarmerPayments(String userPhone) =>
      (select(farmerPayments)
        ..where((t) => t.userPhone.equals(userPhone))
        ..orderBy([(t) => OrderingTerm.desc(t.paymentDate)]))
          .get();

  Future<List<FarmerPayment>> getFarmerPaymentsByJob(int jobId) =>
      (select(farmerPayments)
        ..where((t) => t.jobId.equals(jobId))
        ..orderBy([(t) => OrderingTerm.desc(t.paymentDate)]))
          .get();

  Future<int> insertFarmerPayment(FarmerPaymentsCompanion payment) =>
      into(farmerPayments).insert(payment);

  Future<bool> updateFarmerPayment(FarmerPaymentsCompanion payment) =>
      update(farmerPayments).replace(payment);

  Future<int> deleteFarmerPayment(int id) =>
      (delete(farmerPayments)..where((t) => t.id.equals(id))).go();

  Future<int> deleteFarmerPaymentsByFarmer(int farmerId) =>
      (delete(farmerPayments)..where((t) => t.farmerId.equals(farmerId))).go();

  Future<double> getTotalPaidToFarmer(int farmerId) async {
    final payments = await getFarmerPayments(farmerId);
    double total = 0.0;
    for (final payment in payments) {
      total += payment.paidAmount;
    }
    return total;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // FASAL INFO
  // ═══════════════════════════════════════════════════════════════════════════

  Stream<List<FasalInfoData>> watchAllFasalInfo() =>
      (select(fasalInfo)
        ..where((t) => t.isAvailable.equals(true) & t.isDeleted.equals(false))
        ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
          .watch();

  Future<List<FasalInfoData>> getAllFasalInfo() async {
    return await select(fasalInfo).get();
  }

  Future<List<FasalInfoData>> getAvailableFasalInfo() async {
    return await (select(fasalInfo)
      ..where((t) => t.isAvailable.equals(true) & t.isDeleted.equals(false)))
        .get();
  }

  Future<int> insertFasalInfo(FasalInfoCompanion info) =>
      into(fasalInfo).insert(info);

  Future<bool> updateFasalInfo(FasalInfoCompanion info) =>
      update(fasalInfo).replace(info);

  Future<bool> softDeleteFasalInfo(int id) async {
    return await update(fasalInfo).replace(
      FasalInfoCompanion(
        id: Value(id),
        isDeleted: const Value(true),
        deletedAt: Value(DateTime.now()),
        isAvailable: const Value(false),
      ),
    );
  }

  Future<int> hardDeleteFasalInfo(int id) =>
      (delete(fasalInfo)..where((t) => t.id.equals(id))).go();

  Future<List<FasalInfoData>> getFasalInfoByFarmer(String farmerPhone) async {
    final target = normalizePhone(farmerPhone);
    final rows = await (select(fasalInfo)
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .get();
    return rows
        .where((r) => normalizePhone(r.farmerPhone) == target)
        .toList();
  }

  Future<List<FasalInfoData>> getAvailableFasalInfoByFarmer(String farmerPhone) async {
    return await (select(fasalInfo)
      ..where((t) => t.farmerPhone.equals(farmerPhone) & t.isDeleted.equals(false))
      ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .get();
  }

  Future<FasalInfoData?> getFasalInfoById(int id) async {
    return await (select(fasalInfo)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<int> deleteFasalInfo(int id) =>
      (delete(fasalInfo)..where((t) => t.id.equals(id))).go();

  // ═══════════════════════════════════════════════════════════════════════════
  // DEALS
  // ═══════════════════════════════════════════════════════════════════════════

  Stream<List<Deal>> watchDeals(String operatorPhone) =>
      (select(deals)
        ..where((t) => t.operatorPhone.equals(operatorPhone)))
          .watch();

  Future<List<Deal>> getAllDeals() async {
    return await select(deals).get();
  }

  Future<List<Deal>> getDealsByFarmer(String farmerPhone) async {
    final target = normalizePhone(farmerPhone);
    final rows = await select(deals).get();
    return rows
        .where((d) => normalizePhone(d.farmerPhone) == target)
        .toList();
  }

  Future<List<Deal>> getAcceptedDealsByFarmer(String farmerPhone) async {
    final target = normalizePhone(farmerPhone);
    final rows = await (select(deals)
          ..where((t) => t.status.equals('accepted')))
        .get();
    return rows
        .where((d) => normalizePhone(d.farmerPhone) == target)
        .toList();
  }

  Future<List<Deal>> getDealsByFasalId(int fasalInfoId) async {
    return await (select(deals)..where((t) => t.fasalInfoId.equals(fasalInfoId))).get();
  }

  Future<List<Deal>> getPendingDealsByFasalId(int fasalInfoId) async {
    return await (select(deals)..where((t) => t.fasalInfoId.equals(fasalInfoId) & t.status.equals('pending'))).get();
  }

  Future<bool> updateDealStatus(int dealId, String newStatus) async {
    final count = await (update(deals)..where((t) => t.id.equals(dealId)))
        .write(DealsCompanion(status: Value(newStatus)));
    return count > 0;
  }

  Future<int> insertDeal(DealsCompanion deal) =>
      into(deals).insert(deal);

  Future<bool> updateDeal(DealsCompanion deal) =>
      update(deals).replace(deal);

  Future<int> deleteDeal(int id) =>
      (delete(deals)..where((t) => t.id.equals(id))).go();

  // ═══════════════════════════════════════════════════════════════════════════
  // REVIEWS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<List<Review>> getReviewsFor(String toPhone) async {
    final target = normalizePhone(toPhone);
    final rows = await select(reviews).get();
    return rows.where((r) => normalizePhone(r.toPhone) == target).toList();
  }

  Future<List<JobWorker>> getJobWorkersForOperator(String userPhone) async {
    final jobs = await getAllJobs(userPhone);
    if (jobs.isEmpty) return [];
    final jobIds = jobs.map((j) => j.id).toSet();
    final rows = await select(jobWorkers).get();
    return rows.where((jw) => jobIds.contains(jw.jobId)).toList();
  }



  Future<List<FasalInfoData>> getFasalForOperatorFarmers(
    String operatorPhone,
  ) async {
    // ✅ FIX: Operators should see all available crops from all farmers to discover work.
    // The previous logic restricted visibility to only already-added farmers.
    return await getAvailableFasalInfo();
  }

  Future<List<Review>> getAllReviews() async {
    return await select(reviews).get();
  }

  Future<List<Review>> getReviewsByFarmer(String fromPhone) async {
    return await (select(reviews)..where((t) => t.fromPhone.equals(fromPhone))).get();
  }

  Future<int> insertReview(ReviewsCompanion review) =>
      into(reviews).insert(review);

  Future<int> deleteReview(int id) =>
      (delete(reviews)..where((t) => t.id.equals(id))).go();

  Future<bool> updateReview(ReviewsCompanion review) async {
    return await update(reviews).replace(review);
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PROFIT STATS
  // ═══════════════════════════════════════════════════════════════════════════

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

  Future<List<String>> getAllOperatorPhones() async {
    final allFarmers = await (select(farmers)).get();
    final phones = allFarmers.map((f) => f.userPhone).toSet().toList();
    return phones;
  }

  // ─── ENGINE HOURS & SERVICE REMINDERS ───────────────────────────────────────

  Stream<EngineHour?> watchEngineHours(String userPhone) {
    return (select(engineHours)..where((t) => t.userPhone.equals(userPhone))).watchSingleOrNull();
  }

  Future<EngineHour?> getEngineHours(String userPhone) async {
    return await (select(engineHours)..where((t) => t.userPhone.equals(userPhone))).getSingleOrNull();
  }

  Future<bool> updateEngineHours(String userPhone, double hours) async {
    final current = await getEngineHours(userPhone);
    if (current == null) {
      await into(engineHours).insert(EngineHoursCompanion(
        userPhone: Value(userPhone),
        currentHours: Value(hours),
      ));
      return true;
    } else {
      return await update(engineHours).replace(
        current.copyWith(currentHours: hours, updatedAt: DateTime.now()),
      );
    }
  }

  Stream<List<ServiceReminder>> watchServiceReminders(String userPhone) {
    return (select(serviceReminders)..where((t) => t.userPhone.equals(userPhone))).watch();
  }

  Future<List<ServiceReminder>> getServiceReminders(String userPhone) async {
    return await (select(serviceReminders)..where((t) => t.userPhone.equals(userPhone))).get();
  }

  Future<int> insertServiceReminder(ServiceRemindersCompanion reminder) =>
      into(serviceReminders).insert(reminder);

  Future<bool> updateServiceReminder(ServiceRemindersCompanion reminder) =>
      update(serviceReminders).replace(reminder);

  Future<int> deleteServiceReminder(int id) =>
      (delete(serviceReminders)..where((t) => t.id.equals(id))).go();

  // ═══════════════════════════════════════════════════════════════════════════
  // MESSAGES
  // ═══════════════════════════════════════════════════════════════════════════

  Stream<List<Message>> watchChatMessages(String phone1, String phone2) {
    final p1 = normalizePhone(phone1);
    final p2 = normalizePhone(phone2);
    return (select(messages)
          ..where((t) =>
              (t.senderPhone.equals(p1) & t.receiverPhone.equals(p2)) |
              (t.senderPhone.equals(p2) & t.receiverPhone.equals(p1)))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  Future<int> insertMessage(MessagesCompanion msg) => into(messages).insert(msg);

  Future<void> markMessageAsRead(int id) =>
      (update(messages)..where((t) => t.id.equals(id)))
          .write(const MessagesCompanion(isRead: Value(true)));
}

// ═══════════════════════════════════════════════════════════════════════════
// DATABASE CONNECTION
// ═══════════════════════════════════════════════════════════════════════════

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'harvestmate_v12.db'));  // ⬆️ VERSION 12
    return NativeDatabase.createInBackground(file);
  });
}
