import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uas/features/profile/data/models/user_models.dart';

final Provider<MatchService> matchServiceProvider = Provider<MatchService>((
  Ref ref,
) {
  final service = MatchService();
  ref.onDispose(service.dispose);
  return service;
});

class MatchService {
  final FirebaseFirestore _firestore;
  final Random _random;
  final StreamController<UserModel> _matchController =
      StreamController<UserModel>.broadcast();

  MatchService({
    FirebaseFirestore? firestore,
    Random? random,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _random = random ?? Random();

  Stream<UserModel> get onMatchStream => _matchController.stream;

  String buildMatchId(String uid1, String uid2) {
    return uid1.compareTo(uid2) < 0 ? '${uid1}_$uid2' : '${uid2}_$uid1';
  }

  Future<bool> swipeUser({
    required String fromUid,
    required String toUid,
    required String action,
    String? note,
  }) async {
    final swipeDocId = '${fromUid}_$toUid';
    final cleanNote = (note != null && note.trim().isNotEmpty)
        ? note.trim()
        : null;

    await _firestore.collection('swipes').doc(swipeDocId).set({
      'fromUid': fromUid,
      'toUid': toUid,
      'action': action,
      'note': ?cleanNote,
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (action != 'like') {
      return false;
    }

    final reciprocalDoc = await _firestore
        .collection('swipes')
        .doc('${toUid}_$fromUid')
        .get();
    final reciprocalAction = reciprocalDoc.data()?['action']?.toString();

    if (reciprocalDoc.exists && reciprocalAction == 'like') {
      await _createMatchAndNotify(fromUid: fromUid, toUid: toUid);
      return true;
    }

    final isDemoBot = toUid.startsWith('seed_user_');
    final isLuckyMatch = isDemoBot && _random.nextBool();

    if (isLuckyMatch) {
      unawaited(
        Future<void>.delayed(const Duration(seconds: 10), () async {
          await _firestore.collection('swipes').doc('${toUid}_$fromUid').set({
            'fromUid': toUid,
            'toUid': fromUid,
            'action': 'like',
            'createdAt': FieldValue.serverTimestamp(),
          });
          await _createMatchAndNotify(fromUid: fromUid, toUid: toUid);
        }),
      );
    }

    return false;
  }

  Future<void> _createMatchAndNotify({
    required String fromUid,
    required String toUid,
  }) async {
    final matchId = buildMatchId(fromUid, toUid);
    final sortedUsers = <String>[fromUid, toUid]..sort();

    await _firestore.collection('matches').doc(matchId).set(
      {
        'matchId': matchId,
        'users': sortedUsers,
        'createdAt': FieldValue.serverTimestamp(),
        'matchedAt': FieldValue.serverTimestamp(),
        'lastMessage': '',
        'lastMessageAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    final targetDoc = await _firestore.collection('users').doc(toUid).get();
    final targetData = targetDoc.data();
    if (targetDoc.exists && targetData != null && !_matchController.isClosed) {
      _matchController.add(UserModel.fromJson(targetData, targetDoc.id));
    }
  }

  Future<Set<String>> getSwipedUserIds(String currentUid) async {
    final snapshot = await _firestore
        .collection('swipes')
        .where('fromUid', isEqualTo: currentUid)
        .get();

    return snapshot.docs
        .map(
          (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
              doc.data()['toUid']?.toString() ?? '',
        )
        .where((String id) => id.isNotEmpty)
        .toSet();
  }

  void dispose() {
    _matchController.close();
  }
}
