import 'package:drift/drift.dart' show Value, InsertMode;

import '../db/database.dart';
import '../db/database_instance.dart';
import '../services/notification_service.dart';
import 'phone_normalize.dart';

/// JSON snapshot of operator-related SQLite data (backup + cloud sync).
class OperatorDataPayload {
  static const schemaVersion = 3;

  static Future<Map<String, dynamic>> build(String operatorPhone) async {
    final canonical = normalizePhone(operatorPhone);
    final farmers = await appDatabase.getAllFarmers(canonical);
    final farmerPhoneSet = farmers.map((f) => normalizePhone(f.phone)).toSet();
    final workers = await appDatabase.getAllWorkers(canonical);
    final workerPhoneSet = workers.map((w) => normalizePhone(w.phone)).toSet();
    final jobs = await appDatabase.getAllJobs(canonical);
    final farmerPayments =
        await appDatabase.getAllFarmerPayments(canonical);
    final workerPayments =
        await appDatabase.getAllWorkerPayments(canonical);
    final deals = await (appDatabase.select(appDatabase.deals)
          ..where((t) => t.operatorPhone.equals(canonical)))
        .get();
    final fasals = await appDatabase.getFasalForOperatorFarmers(canonical);
    final jobWorkers =
        await appDatabase.getJobWorkersForOperator(canonical);
    final machineParts =
        await appDatabase.getAllMachineParts(canonical);

    final allReviews = await appDatabase.select(appDatabase.reviews).get();
    final scopedPhones = {...farmerPhoneSet, ...workerPhoneSet, canonical};
    final reviews = allReviews
        .where((r) =>
            scopedPhones.contains(normalizePhone(r.fromPhone)) ||
            scopedPhones.contains(normalizePhone(r.toPhone)))
        .toList();

    return {
      'app': 'HarvestMate',
      'version': schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'operatorPhone': canonical,
      'farmers': farmers.map((f) => f.toJson()).toList(),
      'workers': workers.map((w) => w.toJson()).toList(),
      'jobs': jobs.map((j) => j.toJson()).toList(),
      'jobWorkers': jobWorkers.map((jw) => jw.toJson()).toList(),
      'machineParts': machineParts.map((p) => p.toJson()).toList(),
      'farmerPayments': farmerPayments.map((p) => p.toJson()).toList(),
      'workerPayments': workerPayments.map((p) => p.toJson()).toList(),
      'deals': deals.map((d) => d.toJson()).toList(),
      'fasalInfo': fasals.map((f) => f.toJson()).toList(),
      'reviews': reviews.map((r) => r.toJson()).toList(),
    };
  }

  /// Single Firestore / cloud document merge.
  static Future<bool> upsertCloudEntity(
    String collection,
    Map<String, dynamic> json,
    String operatorPhone,
  ) async {
    final canonical = normalizePhone(operatorPhone);
    switch (collection) {
      case 'farmers':
        return _upsertFarmer(json, canonical);
      case 'workers':
        return _upsertWorker(json, canonical);
      case 'jobs':
        return _upsertJob(json, canonical);
      case 'jobWorkers':
        return _upsertJobWorker(json);
      case 'machineParts':
        return _upsertMachinePart(json, canonical);
      case 'farmerPayments':
        return _upsertFarmerPayment(json, canonical);
      case 'workerPayments':
        return _upsertWorkerPayment(json, canonical);
      case 'deals':
        return _upsertDeal(json, canonical);
      case 'fasalInfo':
        return _upsertFasal(json);
      case 'reviews':
        return _upsertReview(json);
      default:
        return false;
    }
  }

  /// Restores operator snapshot into local SQLite (merge by id).
  static Future<int> apply(Map<String, dynamic> payload) async {
    final operatorPhone =
        normalizePhone(payload['operatorPhone']?.toString() ?? '');
    if (operatorPhone.length < 10) {
      throw ArgumentError('Invalid operatorPhone in backup');
    }

    var count = 0;
    Future<void> mergeList<T>(
      String key,
      Future<bool> Function(Map<String, dynamic>) upsert,
    ) async {
      final raw = payload[key];
      if (raw is! List) return;
      for (final item in raw) {
        if (item is! Map) continue;
        final map = Map<String, dynamic>.from(item);
        if (await upsert(map)) count++;
      }
    }

    await mergeList('farmers', (j) => _upsertFarmer(j, operatorPhone));
    await mergeList('workers', (j) => _upsertWorker(j, operatorPhone));
    await mergeList('jobs', (j) => _upsertJob(j, operatorPhone));
    await mergeList('jobWorkers', _upsertJobWorker);
    await mergeList('machineParts', (j) => _upsertMachinePart(j, operatorPhone));
    await mergeList(
        'farmerPayments', (j) => _upsertFarmerPayment(j, operatorPhone));
    await mergeList(
        'workerPayments', (j) => _upsertWorkerPayment(j, operatorPhone));
    await mergeList('deals', (j) => _upsertDeal(j, operatorPhone));
    await mergeList('fasalInfo', _upsertFasal);
    await mergeList('reviews', _upsertReview);

    return count;
  }

  static bool _operatorOk(String stored, String operatorPhone) =>
      stored.isEmpty || phonesMatch(stored, operatorPhone);

  static Future<bool> _upsertFarmer(
    Map<String, dynamic> json,
    String operatorPhone,
  ) async {
    final row = Farmer.fromJson(json);
    if (!_operatorOk(row.userPhone, operatorPhone)) return false;
    try {
      final existing = await (appDatabase.select(appDatabase.farmers)..where((t) => t.id.equals(row.id))).getSingleOrNull();
      if (existing != null && existing.updatedAt.isAfter(row.updatedAt)) return false;
    } catch (_) {}

    await appDatabase.into(appDatabase.farmers).insert(
          FarmersCompanion(
            id: Value(row.id),
            updatedAt: Value(row.updatedAt),
            userPhone: Value(operatorPhone),
            name: Value(row.name),
            phone: Value(normalizePhone(row.phone)),
            whatsapp: Value(row.whatsapp),
            address: Value(row.address),
            cnic: Value(row.cnic),
            photoPath: Value(row.photoPath),
            totalCredit: Value(row.totalCredit),
            totalDebit: Value(row.totalDebit),
            createdAt: Value(row.createdAt),
          ),
          mode: InsertMode.insertOrReplace,
        );
    return true;
  }

  static Future<bool> _upsertWorker(
    Map<String, dynamic> json,
    String operatorPhone,
  ) async {
    final row = Worker.fromJson(json);
    if (!_operatorOk(row.userPhone, operatorPhone)) return false;
    try {
      final existing = await (appDatabase.select(appDatabase.workers)..where((t) => t.id.equals(row.id))).getSingleOrNull();
      if (existing != null && existing.updatedAt.isAfter(row.updatedAt)) return false;
    } catch (_) {}

    await appDatabase.into(appDatabase.workers).insert(
          WorkersCompanion(
            id: Value(row.id),
            updatedAt: Value(row.updatedAt),
            userPhone: Value(operatorPhone),
            name: Value(row.name),
            phone: Value(normalizePhone(row.phone)),
            whatsapp: Value(row.whatsapp),
            address: Value(row.address),
            cnic: Value(row.cnic),
            role: Value(row.role),
            seasonalWageTotal: Value(row.seasonalWageTotal),
            seasonalWagePaid: Value(row.seasonalWagePaid),
            seasonStart: Value(row.seasonStart),
            seasonEnd: Value(row.seasonEnd),
            photoPath: Value(row.photoPath),
          ),
          mode: InsertMode.insertOrReplace,
        );
    return true;
  }

  static Future<bool> _upsertJob(
    Map<String, dynamic> json,
    String operatorPhone,
  ) async {
    final row = Job.fromJson(json);
    if (!_operatorOk(row.userPhone, operatorPhone)) return false;
    try {
      final existing = await (appDatabase.select(appDatabase.jobs)..where((t) => t.id.equals(row.id))).getSingleOrNull();
      if (existing != null && existing.updatedAt.isAfter(row.updatedAt)) return false;
    } catch (_) {}

    await appDatabase.into(appDatabase.jobs).insert(
          JobsCompanion(
            id: Value(row.id),
            updatedAt: Value(row.updatedAt),
            userPhone: Value(operatorPhone),
            farmerId: Value(row.farmerId),
            cropType: Value(row.cropType),
            acres: Value(row.acres),
            ratePerAcre: Value(row.ratePerAcre),
            totalIncome: Value(row.totalIncome),
            farmerPaid: Value(row.farmerPaid),
            farmerRemaining: Value(row.farmerRemaining),
            fuelLiters: Value(row.fuelLiters),
            fuelPricePerLiter: Value(row.fuelPricePerLiter),
            fuelCost: Value(row.fuelCost),
            workerWages: Value(row.workerWages),
            partsCost: Value(row.partsCost),
            otherExpenses: Value(row.otherExpenses),
            totalExpense: Value(row.totalExpense),
            netProfit: Value(row.netProfit),
            status: Value(row.status),
            photoPath: Value(row.photoPath),
            notes: Value(row.notes),
            jobDate: Value(row.jobDate),
            jobStartDate: Value(row.jobStartDate),
            jobEndDate: Value(row.jobEndDate),
            dealId: Value(row.dealId),
          ),
          mode: InsertMode.insertOrReplace,
        );
    return true;
  }

  static Future<bool> _upsertJobWorker(Map<String, dynamic> json) async {
    final row = JobWorker.fromJson(json);

    try {
      final existing = await (appDatabase.select(appDatabase.jobWorkers)..where((t) => t.id.equals(row.id))).getSingleOrNull();
      if (existing != null && existing.updatedAt.isAfter(row.updatedAt)) return false;
    } catch (_) {}
    await appDatabase.into(appDatabase.jobWorkers).insert(
          JobWorkersCompanion(
            id: Value(row.id),
            updatedAt: Value(row.updatedAt),
            jobId: Value(row.jobId),
            workerId: Value(row.workerId),
            daysWorked: Value(row.daysWorked),
            wagesAmount: Value(row.wagesAmount),
            isPaid: Value(row.isPaid),
            createdAt: Value(row.createdAt),
          ),
          mode: InsertMode.insertOrReplace,
        );
    return true;
  }

  static Future<bool> _upsertMachinePart(
    Map<String, dynamic> json,
    String operatorPhone,
  ) async {
    final row = MachinePart.fromJson(json);
    if (!_operatorOk(row.userPhone, operatorPhone)) return false;
    try {
      final existing = await (appDatabase.select(appDatabase.machineParts)..where((t) => t.id.equals(row.id))).getSingleOrNull();
      if (existing != null && existing.updatedAt.isAfter(row.updatedAt)) return false;
    } catch (_) {}

    await appDatabase.into(appDatabase.machineParts).insert(
          MachinePartsCompanion(
            id: Value(row.id),
            updatedAt: Value(row.updatedAt),
            userPhone: Value(operatorPhone),
            jobId: Value(row.jobId),
            partName: Value(row.partName),
            photoPath: Value(row.photoPath),
            cost: Value(row.cost),
            shopName: Value(row.shopName),
            mechanicName: Value(row.mechanicName),
            mechanicPhone: Value(row.mechanicPhone),
            notes: Value(row.notes),
            repairDate: Value(row.repairDate),
          ),
          mode: InsertMode.insertOrReplace,
        );
    return true;
  }

  static Future<bool> _upsertFarmerPayment(
    Map<String, dynamic> json,
    String operatorPhone,
  ) async {
    final row = FarmerPayment.fromJson(json);
    if (!_operatorOk(row.userPhone, operatorPhone)) return false;
    try {
      final existing = await (appDatabase.select(appDatabase.farmerPayments)..where((t) => t.id.equals(row.id))).getSingleOrNull();
      if (existing != null && existing.updatedAt.isAfter(row.updatedAt)) return false;
    } catch (_) {}

    await appDatabase.into(appDatabase.farmerPayments).insert(
          FarmerPaymentsCompanion(
            id: Value(row.id),
            updatedAt: Value(row.updatedAt),
            userPhone: Value(operatorPhone),
            farmerId: Value(row.farmerId),
            jobId: Value(row.jobId),
            totalAmount: Value(row.totalAmount),
            paidAmount: Value(row.paidAmount),
            remainingAmount: Value(row.remainingAmount),
            note: Value(row.note),
            paymentDate: Value(row.paymentDate),
          ),
          mode: InsertMode.insertOrReplace,
        );
    return true;
  }

  static Future<bool> _upsertWorkerPayment(
    Map<String, dynamic> json,
    String operatorPhone,
  ) async {
    final row = WorkerPayment.fromJson(json);
    if (!_operatorOk(row.userPhone, operatorPhone)) return false;
    try {
      final existing = await (appDatabase.select(appDatabase.workerPayments)..where((t) => t.id.equals(row.id))).getSingleOrNull();
      if (existing != null && existing.updatedAt.isAfter(row.updatedAt)) return false;
    } catch (_) {}

    await appDatabase.into(appDatabase.workerPayments).insert(
          WorkerPaymentsCompanion(
            id: Value(row.id),
            updatedAt: Value(row.updatedAt),
            userPhone: Value(operatorPhone),
            workerId: Value(row.workerId),
            jobId: Value(row.jobId),
            amount: Value(row.amount),
            note: Value(row.note),
            paidAt: Value(row.paidAt),
          ),
          mode: InsertMode.insertOrReplace,
        );
    return true;
  }

  static Future<bool> _upsertDeal(
    Map<String, dynamic> json,
    String operatorPhone,
  ) async {
    final row = Deal.fromJson(json);
    if (!_operatorOk(row.operatorPhone, operatorPhone)) return false;

    // Check existing deal to see if status changes
    Deal? existing;
    try {
      final list = await appDatabase.getAllDeals();
      final matches = list.where((d) => d.id == row.id);
      if (matches.isNotEmpty) {
        existing = matches.first;
      }
    } catch (_) {}
    if (existing != null && existing.updatedAt.isAfter(row.updatedAt)) return false;


    await appDatabase.into(appDatabase.deals).insert(
          DealsCompanion(
            id: Value(row.id),
            updatedAt: Value(row.updatedAt),
            operatorPhone: Value(operatorPhone),
            farmerPhone: Value(normalizePhone(row.farmerPhone)),
            fasalInfoId: Value(row.fasalInfoId),
            status: Value(row.status),
            notes: Value(row.notes),
            cropType: Value(row.cropType),
            acres: Value(row.acres),
            location: Value(row.location),
            readyPercent: Value(row.readyPercent),
            offerPrice: Value(row.offerPrice),
            farmerName: Value(row.farmerName),
            message: Value(row.message),
            createdAt: Value(row.createdAt),
          ),
          mode: InsertMode.insertOrReplace,
        );

    // Fire notification if state changed
    if (existing == null) {
      // New deal request
      try {
        await NotificationService.instance.showNotification(
          id: row.id,
          title: 'New Deal Request',
          body: 'Farmer ${row.farmerName} requested a deal for ${row.cropType}.',
        );
      } catch (_) {}
    } else if (existing.status != row.status) {
      // Deal status changed
      try {
        await NotificationService.instance.showNotification(
          id: row.id,
          title: 'Deal Updated',
          body: 'Deal for ${row.cropType} has been ${row.status}.',
        );
      } catch (_) {}
    }

    return true;
  }

  static Future<bool> _upsertFasal(Map<String, dynamic> json) async {
    final row = FasalInfoData.fromJson(json);

    try {
      final existing = await (appDatabase.select(appDatabase.fasalInfo)..where((t) => t.id.equals(row.id))).getSingleOrNull();
      if (existing != null && existing.updatedAt.isAfter(row.updatedAt)) return false;
    } catch (_) {}
    await appDatabase.into(appDatabase.fasalInfo).insert(
          FasalInfoCompanion(
            id: Value(row.id),
            updatedAt: Value(row.updatedAt),
            farmerPhone: Value(normalizePhone(row.farmerPhone)),
            farmerName: Value(row.farmerName),
            cropType: Value(row.cropType),
            acres: Value(row.acres),
            location: Value(row.location),
            readyPercent: Value(row.readyPercent),
            isAvailable: Value(row.isAvailable),
            isDeleted: Value(row.isDeleted),
            deletedAt: Value(row.deletedAt),
            notes: Value(row.notes),
            photoPath: Value(row.photoPath),
          ),
          mode: InsertMode.insertOrReplace,
        );
    return true;
  }

  static Future<bool> _upsertReview(Map<String, dynamic> json) async {
    final row = Review.fromJson(json);

    try {
      final existing = await (appDatabase.select(appDatabase.reviews)..where((t) => t.id.equals(row.id))).getSingleOrNull();
      if (existing != null && existing.updatedAt.isAfter(row.updatedAt)) return false;
    } catch (_) {}
    await appDatabase.into(appDatabase.reviews).insert(
          ReviewsCompanion(
            id: Value(row.id),
            updatedAt: Value(row.updatedAt),
            fromPhone: Value(normalizePhone(row.fromPhone)),
            toPhone: Value(normalizePhone(row.toPhone)),
            fromRole: Value(row.fromRole),
            rating: Value(row.rating),
            comment: Value(row.comment),
            createdAt: Value(row.createdAt),
          ),
          mode: InsertMode.insertOrReplace,
        );
    return true;
  }
}
