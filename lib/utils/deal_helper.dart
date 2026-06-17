import 'package:drift/drift.dart' show Value;
import '../db/database.dart';
import '../db/database_instance.dart';
import 'phone_normalize.dart';

/// Structured view of a deal with robust fallbacks.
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
    final notes = deal.notes;
    
    String find(String pattern) =>
        RegExp(pattern, multiLine: true).firstMatch(notes)?.group(1)?.trim() ?? '';

    double parseDouble(String val, double fallback) =>
        double.tryParse(val.replaceAll(RegExp(r'[^0-9.]'), '')) ?? fallback;

    // Use structured columns with fallbacks to regex or fasal data
    final finalCrop = deal.cropType.isNotEmpty ? deal.cropType : (fasal?.cropType ?? find(r'Crop: (.+)'));
    final finalAcres = deal.acres > 0 ? deal.acres : (fasal?.acres ?? parseDouble(find(r'Acres: (\d+(?:\.\d+)?)'), 0));
    final finalPrice = deal.offerPrice > 0 ? deal.offerPrice : parseDouble(find(r'Price: Rs (\d+(?:\.\d+)?)'), 0);
    final finalLoc = deal.location.isNotEmpty ? deal.location : (fasal?.location ?? find(r'Location: (.+)'));
    final finalReady = deal.readyPercent > 0 ? deal.readyPercent : (fasal?.readyPercent ?? parseDouble(find(r'Ready: (\d+(?:\.\d+)?)%'), 0));
    final finalFarmer = deal.farmerName.isNotEmpty ? deal.farmerName : (fasal?.farmerName ?? find(r'Farmer: (.+)'));

    return DealDetails(
      cropType: finalCrop,
      acres: finalAcres,
      location: finalLoc,
      readyPercent: finalReady,
      offerPrice: finalPrice,
      farmerName: finalFarmer,
      message: deal.message.isNotEmpty ? deal.message : find(r'Notes: (.+)$'),
    );
  }

  String get displayPrice => offerPrice > 0 ? offerPrice.toStringAsFixed(0) : '0';
}

class DealHelper {
  /// Fix: Method added to resolve "details isn't defined" error
  static DealDetails details(Deal deal, {FasalInfoData? fasal}) =>
      DealDetails.fromDeal(deal, fasal: fasal);

  /// Core Logic: Creates a job and updates ledger.
  static Future<int?> createJobFromDeal(Deal deal) async {
    // 1. Prevent duplicate jobs
    final existing = await appDatabase.getJobByDealId(deal.id);
    if (existing != null) return existing.id;

    FasalInfoData? fasal;
    if (deal.fasalInfoId != null && deal.fasalInfoId! > 0) {
      fasal = await appDatabase.getFasalInfoById(deal.fasalInfoId!);
    }
    final info = DealDetails.fromDeal(deal, fasal: fasal);

    // 2. Find or create farmer record in Operator's ledger
    var farmer = await _findFarmer(deal.operatorPhone, deal.farmerPhone);
    if (farmer == null) {
      final id = await appDatabase.insertFarmer(
        FarmersCompanion(
          userPhone: Value(normalizePhone(deal.operatorPhone)),
          name: Value(info.farmerName.isNotEmpty ? info.farmerName : 'Farmer'),
          phone: Value(deal.farmerPhone),
          address: Value(info.location),
        ),
      );
      farmer = await appDatabase.getFarmerById(id);
    }
    
    if (farmer == null) return null;

    final acres = info.acres > 0 ? info.acres : 1.0;
    final totalIncome = info.offerPrice;
    final ratePerAcre = (totalIncome > 0 && acres > 0) ? totalIncome / acres : 0.0;

    // 3. Create the Job linked to this Deal
    final jobId = await appDatabase.insertJob(
      JobsCompanion(
        userPhone: Value(normalizePhone(deal.operatorPhone)),
        farmerId: Value(farmer.id),
        cropType: Value(info.cropType.isNotEmpty ? info.cropType : 'Crop'),
        acres: Value(acres),
        ratePerAcre: Value(ratePerAcre),
        totalIncome: Value(totalIncome),
        status: const Value('pending'),
        notes: Value(info.message.isNotEmpty ? info.message : 'Accepted Deal #${deal.id}'),
        dealId: Value(deal.id),
      ),
    );

    // 4. Automatic Khata Update
    if (totalIncome > 0) {
      await appDatabase.updateFarmer(
        FarmersCompanion(
          id: Value(farmer.id),
          userPhone: Value(farmer.userPhone),
          name: Value(farmer.name),
          phone: Value(farmer.phone),
          totalDebit: Value(farmer.totalDebit + totalIncome),
        ),
      );
    }

    return jobId;
  }

  static Future<Farmer?> _findFarmer(String operatorPhone, String farmerPhone) async {
    final farmers = await appDatabase.getAllFarmers(normalizePhone(operatorPhone));
    final target = normalizePhone(farmerPhone);
    for (final f in farmers) {
      if (normalizePhone(f.phone) == target) return f;
    }
    return null;
  }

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
}
