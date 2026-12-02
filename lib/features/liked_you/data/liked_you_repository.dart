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

  Future<List<LikedUserModel>> fetchIncomingLikes({
    required String currentUid,
    required Set<String> swipedUserIds,
    bool useDummyIfEmpty = true,
  }) async {
    final incomingSnapshot = await _firestore
        .collection('swipes')
        .where('toUid', isEqualTo: currentUid)
        .where('action', isEqualTo: 'like')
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

    if (results.isEmpty && useDummyIfEmpty) {
      return dummyLikedUsers
          .where((u) => !swipedUserIds.contains(u.id))
          .toList();
    }

    return results;
  }

  static final List<LikedUserModel> dummyLikedUsers = [
    const LikedUserModel(
      id: 'dummy_1',
      name: 'Nadia',
      age: 21,
      occupation: 'UI/UX Designer',
      bio: 'Suka ngopi sore, desain antarmuka, dan jalan kaki santai.',
      likedAgo: '12m lalu',
      distanceKm: 3,
      photos: [],
      isVerified: true,
      isMustSee: true,
      isReallyIntoYou: true,
      isNearby: true,
      isRecentlyActive: true,
      note: 'Profilmu menarik banget, salam kenal!',
      superSwipeLabel: 'Sent a SuperSwipe',
    ),
    const LikedUserModel(
      id: 'dummy_2',
      name: 'Raka',
      age: 23,
      occupation: 'Software Engineer',
      bio: 'Ngoprek aplikasi, main game santai, dan ngobrol panjang soal film.',
      likedAgo: '35m lalu',
      distanceKm: 5,
      photos: [],
      isVerified: true,
      isMustSee: true,
      isReallyIntoYou: false,
      isNearby: true,
      isRecentlyActive: true,
      note: null,
      superSwipeLabel: null,
    ),
    const LikedUserModel(
      id: 'dummy_3',
      name: 'Tari',
      age: 20,
      occupation: 'Mahasiswa',
      bio: 'Pecinta matcha latte, novel fiksi, dan tempat makan tersembunyi.',
      likedAgo: '1j lalu',
      distanceKm: 8,
      photos: [],
      isVerified: false,
      isMustSee: true,
      isReallyIntoYou: true,
      isNearby: true,
      isRecentlyActive: true,
      note: 'Suka banget sama vibe fotonya.',
      superSwipeLabel: 'Sent a SuperSwipe',
    ),
    const LikedUserModel(
      id: 'dummy_4',
      name: 'Dimas',
      age: 22,
      occupation: 'Product Analyst',
      bio: 'Suka lari pagi, fotografi jalanan, dan cari teman ngobrol asik.',
      likedAgo: '3j lalu',
      distanceKm: 14,
      photos: [],
      isVerified: false,
      isMustSee: false,
      isReallyIntoYou: false,
      isNearby: false,
      isRecentlyActive: false,
      note: null,
      superSwipeLabel: null,
    ),
  ];
}