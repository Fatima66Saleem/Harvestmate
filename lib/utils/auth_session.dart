import 'package:shared_preferences/shared_preferences.dart';



import '../main.dart';

import '../services/firebase_auth_service.dart';

import '../services/firestore_sync_service.dart';

import '../services/firebase_bootstrap.dart';

import 'phone_normalize.dart';

import 'operator_phone_migrate.dart';
import 'phone_session.dart';

/// Persists login after Firebase phone verification or demo OTP.

class AuthSession {

  static Future<void> completeLogin({

    required String displayPhone,

    required String role,

    String? e164Phone,

    bool demoMode = false,

  }) async {

    final prefs = await SharedPreferences.getInstance();

    await PhoneSession.savePhones(

      displayPhone: displayPhone,

      e164Phone: e164Phone,

    );

    await prefs.setString('role', role);

    await PhoneSession.setDemoSession(demoMode);



    final uid = FirebaseAuthService.currentUid;

    if (uid != null) {

      await prefs.setString('firebase_uid', uid);

    } else if (demoMode) {

      await prefs.remove('firebase_uid');

    }




    updateUserRole(role);

    final phoneKey = await PhoneSession.canonicalPhone();
    final savedName = prefs.getString('name_$phoneKey');
    if (savedName != null) {
      await prefs.setString('name', savedName);
    } else {
      await prefs.remove('name');
    }
    
    final savedAddress = prefs.getString('address_$phoneKey');
    if (savedAddress != null) {
      await prefs.setString('address', savedAddress);
    } else {
      await prefs.remove('address');
    }


    final operatorKey = await PhoneSession.canonicalPhone();
    if (role == 'operator') {
      await OperatorPhoneMigrate.migrateForOperator(operatorKey);
    } else {
      await OperatorPhoneMigrate.migrateFarmerSession(operatorKey);
    }

    if (role == 'operator' &&

        !demoMode &&

        FirebaseBootstrap.isReady &&

        FirebaseAuthService.isSignedIn) {

      try {

        await FirestoreSyncService.syncOperator(operatorKey);

      } catch (_) {

        // Offline or rules — local app still works.

      }

    }

  }



  static Future<bool> hasValidSession() async {

    final prefs = await SharedPreferences.getInstance();

    final canonical = prefs.getString('phone_canonical') ??

        normalizePhone(prefs.getString('phone') ?? '');

    final role = prefs.getString('role');

    if (canonical.length < 10 || role == null || role.isEmpty) {

      return false;

    }



    if (await PhoneSession.isDemoSession()) {

      return true;

    }



    if (!FirebaseBootstrap.isReady) {

      // Misconfigured build: still allow stored session if phone+role exist.

      return true;

    }



    if (FirebaseAuthService.isSignedIn) return true;



    await PhoneSession.clearPhoneKeys();

    await prefs.remove('role');

    await prefs.remove('firebase_uid');

    updateUserRole('');

    return false;

  }



  /// Operator screens: canonical 10-digit key for userPhone filters.

  static Future<String> operatorPhoneKey() => PhoneSession.canonicalPhone();



  /// Farmer screens: canonical key for deals/fasal.

  static Future<String> farmerPhoneKey() => PhoneSession.canonicalPhone();

}

