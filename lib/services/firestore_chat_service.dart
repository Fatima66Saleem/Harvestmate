import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';

import '../db/database.dart';
import '../db/database_instance.dart';
import '../utils/phone_normalize.dart';
import 'firebase_auth_service.dart';

class ChatMessage {
  final String id;
  final String senderPhone;
  final String receiverPhone;
  final String message;
  final String? photoPath;
  final String? voiceNotePath;
  final bool isRead;
  final DateTime? createdAt;

  ChatMessage({
    required this.id,
    required this.senderPhone,
    required this.receiverPhone,
    required this.message,
    this.photoPath,
    this.voiceNotePath,
    required this.isRead,
    this.createdAt,
  });
}

class FirestoreChatService {
  FirestoreChatService._();

  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static String _getChatId(String phone1, String phone2) {
    final list = [normalizePhone(phone1), normalizePhone(phone2)]..sort();
    return '${list[0]}_${list[1]}';
  }

  static ChatMessage _fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final createdAtRaw = data['createdAt'];
    DateTime? createdAt;
    if (createdAtRaw is Timestamp) {
      createdAt = createdAtRaw.toDate();
    } else if (createdAtRaw is String) {
      createdAt = DateTime.tryParse(createdAtRaw);
    }
    return ChatMessage(
      id: doc.id,
      senderPhone: data['senderPhone'] as String? ?? '',
      receiverPhone: data['receiverPhone'] as String? ?? '',
      message: data['message'] as String? ?? '',
      photoPath: data['photoPath'] as String?,
      voiceNotePath: data['voiceNotePath'] as String?,
      isRead: data['isRead'] as bool? ?? false,
      createdAt: createdAt,
    );
  }

  static ChatMessage _fromDrift(Message driftMsg) {
    return ChatMessage(
      id: driftMsg.id.toString(),
      senderPhone: driftMsg.senderPhone,
      receiverPhone: driftMsg.receiverPhone,
      message: driftMsg.message,
      photoPath: driftMsg.photoPath,
      voiceNotePath: driftMsg.voiceNotePath,
      isRead: driftMsg.isRead,
      createdAt: driftMsg.createdAt,
    );
  }

  static Stream<List<ChatMessage>> getChatStream(
      String myPhone, String otherPhone) async* {
    if (FirebaseAuthService.isSignedIn) {
      try {
        final chatId = _getChatId(myPhone, otherPhone);
        final stream = _db
            .collection('chats')
            .doc(chatId)
            .collection('messages')
            .orderBy('createdAt', descending: true)
            .snapshots()
            .map((snapshot) =>
                snapshot.docs.map((doc) => _fromFirestore(doc)).toList());

        await for (final list in stream) {
          yield list;
        }
      } catch (e) {
        debugPrint('Firestore chat stream error, falling back to local SQLite: $e');
        yield* appDatabase.watchChatMessages(myPhone, otherPhone).map(
            (list) => list.map((driftMsg) => _fromDrift(driftMsg)).toList());
      }
    } else {
      yield* appDatabase.watchChatMessages(myPhone, otherPhone).map(
          (list) => list.map((driftMsg) => _fromDrift(driftMsg)).toList());
    }
  }

  static Future<void> sendMessage({
    required String myPhone,
    required String otherPhone,
    required String message,
    String? photoPath,
    String? voiceNotePath,
  }) async {
    final senderNormalized = normalizePhone(myPhone);
    final receiverNormalized = normalizePhone(otherPhone);

    if (FirebaseAuthService.isSignedIn) {
      try {
        final chatId = _getChatId(myPhone, otherPhone);
        final ref = _db.collection('chats').doc(chatId).collection('messages').doc();

        final payload = {
          'id': ref.id,
          'senderPhone': senderNormalized,
          'receiverPhone': receiverNormalized,
          'message': message,
          'photoPath': photoPath,
          'voiceNotePath': voiceNotePath,
          'isRead': false,
          'createdAt': FieldValue.serverTimestamp(),
        };

        await ref.set(payload);
        return;
      } catch (e) {
        debugPrint('Firestore sendMessage failed, falling back to local SQLite: $e');
      }
    }

    // Local fallback
    await appDatabase.insertMessage(
      MessagesCompanion.insert(
        senderPhone: senderNormalized,
        receiverPhone: receiverNormalized,
        message: Value(message),
        photoPath: Value(photoPath),
        voiceNotePath: Value(voiceNotePath),
        isRead: const Value(false),
        createdAt: Value(DateTime.now()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  static Future<void> markAsRead(String myPhone, String otherPhone, String messageId) async {
    if (FirebaseAuthService.isSignedIn) {
      try {
        final chatId = _getChatId(myPhone, otherPhone);
        await _db
            .collection('chats')
            .doc(chatId)
            .collection('messages')
            .doc(messageId)
            .update({'isRead': true});
        return;
      } catch (e) {
        debugPrint('Firestore markAsRead failed, falling back to local SQLite: $e');
      }
    }

    final id = int.tryParse(messageId);
    if (id != null) {
      await appDatabase.markMessageAsRead(id);
    }
  }
}
