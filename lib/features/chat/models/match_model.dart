import 'package:cloud_firestore/cloud_firestore.dart';

class MatchModel {
  final String matchId;
  final List<String> users;
  final String lastMessage;
  final String partnerId;
  final String partnerName;
  final DateTime? lastMessageAt;
  final DateTime? createdAt;
  final List<String> partnerPhotos;
  final bool isPartnerVerified;

  MatchModel({
    required this.matchId,
    required this.users,
    required this.lastMessage,
    required this.partnerId,
    required this.partnerName,
    this.lastMessageAt,
    this.createdAt,
    this.partnerPhotos = const [],
    this.isPartnerVerified = false,
  });

  factory MatchModel.fromFirestore({
    required DocumentSnapshot matchDoc,
    required String currentUid,
    Map<String, dynamic>? partnerData,
  }) {
    final data = (matchDoc.data() as Map<String, dynamic>?) ?? {};
    final usersList = List<String>.from(data['users'] ?? []);
    final otherUid = usersList.firstWhere(
      (id) => id != currentUid,
      orElse: () => '',
    );

    final List<String> resolvedPhotos = [];
    if (partnerData?['photos'] is List) {
      resolvedPhotos.addAll(
        List<String>.from(partnerData!['photos'])
            .where((e) => e.trim().isNotEmpty),
      );
    }
    final singlePhoto =
        (partnerData?['photoUrl'] ?? partnerData?['avatarUrl']) as String?;
    if (resolvedPhotos.isEmpty &&
        singlePhoto != null &&
        singlePhoto.trim().isNotEmpty) {
      resolvedPhotos.add(singlePhoto.trim());
    }

    return MatchModel(
      matchId: matchDoc.id,
      users: usersList,
      lastMessage: (data['lastMessage'] ?? '') as String,
      partnerId: otherUid,
      partnerName:
          (partnerData?['name'] ?? partnerData?['fullName'] ?? 'Pengguna')
              as String,
      lastMessageAt: (data['lastMessageAt'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      partnerPhotos: resolvedPhotos,
      isPartnerVerified: (partnerData?['isVerified'] ?? false) as bool,
    );
  }
}
