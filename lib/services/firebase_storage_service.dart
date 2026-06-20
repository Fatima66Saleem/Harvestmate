import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'firebase_bootstrap.dart';

/// Service to handle file uploads to Firebase Storage.
class FirebaseStorageService {
  FirebaseStorageService._();

  static FirebaseStorage? get _storage =>
      FirebaseBootstrap.isReady ? FirebaseStorage.instance : null;

  /// Uploads a local file to the specified remote path in Firebase Storage.
  /// Returns the public HTTPS download URL on success, or null on failure.
  static Future<String?> uploadPhoto(String localPath, String remotePath) async {
    final storage = _storage;
    if (storage == null) {
      debugPrint('FirebaseStorageService.uploadPhoto: Firebase not ready.');
      return null;
    }

    final file = File(localPath);
    if (!await file.exists()) {
      debugPrint('FirebaseStorageService.uploadPhoto: file does not exist at $localPath');
      return null;
    }

    try {
      final ref = storage.ref().child(remotePath);
      // Set metadata to specify content type as image
      final metadata = SettableMetadata(contentType: 'image/jpeg');
      final uploadTask = ref.putFile(file, metadata);
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();
      debugPrint('FirebaseStorageService.uploadPhoto: uploaded $localPath to $remotePath -> $downloadUrl');
      return downloadUrl;
    } catch (e, st) {
      debugPrint('FirebaseStorageService.uploadPhoto error: $e\n$st');
      return null;
    }
  }
}
