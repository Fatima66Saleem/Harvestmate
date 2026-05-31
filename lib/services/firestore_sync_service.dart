import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:flutter/foundation.dart';



import '../utils/operator_data_payload.dart';

import '../utils/phone_normalize.dart';

import 'firebase_auth_service.dart';

import 'firebase_bootstrap.dart';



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

    return pulled > 0

        ? 'Synced: $pulled from cloud, local backup uploaded.'

        : 'Local data uploaded to cloud.';

  }

}

