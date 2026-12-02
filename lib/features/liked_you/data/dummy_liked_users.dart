import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/liked_user_model.dart';

enum LikedFilterCategory {
  reallyIntoYou('Really into you'),
  notes('Notes'),
  all('All'),
  nearby('Nearby'),
  recentlyActive('Recently active');

  final String label;
  const LikedFilterCategory(this.label);
}

class LikedYouRepository {
  final FirebaseFirestore _firestore;

  LikedYouRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Mengambil daftar UID yang sudah pernah di-swipe oleh user aktif
  Future<Set<String>> getSwipedUserIds(String currentUid) async {
    final snapshot = await _firestore
        .collection('swipes')
        .where('fromUid', isEqualTo: currentUid)
        .get();

    final swipedIds = <String>{};
    for (final doc in snapshot.docs) {
      final toUid = doc.data()['toUid']?.toString();
      if (toUid != null && toUid.isNotEmpty) {
        swipedIds.add(toUid);
      }
    }
    return swipedIds;
  }

  /// Mengambil daftar user yang me-like currentUid dan belum di-swipe balik
  Future<List<LikedUserModel>> fetchIncomingLikes(String currentUid) async {
    final incomingSnapshot = await _firestore
        .collection('swipes')
        .where('toUid', isEqualTo: currentUid)
        .where('action', isEqualTo: 'like')
        .get();

    if (incomingSnapshot.docs.isEmpty) return [];

    final alreadySwipedIds = await getSwipedUserIds(currentUid);
    final List<LikedUserModel> results = [];

    for (final swipeDoc in incomingSnapshot.docs) {
      final swipeData = swipeDoc.data();
      final fromUid = swipeData['fromUid']?.toString() ?? '';

      // Lewati jika kosong atau sudah di-swipe balik oleh currentUid
      if (fromUid.isEmpty || alreadySwipedIds.contains(fromUid)) {
        continue;
      }

      final userDoc = await _firestore.collection('users').doc(fromUid).get();
      if (!userDoc.exists || userDoc.data() == null) {
        continue;
      }

      results.add(
        LikedUserModel.fromFirestore(
          senderUid: fromUid,
          swipeData: swipeData,
          userData: userDoc.data()!,
        ),
      );
    }

    return results;
  }
}