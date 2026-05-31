import '../db/database.dart';
import '../db/database_instance.dart';
import 'phone_normalize.dart';

/// Aligns stored userPhone / contact phones with canonical 10-digit keys.
class OperatorPhoneMigrate {
  OperatorPhoneMigrate._();

  static Future<void> migrateForOperator(String canonical) async {
    if (canonical.length < 10) return;

    final farmers = await appDatabase.select(appDatabase.farmers).get();
    for (final f in farmers) {
      if (phonesMatch(f.userPhone, canonical)) {
        if (f.userPhone != canonical) {
          await appDatabase.update(appDatabase.farmers).replace(
            f.copyWith(userPhone: canonical),
          );
        }
        final np = normalizePhone(f.phone);
        if (np.length >= 10 && f.phone != np) {
          await appDatabase.update(appDatabase.farmers).replace(
            f.copyWith(phone: np),
          );
        }
      }
    }

    final workers = await appDatabase.select(appDatabase.workers).get();
    for (final w in workers) {
      if (phonesMatch(w.userPhone, canonical)) {
        if (w.userPhone != canonical) {
          await appDatabase.update(appDatabase.workers).replace(
            w.copyWith(userPhone: canonical),
          );
        }
        final np = normalizePhone(w.phone);
        if (np.length >= 10 && w.phone != np) {
          await appDatabase.update(appDatabase.workers).replace(
            w.copyWith(phone: np),
          );
        }
      }
    }

    final jobs = await appDatabase.select(appDatabase.jobs).get();
    for (final j in jobs) {
      if (phonesMatch(j.userPhone, canonical) && j.userPhone != canonical) {
        await appDatabase.update(appDatabase.jobs).replace(
          j.copyWith(userPhone: canonical),
        );
      }
    }

    final fp = await appDatabase.select(appDatabase.farmerPayments).get();
    for (final p in fp) {
      if (phonesMatch(p.userPhone, canonical) && p.userPhone != canonical) {
        await appDatabase.update(appDatabase.farmerPayments).replace(
          p.copyWith(userPhone: canonical),
        );
      }
    }

    final wp = await appDatabase.select(appDatabase.workerPayments).get();
    for (final p in wp) {
      if (phonesMatch(p.userPhone, canonical) && p.userPhone != canonical) {
        await appDatabase.update(appDatabase.workerPayments).replace(
          p.copyWith(userPhone: canonical),
        );
      }
    }

    final parts = await appDatabase.select(appDatabase.machineParts).get();
    for (final p in parts) {
      if (phonesMatch(p.userPhone, canonical) && p.userPhone != canonical) {
        await appDatabase.update(appDatabase.machineParts).replace(
          p.copyWith(userPhone: canonical),
        );
      }
    }

    final deals = await appDatabase.select(appDatabase.deals).get();
    for (final d in deals) {
      var changed = false;
      var op = d.operatorPhone;
      var fp = d.farmerPhone;
      if (phonesMatch(d.operatorPhone, canonical)) {
        op = canonical;
        changed = true;
      }
      final nf = normalizePhone(d.farmerPhone);
      if (nf.length >= 10 && d.farmerPhone != nf) {
        fp = nf;
        changed = true;
      }
      if (changed) {
        await appDatabase.update(appDatabase.deals).replace(
          d.copyWith(operatorPhone: op, farmerPhone: fp),
        );
      }
    }

    final fasals = await appDatabase.select(appDatabase.fasalInfo).get();
    for (final f in fasals) {
      final nf = normalizePhone(f.farmerPhone);
      if (nf.length >= 10 && f.farmerPhone != nf) {
        await appDatabase.update(appDatabase.fasalInfo).replace(
          f.copyWith(farmerPhone: nf),
        );
      }
    }
  }

  static Future<void> migrateFarmerSession(String canonical) async {
    if (canonical.length < 10) return;
    final fasals = await appDatabase.select(appDatabase.fasalInfo).get();
    for (final f in fasals) {
      if (phonesMatch(f.farmerPhone, canonical)) {
        final nf = normalizePhone(f.farmerPhone);
        if (f.farmerPhone != nf) {
          await appDatabase.update(appDatabase.fasalInfo).replace(
            f.copyWith(farmerPhone: nf),
          );
        }
      }
    }
    final deals = await appDatabase.select(appDatabase.deals).get();
    for (final d in deals) {
      if (phonesMatch(d.farmerPhone, canonical)) {
        final nf = normalizePhone(d.farmerPhone);
        if (d.farmerPhone != nf) {
          await appDatabase.update(appDatabase.deals).replace(
            d.copyWith(farmerPhone: nf),
          );
        }
      }
    }
  }
}
