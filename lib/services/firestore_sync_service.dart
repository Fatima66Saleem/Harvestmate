import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:flutter/foundation.dart';

import 'dart:convert';

import 'package:drift/drift.dart' show Value;

import '../db/database_instance.dart';

import '../utils/operator_data_payload.dart';

import '../utils/phone_normalize.dart';

import '../utils/profile_pic_manager.dart';

import 'firebase_auth_service.dart';

import 'firebase_bootstrap.dart';

import 'firebase_storage_service.dart';

import 'notification_service.dart';



/// Uploads / downloads operator SQLite data to Firestore (`operators/{uid}/…`).

class FirestoreSyncService {

  FirestoreSyncService._();



  static const _collections = [

    'farmers',

    'workers',

    'jobs',

    'jobWorkers',

    'machineParts',

    'deals',

    'fasalInfo',

    'farmerPayments',

    'workerPayments',

    'reviews',

  ];



  static FirebaseFirestore? get _db =>

      FirebaseBootstrap.isReady ? FirebaseFirestore.instance : null;



  static DocumentReference<Map<String, dynamic>>? _operatorDoc(String uid) =>

      _db?.collection('operators').doc(uid);



  static Future<void> uploadOperatorImages(String operatorPhone) async {
    final uid = FirebaseAuthService.currentUid;
    if (uid == null) return;
    final canonical = normalizePhone(operatorPhone);

    // 0. Operator's own profile picture
    try {
      const opRole = 'operator';
      final profilePath = await ProfilePicManager.loadPathForRole(opRole, canonical);
      if (profilePath != null && !profilePath.startsWith('http')) {
        final remoteUrl = await FirebaseStorageService.uploadPhoto(
          profilePath,
          'operators/$uid/profile.jpg',
        );
        if (remoteUrl != null) {
          await ProfilePicManager.saveProfilePic(canonical, remoteUrl, role: opRole);
        }
      }
    } catch (e) {
      debugPrint('FirestoreSync: Operator profile pic upload failed: $e');
    }

    // 1. Farmers profile pictures
    try {
      final farmers = await appDatabase.getAllFarmers(canonical);
      for (final f in farmers) {
        if (f.photoPath != null && f.photoPath!.isNotEmpty && !f.photoPath!.startsWith('http')) {
          final remoteUrl = await FirebaseStorageService.uploadPhoto(
            f.photoPath!,
            'operators/$uid/farmers/${f.id}.jpg',
          );
          if (remoteUrl != null) {
            await appDatabase.updateFarmer(f.toCompanion(true).copyWith(photoPath: Value(remoteUrl)));
          }
        }
      }
    } catch (e) {
      debugPrint('FirestoreSync: Farmers image upload failed: $e');
    }

    // 2. Workers profile pictures
    try {
      final workers = await appDatabase.getAllWorkers(canonical);
      for (final w in workers) {
        if (w.photoPath != null && w.photoPath!.isNotEmpty && !w.photoPath!.startsWith('http')) {
          final remoteUrl = await FirebaseStorageService.uploadPhoto(
            w.photoPath!,
            'operators/$uid/workers/${w.id}.jpg',
          );
          if (remoteUrl != null) {
            await appDatabase.updateWorker(w.toCompanion(true).copyWith(photoPath: Value(remoteUrl)));
          }
        }
      }
    } catch (e) {
      debugPrint('FirestoreSync: Workers image upload failed: $e');
    }

    // 3. Jobs pictures
    try {
      final jobs = await appDatabase.getAllJobs(canonical);
      for (final j in jobs) {
        if (j.photoPath != null && j.photoPath!.isNotEmpty && !j.photoPath!.startsWith('http')) {
          final remoteUrl = await FirebaseStorageService.uploadPhoto(
            j.photoPath!,
            'operators/$uid/jobs/${j.id}.jpg',
          );
          if (remoteUrl != null) {
            await appDatabase.updateJob(j.toCompanion(true).copyWith(photoPath: Value(remoteUrl)));
          }
        }
      }
    } catch (e) {
      debugPrint('FirestoreSync: Jobs image upload failed: $e');
    }

    // 4. MachineParts pictures
    try {
      final machineParts = await appDatabase.getAllMachineParts(canonical);
      for (final mp in machineParts) {
        if (mp.photoPath != null && mp.photoPath!.isNotEmpty && !mp.photoPath!.startsWith('http')) {
          final remoteUrl = await FirebaseStorageService.uploadPhoto(
            mp.photoPath!,
            'operators/$uid/machineParts/${mp.id}.jpg',
          );
          if (remoteUrl != null) {
            await appDatabase.update(appDatabase.machineParts).replace(
              mp.toCompanion(true).copyWith(photoPath: Value(remoteUrl)),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('FirestoreSync: MachineParts image upload failed: $e');
    }

    // 5. FasalInfo pictures (could be JSON array or single path string)
    try {
      final fasals = await appDatabase.getFasalForOperatorFarmers(canonical);
      for (final fasal in fasals) {
        if (fasal.photoPath == null || fasal.photoPath!.isEmpty) continue;
        
        List<String> paths;
        bool isJsonArray = false;
        try {
          paths = List<String>.from(jsonDecode(fasal.photoPath!));
          isJsonArray = true;
        } catch (_) {
          paths = [fasal.photoPath!];
        }

        bool updated = false;
        for (int i = 0; i < paths.length; i++) {
          final p = paths[i];
          if (p.isNotEmpty && !p.startsWith('http')) {
            final remoteUrl = await FirebaseStorageService.uploadPhoto(
              p,
              'operators/$uid/fasals/${fasal.id}_$i.jpg',
            );
            if (remoteUrl != null) {
              paths[i] = remoteUrl;
              updated = true;
            }
          }
        }

        if (updated) {
          final newPhotoPath = isJsonArray ? jsonEncode(paths) : paths.first;
          await appDatabase.updateFasalInfo(
            fasal.toCompanion(true).copyWith(photoPath: Value(newPhotoPath)),
          );
        }
      }
    } catch (e) {
      debugPrint('FirestoreSync: FasalInfo image upload failed: $e');
    }

    // 6. Deals voice notes
    try {
      final deals = await (appDatabase.select(appDatabase.deals)..where((d) => d.operatorPhone.equals(canonical))).get();
      for (final deal in deals) {
        if (deal.voiceNotePath != null && deal.voiceNotePath!.isNotEmpty && !deal.voiceNotePath!.startsWith('http')) {
          final remoteUrl = await FirebaseStorageService.uploadPhoto(
            deal.voiceNotePath!,
            'operators/$uid/deals_voice/${deal.id}.m4a',
          );
          if (remoteUrl != null) {
            await appDatabase.updateDeal(
              deal.toCompanion(true).copyWith(voiceNotePath: Value(remoteUrl)),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('FirestoreSync: Deals voice notes upload failed: $e');
    }
  }

  static Future<void> uploadOperatorData(String operatorPhone) async {

    final uid = FirebaseAuthService.currentUid;

    if (uid == null) {

      throw StateError('Sign in with phone before syncing.');

    }

    final opRef = _operatorDoc(uid);

    if (opRef == null) {

      throw StateError('Firestore not available.');

    }



    final canonical = normalizePhone(operatorPhone);

    // Upload local images first
    await uploadOperatorImages(canonical);

    final payload = await OperatorDataPayload.build(canonical);

    await opRef.set({

      'operatorPhone': canonical,

      'updatedAt': FieldValue.serverTimestamp(),

      'schemaVersion': OperatorDataPayload.schemaVersion,

    }, SetOptions(merge: true));



    for (final name in _collections) {

      final items = payload[name] as List<dynamic>? ?? [];

      final col = opRef.collection(name);

      for (final raw in items) {

        if (raw is! Map) continue;

        final map = Map<String, dynamic>.from(raw);

        final id = map['id']?.toString();

        if (id == null) continue;

        await col.doc(id).set(map, SetOptions(merge: true));

      }

    }

  }



  static Future<int> downloadOperatorData(String operatorPhone) async {

    final uid = FirebaseAuthService.currentUid;

    if (uid == null) {

      throw StateError('Sign in with phone before syncing.');

    }

    final opRef = _operatorDoc(uid);

    if (opRef == null) {

      throw StateError('Firestore not available.');

    }



    final canonical = normalizePhone(operatorPhone);

    var count = 0;

    for (final name in _collections) {

      final snap = await opRef.collection(name).get();

      for (final doc in snap.docs) {

        try {

          final merged = await OperatorDataPayload.upsertCloudEntity(

            name,

            doc.data(),

            canonical,

          );

          if (merged) count++;

        } catch (e) {

          debugPrint('FirestoreSync skip ${doc.id}: $e');

        }

      }

    }

    return count;

  }



  static Future<String> syncOperator(String operatorPhone) async {

    final canonical = normalizePhone(operatorPhone);

    final pulled = await downloadOperatorData(canonical);

    await uploadOperatorData(canonical);

    final msg = pulled > 0

        ? 'Synced: $pulled from cloud, local backup uploaded.'

        : 'Local data uploaded to cloud.';

    try {
      await NotificationService.instance.showNotification(
        id: 1001,
        title: 'Sync Complete',
        body: msg,
      );
    } catch (e) {
      debugPrint('Sync notification error: $e');
    }

    return msg;

  }

}

