import 'package:cloud_firestore/cloud_firestore.dart';

class LikedUserModel {
  final String id;
  final String name;
  final int age;
  final String occupation;
  final String bio;
  final List<String> photos;
  final String likedAgo;
  final int distanceKm;
  final bool isVerified;
  final bool isMustSee;
  final bool isReallyIntoYou;
  final bool isNearby;
  final bool isRecentlyActive;
  final String? note;
  final String? superSwipeLabel;

  const LikedUserModel({
    required this.id,
    required this.name,
    required this.age,
    required this.occupation,
    required this.bio,
    required this.likedAgo,
    required this.distanceKm,
    this.photos = const [],
    this.isVerified = false,
    this.isMustSee = false,
    this.isReallyIntoYou = false,
    this.isNearby = false,
    this.isRecentlyActive = true,
    this.note,
    this.superSwipeLabel,
  });

  String get photoUrl => photos.isNotEmpty ? photos.first : '';

  factory LikedUserModel.fromFirestore({
    required String senderUid,
    required Map<String, dynamic> swipeData,
    required Map<String, dynamic> userData,
  }) {
    final Timestamp? createdAt = swipeData['createdAt'] as Timestamp?;
    final String action = (swipeData['action'] ?? '').toString();
    final String? noteText = swipeData['note']?.toString();

    final List<String> parsedPhotos = _extractPhotos(userData);
    final int parsedDistance = (userData['distanceKm'] as num?)?.toInt() ?? 3;
    final int parsedAge = _calculateAge(userData);

    final occupationText = (userData['occupation'] ?? userData['job'] ?? '')
        .toString()
        .trim();

    return LikedUserModel(
      id: senderUid,
      name: (userData['name'] ?? userData['displayName'] ?? 'Pengguna')
          .toString(),
      age: parsedAge,
      occupation: occupationText.isNotEmpty ? occupationText : 'Anggota BeeNee',
      bio: (userData['bio'] ?? '').toString(),
      photos: parsedPhotos,
      likedAgo: _formatLikedAgo(createdAt),
      distanceKm: parsedDistance,
      isVerified: userData['isVerified'] == true,
      isMustSee: userData['isMustSee'] == true || action == 'super_like',
      isReallyIntoYou:
          action == 'super_like' || userData['isReallyIntoYou'] == true,
      isNearby: parsedDistance <= 10,
      isRecentlyActive: userData['isOnline'] == true || createdAt != null,
      note: (noteText != null && noteText.trim().isNotEmpty)
          ? noteText.trim()
          : null,
      superSwipeLabel: action == 'super_like' ? 'Mengirim SuperSwipe' : null,
    );
  }

  static int _calculateAge(Map<String, dynamic> userData) {
    final rawDob = userData['dob'];
    DateTime? birthDate;

    if (rawDob is Timestamp) {
      birthDate = rawDob.toDate();
    } else if (rawDob is DateTime) {
      birthDate = rawDob;
    } else if (rawDob is String) {
      birthDate = DateTime.tryParse(rawDob);
    }

    if (birthDate != null) {
      final today = DateTime.now();
      var age = today.year - birthDate.year;
      if (today.month < birthDate.month ||
          (today.month == birthDate.month && today.day < birthDate.day)) {
        age--;
      }
      return age < 18 ? 18 : age;
    }

    return (userData['age'] as num?)?.toInt() ?? 20;
  }

  static List<String> _extractPhotos(Map<String, dynamic> userData) {
    final rawPhotos = userData['photos'];
    if (rawPhotos is List) {
      return rawPhotos
          .map((item) => item?.toString().trim() ?? '')
          .where((item) => item.isNotEmpty)
          .toList();
    }
    final singlePhoto = (userData['photoUrl'] ?? userData['avatarUrl'] ?? '')
        .toString()
        .trim();
    if (singlePhoto.isNotEmpty) {
      return [singlePhoto];
    }
    return const [];
  }

  static String _formatLikedAgo(Timestamp? timestamp) {
    if (timestamp == null) return 'Baru saja';
    final diff = DateTime.now().difference(timestamp.toDate());
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m lalu';
    if (diff.inHours < 24) return '${diff.inHours}j lalu';
    if (diff.inDays == 1) return 'Kemarin';
    return '${diff.inDays}h lalu';
  }
}
