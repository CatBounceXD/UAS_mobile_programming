import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uas/features/profile/data/models/user_models.dart';

import '../models/discover_user_model.dart';

abstract class DiscoverRepository {
  Future<List<DiscoverUserModel>> fetchDiscoverProfiles({
    required UserModel currentUser,
    Set<String> excludedUserIds = const {},
  });
}

class FirestoreDiscoverRepository implements DiscoverRepository {
  final FirebaseFirestore _firestore;

  FirestoreDiscoverRepository({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  List<String> _toStringList(dynamic value) {
    if (value is List) {
      return value
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }

    if (value is String && value.trim().isNotEmpty) {
      return value
          .split(',')
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }

    return [];
  }

  int _calculateAge(dynamic dob) {
    DateTime? birthDate;

    if (dob is Timestamp) {
      birthDate = dob.toDate();
    } else if (dob is DateTime) {
      birthDate = dob;
    } else if (dob is String) {
      birthDate = DateTime.tryParse(dob);
    }

    if (birthDate == null) return 0;

    final today = DateTime.now();
    var age = today.year - birthDate.year;

    if (today.month < birthDate.month ||
        (today.month == birthDate.month && today.day < birthDate.day)) {
      age--;
    }

    return age;
  }

  @override
  Future<List<DiscoverUserModel>> fetchDiscoverProfiles({
    required UserModel currentUser,
    Set<String> excludedUserIds = const {},
  }) async {
    final currentInterests = _toStringList(currentUser.interests);
    final currentGoals = _toStringList(currentUser.datingGoals);

    final normalizedCurrentInterests = currentInterests
        .map((item) => item.trim().toLowerCase())
        .toSet();

    final normalizedCurrentGoals = currentGoals
        .map((item) => item.trim().toLowerCase())
        .toSet();

    final preferredGender = currentUser.interestedIn;

    final snapshot = await _firestore
        .collection('users')
        .where('onboardingCompleted', isEqualTo: true)
        .get();

    final results = <DiscoverUserModel>[];

    for (final doc in snapshot.docs) {
      if (doc.id == currentUser.uid || excludedUserIds.contains(doc.id)) {
        continue;
      }

      final data = doc.data();

      final name = data['name']?.toString().trim() ?? '';
      if (name.isEmpty) continue;

      if (preferredGender != 'Everyone' && preferredGender.isNotEmpty) {
        final candidateGender = data['gender']?.toString() ?? '';
        if (candidateGender != preferredGender) continue;
      }

      final interests = _toStringList(data['interests']);
      final goals = _toStringList(data['datingGoals']);
      final photos = _toStringList(data['photos']);

      final sharedInterests = interests.where((interest) {
        return normalizedCurrentInterests.contains(
          interest.trim().toLowerCase(),
        );
      }).toList();

      final sharedGoals = goals.where((goal) {
        return normalizedCurrentGoals.contains(
          goal.trim().toLowerCase(),
        );
      }).toList();

      final baseProfile = DiscoverUserModel(
        id: doc.id,
        name: name,
        age: _calculateAge(data['dob']),
        photos: photos,
        badges: interests.take(2).toList(),
        category: DiscoverCategory.recommended,
        isVerified: data['isVerified'] == true,
        isLiked: false,
      );

      results.add(baseProfile);

      if (sharedInterests.isNotEmpty) {
        results.add(
          baseProfile.copyWith(
            category: DiscoverCategory.similarInterests,
            badges: sharedInterests.take(2).toList(),
          ),
        );
      }

      if (sharedGoals.isNotEmpty) {
        results.add(
          baseProfile.copyWith(
            category: DiscoverCategory.sameGoals,
            badges: sharedGoals.take(2).toList(),
          ),
        );
      }
    }

    return results;
  }
}
