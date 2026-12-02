import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/liked_user_model.dart';

enum LikedFilterCategory {
  reallyIntoYou('Dengan catatan'),
  notes('Catatan profil'),
  all('Semua'),
  nearby('Di sekitarmu'),
  recentlyActive('Baru aktif');

  final String label;
  const LikedFilterCategory(this.label);
}

class LikedYouRepository {
  final FirebaseFirestore _firestore;
  final Map<String, Map<String, dynamic>> _userCache = {};

  LikedYouRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<List<LikedUserModel>> watchIncomingLikes(String currentUid) {
    return _firestore
        .collection('swipes')
        .where('toUid', isEqualTo: currentUid)
        .where('action', isEqualTo: 'like')
        .snapshots()
        .asyncMap((incomingSnapshot) async {
          final outgoingSnap = await _firestore
              .collection('swipes')
              .where('fromUid', isEqualTo: currentUid)
              .get();

          final swipedUserIds = outgoingSnap.docs
              .map((doc) => doc.data()['toUid']?.toString().trim() ?? '')
              .where((id) => id.isNotEmpty)
              .toSet();

          final results = <LikedUserModel>[];

          for (final swipeDoc in incomingSnapshot.docs) {
            final swipeData = swipeDoc.data();
            final fromUid = swipeData['fromUid']?.toString().trim() ?? '';

            if (fromUid.isEmpty ||
                fromUid == currentUid ||
                swipedUserIds.contains(fromUid)) {
              continue;
            }

            var userData = _userCache[fromUid];
            if (userData == null) {
              final userDoc = await _firestore
                  .collection('users')
                  .doc(fromUid)
                  .get();
              userData = userDoc.data();
              if (userDoc.exists && userData != null) {
                _userCache[fromUid] = userData;
              }
            }

            if (userData == null) continue;

            results.add(
              LikedUserModel.fromFirestore(
                senderUid: fromUid,
                swipeData: swipeData,
                userData: userData,
              ),
            );
          }

          return results;
        });
  }
}
