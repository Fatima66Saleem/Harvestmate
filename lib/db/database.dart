import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'database.g.dart';

// ─── Tables ───────────────────────────────────────────────────────────────────

class Farmers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get phone => text()();
  RealColumn get totalCredit => real().withDefault(const Constant(0.0))();
  RealColumn get totalDebit => real().withDefault(const Constant(0.0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Workers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get phone => text()();
  RealColumn get wagePerDay => real().withDefault(const Constant(0.0))();
  RealColumn get totalPaid => real().withDefault(const Constant(0.0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Jobs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get farmerId => integer().references(Farmers, #id)();
  TextColumn get cropType => text()();
  RealColumn get acres => real()();
  RealColumn get fuelUsed => real().withDefault(const Constant(0.0))();
  RealColumn get totalIncome => real().withDefault(const Constant(0.0))();
  RealColumn get totalExpense => real().withDefault(const Constant(0.0))();
  RealColumn get profit => real().withDefault(const Constant(0.0))();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  TextColumn get photoPath => text().nullable()();
  DateTimeColumn get jobDate => dateTime().withDefault(currentDateAndTime)();
}

class Expenses extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get jobId => integer().references(Jobs, #id)();
  TextColumn get title => text()();
  RealColumn get amount => real()();
  TextColumn get category => text().withDefault(const Constant('general'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// ─── Database ─────────────────────────────────────────────────────────────────

@DriftDatabase(tables: [Farmers, Workers, Jobs, Expenses])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  // ── Farmer queries ──────────────────────────────────────────────────────────
  Future<List<Farmer>> getAllFarmers() => select(farmers).get();

  Stream<List<Farmer>> watchAllFarmers() => select(farmers).watch();

  Future<int> insertFarmer(FarmersCompanion farmer) =>
      into(farmers).insert(farmer);

  Future<bool> updateFarmer(FarmersCompanion farmer) =>
      update(farmers).replace(farmer);

  Future<int> deleteFarmer(int id) =>
      (delete(farmers)..where((t) => t.id.equals(id))).go();

  // ── Worker queries ──────────────────────────────────────────────────────────
  Future<List<Worker>> getAllWorkers() => select(workers).get();

  Stream<List<Worker>> watchAllWorkers() => select(workers).watch();

  Future<int> insertWorker(WorkersCompanion worker) =>
      into(workers).insert(worker);

  Future<bool> updateWorker(WorkersCompanion worker) =>
      update(workers).replace(worker);

  Future<int> deleteWorker(int id) =>
      (delete(workers)..where((t) => t.id.equals(id))).go();

  // ── Job queries ─────────────────────────────────────────────────────────────
  Future<List<Job>> getAllJobs() => select(jobs).get();

  Stream<List<Job>> watchAllJobs() => select(jobs).watch();

  Future<int> insertJob(JobsCompanion job) => into(jobs).insert(job);

  Future<bool> updateJob(JobsCompanion job) => update(jobs).replace(job);

  Future<int> deleteJob(int id) =>
      (delete(jobs)..where((t) => t.id.equals(id))).go();

  // ── Expense queries ─────────────────────────────────────────────────────────
  Future<List<Expense>> getExpensesByJob(int jobId) =>
      (select(expenses)..where((t) => t.jobId.equals(jobId))).get();

  Future<int> insertExpense(ExpensesCompanion expense) =>
      into(expenses).insert(expense);

  Future<int> deleteExpense(int id) =>
      (delete(expenses)..where((t) => t.id.equals(id))).go();

  // ── Profit queries ──────────────────────────────────────────────────────────
  Future<double> getTotalProfit() async {
    final allJobs = await getAllJobs();
    double total = 0.0;
    for (final job in allJobs) {
      total += job.profit;
    }
    return total;
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'harvestmate.db'));
    return NativeDatabase.createInBackground(file);
  });
}