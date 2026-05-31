import 'package:drift/drift.dart' show Value;

import '../db/database.dart';
import '../db/database_instance.dart';
import 'harvestmate_qr.dart';

/// Structured view of a deal (uses DB columns, falls back to legacy notes).
class DealDetails {
  final String cropType;
  final double acres;
  final String location;
  final double readyPercent;
  final double offerPrice;
  final String farmerName;
  final String message;

  const DealDetails({
    this.cropType = '',
    this.acres = 0,
    this.location = '',
    this.readyPercent = 0,
    this.offerPrice = 0,
    this.farmerName = '',
    this.message = '',
  });

  factory DealDetails.fromDeal(Deal deal, {FasalInfoData? fasal}) {
    if (deal.offerPrice > 0 || deal.cropType.isNotEmpty) {
      return DealDetails(
        cropType: deal.cropType.isNotEmpty
            ? deal.cropType
            : (fasal?.cropType ?? ''),
        acres: deal.acres > 0 ? deal.acres : (fasal?.acres ?? 0),
        location: deal.location.isNotEmpty
            ? deal.location
            : (fasal?.location ?? ''),
        readyPercent: deal.readyPercent > 0
            ? deal.readyPercent
            : (fasal?.readyPercent ?? 0),
        offerPrice: deal.offerPrice,
        farmerName: deal.farmerName.isNotEmpty
            ? deal.farmerName
            : (fasal?.farmerName ?? ''),
        message: deal.message.isNotEmpty ? deal.message : deal.notes,
      );
    }

    final notes = deal.notes;
    final priceMatch = RegExp(r'Price: Rs (\d+(?:\.\d+)?)').firstMatch(notes);
    final cropMatch = RegExp(r'Crop: (.+)').firstMatch(notes);
    final acresMatch = RegExp(r'Acres: (\d+(?:\.\d+)?)').firstMatch(notes);
    final locMatch = RegExp(r'Location: (.+)').firstMatch(notes);
    final readyMatch = RegExp(r'Ready: (\d+(?:\.\d+)?)%').firstMatch(notes);
    final farmerMatch = RegExp(r'Farmer: (.+)').firstMatch(notes);
    final msgMatch = RegExp(r'Notes: (.+)$', multiLine: true).firstMatch(notes);

    return DealDetails(
      cropType: cropMatch?.group(1)?.trim() ?? fasal?.cropType ?? '',
      acres: double.tryParse(acresMatch?.group(1) ?? '') ??
          fasal?.acres ??
          0,
      location: locMatch?.group(1)?.trim() ?? fasal?.location ?? '',
      readyPercent: double.tryParse(readyMatch?.group(1) ?? '') ??
          fasal?.readyPercent ??
          0,
      offerPrice: double.tryParse(priceMatch?.group(1) ?? '') ?? 0,
      farmerName: farmerMatch?.group(1)?.trim() ?? fasal?.farmerName ?? '',
      message: msgMatch?.group(1)?.trim() ?? '',
    );
  }

  String get displayPrice =>
      offerPrice > 0 ? offerPrice.toStringAsFixed(0) : '0';
}

class DealHelper {
  static DealDetails details(Deal deal, {FasalInfoData? fasal}) =>
      DealDetails.fromDeal(deal, fasal: fasal);

  /// Legacy notes string (kept for backward compatibility in UI).
  static String buildLegacyNotes({
    required double offerPrice,
    required String cropType,
    required double acres,
    required String location,
    required double readyPercent,
    required String farmerName,
    required String farmerPhone,
    String message = '',
  }) {
    return '💰 Price: Rs ${offerPrice.toStringAsFixed(0)}\n'
        '🌾 Crop: $cropType\n'
        '📏 Acres: $acres\n'
        '📍 Location: $location\n'
        '📊 Ready: ${readyPercent.toInt()}%\n'
        '👨‍🌾 Farmer: $farmerName\n'
        '📞 Phone: +92 $farmerPhone\n'
        '📝 Notes: $message';
  }

  static Future<Job?> getJobForDeal(int dealId) =>
      appDatabase.getJobByDealId(dealId);

  static Future<bool> hasJobForDeal(int dealId) async =>
      (await getJobForDeal(dealId)) != null;

  static Future<int?> createJobFromDeal(Deal deal) async {
    final existing = await getJobForDeal(deal.id);
    if (existing != null) return existing.id;

    FasalInfoData? fasal;
    if (deal.fasalInfoId > 0) {
      fasal = await appDatabase.getFasalInfoById(deal.fasalInfoId);
    }
    final info = DealDetails.fromDeal(deal, fasal: fasal);

    var farmer = await _findFarmer(deal.operatorPhone, deal.farmerPhone);
    farmer ??= await _createFarmerFromDeal(deal, info, fasal);
    if (farmer == null) return null;

    final acres = info.acres > 0 ? info.acres : 1.0;
    final totalIncome =
        info.offerPrice > 0 ? info.offerPrice : 0.0;
    final ratePerAcre =
        totalIncome > 0 && acres > 0 ? totalIncome / acres : 0.0;
    final cropType =
        info.cropType.isNotEmpty ? info.cropType : 'Crop';
    final notes = info.message.isNotEmpty
        ? info.message
        : 'Created from accepted deal #${deal.id}';

    final jobId = await appDatabase.insertJob(
      JobsCompanion(
        userPhone: Value(normalizePhone(deal.operatorPhone)),
        farmerId: Value(farmer.id),
        cropType: Value(cropType),
        acres: Value(acres),
        ratePerAcre: Value(ratePerAcre),
        totalIncome: Value(totalIncome),
        status: const Value('pending'),
        notes: Value(notes),
        dealId: Value(deal.id),
      ),
    );

    if (totalIncome > 0) {
      await appDatabase.updateFarmer(
        FarmersCompanion(
          id: Value(farmer.id),
          userPhone: Value(farmer.userPhone),
          name: Value(farmer.name),
          phone: Value(farmer.phone),
          address: Value(farmer.address),
          cnic: Value(farmer.cnic),
          totalCredit: Value(farmer.totalCredit),
          totalDebit: Value(farmer.totalDebit + totalIncome),
        ),
      );
    }

    return jobId;
  }

  static Future<Farmer?> _findFarmer(
    String operatorPhone,
    String farmerPhone,
  ) async {
    final farmers = await appDatabase.getAllFarmers(operatorPhone);
    final target = normalizePhone(farmerPhone);
    for (final f in farmers) {
      if (normalizePhone(f.phone) == target) return f;
    }
    return null;
  }

  static Future<Farmer?> _createFarmerFromDeal(
    Deal deal,
    DealDetails info,
    FasalInfoData? fasal,
  ) async {
    final name = info.farmerName.isNotEmpty
        ? info.farmerName
        : (fasal?.farmerName.isNotEmpty == true ? fasal!.farmerName : 'Farmer');
    final address = info.location.isNotEmpty
        ? info.location
        : (fasal?.location ?? '');

    final id = await appDatabase.insertFarmer(
      FarmersCompanion(
        userPhone: Value(normalizePhone(deal.operatorPhone)),
        name: Value(name),
        phone: Value(deal.farmerPhone),
        address: Value(address),
      ),
    );
    return appDatabase.getFarmerById(id);
  }
}
