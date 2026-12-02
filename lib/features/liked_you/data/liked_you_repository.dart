import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/liked_user_model.dart';

enum LikedFilterCategory {
  reallyIntoYou('Sangat tertarik'),
  notes('Dengan catatan'),
  all('Semua'),
  nearby('Di sekitarmu'),
  recentlyActive('Baru aktif');

  final String label;
  const LikedFilterCategory(this.label);
}

class LikedYouRepository {
  final FirebaseFirestore _firestore;

  LikedYouRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<List<LikedUserModel>> fetchIncomingLikes({
    required String currentUid,
    required Set<String> swipedUserIds,
  }) async {
    final incomingSnapshot = await _firestore
        .collection('swipes')
        .where('toUid', isEqualTo: currentUid)
        .where('action', whereIn: ['like', 'super_like'])
        .get();

    final List<LikedUserModel> results = [];

    for (final swipeDoc in incomingSnapshot.docs) {
      final swipeData = swipeDoc.data();
      final fromUid = swipeData['fromUid']?.toString().trim() ?? '';

      if (fromUid.isEmpty ||
          fromUid == currentUid ||
          swipedUserIds.contains(fromUid)) {
        continue;
      }

      final userDoc = await _firestore.collection('users').doc(fromUid).get();
      final userData = userDoc.data();
      if (!userDoc.exists || userData == null) {
        continue;
      }

      results.add(
        LikedUserModel.fromFirestore(
          senderUid: fromUid,
          swipeData: swipeData,
          userData: userData,
        ),
      );
    }

    return results;
  }
}
