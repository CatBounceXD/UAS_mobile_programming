import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/match_model.dart';
import '../models/message_model.dart';

class ChatRepository {
  final FirebaseFirestore _firestore;

  ChatRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<List<MatchModel>> getMatchesStream(String currentUid) {
    return _firestore
        .collection('matches')
        .where('users', arrayContains: currentUid)
        .snapshots()
        .asyncMap((snapshot) async {
          final List<MatchModel> matches = [];

          for (final doc in snapshot.docs) {
            final data = doc.data();
            final usersList = List<String>.from(data['users'] ?? []);
            final partnerId = usersList.firstWhere(
              (uid) => uid != currentUid,
              orElse: () => '',
            );

            Map<String, dynamic>? partnerData;
            if (partnerId.isNotEmpty) {
              final userDoc = await _firestore
                  .collection('users')
                  .doc(partnerId)
                  .get();
              partnerData = userDoc.data();
            }

            matches.add(
              MatchModel.fromFirestore(
                matchDoc: doc,
                currentUid: currentUid,
                partnerData: partnerData,
              ),
            );
          }

          matches.sort((a, b) {
            final timeA = a.lastMessageAt ?? a.createdAt ?? DateTime(2000);
            final timeB = b.lastMessageAt ?? b.createdAt ?? DateTime(2000);
            return timeB.compareTo(timeA);
          });

          return matches;
        });
  }

  Stream<List<MessageModel>> getMessagesStream(String matchId) {
    return _firestore
        .collection('matches')
        .doc(matchId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map(MessageModel.fromFirestore).toList(),
        );
  }

  Future<void> sendMessage({
    required String matchId,
    required String senderId,
    required String partnerId,
    required String partnerName,
    required String text,
    String type = 'text',
    String? imageBase64,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty && (imageBase64 == null || imageBase64.isEmpty)) return;

    final matchRef = _firestore.collection('matches').doc(matchId);
    final messagesRef = matchRef.collection('messages');

    final previewText = type == 'image'
        ? '📷 Mengirim foto'
        : (type == 'sticker' ? '✨ Stiker $trimmed' : trimmed);

    await messagesRef.add({
      'senderId': senderId,
      'text': trimmed,
      'type': type,
      'imageBase64': ?imageBase64,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await matchRef.update({
      'lastMessage': previewText,
      'lastMessageAt': FieldValue.serverTimestamp(),
    });

    if (partnerId.startsWith('seed_user_')) {
      Timer(const Duration(seconds: 2), () async {
        final replyText = _generateAutoReply(trimmed, type);

        await messagesRef.add({
          'senderId': partnerId,
          'text': replyText,
          'type': 'text',
          'createdAt': FieldValue.serverTimestamp(),
        });

        await matchRef.update({
          'lastMessage': replyText,
          'lastMessageAt': FieldValue.serverTimestamp(),
        });
      });
    }
  }

  Future<void> unmatchUser(String matchId) async {
    final matchRef = _firestore.collection('matches').doc(matchId);
    final messagesSnap = await matchRef.collection('messages').get();
    for (final doc in messagesSnap.docs) {
      await doc.reference.delete();
    }
    await matchRef.delete();
  }

  Future<void> reportUser({
    required String reporterId,
    required String reportedUserId,
    required String matchId,
    required String reason,
  }) async {
    await _firestore.collection('reports').add({
      'reporterId': reporterId,
      'reportedUserId': reportedUserId,
      'matchId': matchId,
      'reason': reason,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await unmatchUser(matchId);
  }

  String _generateAutoReply(String incomingText, String type) {
    if (type == 'image') {
      return 'Wah fotonya keren banget! 📸✨';
    }
    if (type == 'sticker') {
      return 'Lucu banget stikernya! 🥰💕';
    }

    final lower = incomingText.toLowerCase();
    if (lower.contains('hai') ||
        lower.contains('halo') ||
        lower.contains('hi')) {
      return 'Hai juga! Senang banget kita match 💕 Lagi sibuk apa nih?';
    } else if (lower.contains('lagi apa') || lower.contains('lg apa')) {
      return 'Lagi santai aja nih sambil dengerin lagu, kalau kamu? 😊';
    } else if (lower.contains('stay') ||
        lower.contains('tinggal') ||
        lower.contains('domisili')) {
      return 'Aku di sekitar Jakarta nih, kalau kamu di daerah mana?';
    } else if (lower.contains('kopi') ||
        lower.contains('brunch') ||
        lower.contains('jalan') ||
        lower.contains('ketemu')) {
      return 'Boleh banget! Kapan nih kita atur waktunya? ✨';
    }

    final replies = [
      'Haha iya bener banget! Ceritain lebih banyak dong 😄',
      'Wah seru juga ya! Aku setuju sama kamu 💕',
      'Salam kenal ya! Senang bisa ngobrol sama kamu 😊',
      'Boleh tuh, aku juga suka banget hal itu!',
    ];
    return replies[Random().nextInt(replies.length)];
  }
}
