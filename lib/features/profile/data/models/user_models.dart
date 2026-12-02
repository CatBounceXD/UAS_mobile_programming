import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String email;
  final String name;
  final String gender;
  final String interestedIn;
  final String datingGoals;
  final DateTime dob;
  final List<String> photos;
  final bool isVerified;
  final bool onboardingCompleted;
  final String occupation;
  final int distanceKm;
  final List<String> interests;
  final String favInterest;
  final List<String> causes;
  final List<String> qualities;
  final List<Map<String, String>> prompts;
  final String bio;
  final Map<String, dynamic> aboutYou;
  final Map<String, dynamic> moreAboutYou;
  final List<String> languages;

  const UserModel({
    required this.uid,
    required this.name,
    required this.gender,
    required this.dob,
    required this.photos,
    this.email = '',
    this.interestedIn = 'Everyone',
    this.datingGoals = 'Relationship',
    this.isVerified = false,
    this.onboardingCompleted = false,
    this.occupation = 'Student',
    this.distanceKm = 3,
    this.interests = const [],
    this.favInterest = '',
    this.causes = const [],
    this.qualities = const [],
    this.prompts = const [],
    this.bio = '',
    this.aboutYou = const {},
    this.moreAboutYou = const {},
    this.languages = const [],
  });

  int get age {
    final now = DateTime.now();
    var years = now.year - dob.year;
    if (now.month < dob.month ||
        (now.month == dob.month && now.day < dob.day)) {
      years--;
    }
    return years < 18 ? 18 : years;
  }

  UserModel copyWith({
    String? uid,
    String? email,
    String? name,
    String? gender,
    String? interestedIn,
    String? datingGoals,
    DateTime? dob,
    List<String>? photos,
    bool? isVerified,
    bool? onboardingCompleted,
    String? occupation,
    int? distanceKm,
    List<String>? interests,
    String? favInterest,
    List<String>? causes,
    List<String>? qualities,
    List<Map<String, String>>? prompts,
    String? bio,
    Map<String, dynamic>? aboutYou,
    Map<String, dynamic>? moreAboutYou,
    List<String>? languages,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      name: name ?? this.name,
      gender: gender ?? this.gender,
      interestedIn: interestedIn ?? this.interestedIn,
      datingGoals: datingGoals ?? this.datingGoals,
      dob: dob ?? this.dob,
      photos: photos ?? this.photos,
      isVerified: isVerified ?? this.isVerified,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      occupation: occupation ?? this.occupation,
      distanceKm: distanceKm ?? this.distanceKm,
      interests: interests ?? this.interests,
      favInterest: favInterest ?? this.favInterest,
      causes: causes ?? this.causes,
      qualities: qualities ?? this.qualities,
      prompts: prompts ?? this.prompts,
      bio: bio ?? this.bio,
      aboutYou: aboutYou ?? this.aboutYou,
      moreAboutYou: moreAboutYou ?? this.moreAboutYou,
      languages: languages ?? this.languages,
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json, String id) {
    return UserModel(
      uid: id,
      email: json['email']?.toString() ?? '',
      name: json['name']?.toString() ?? 'User',
      gender: json['gender']?.toString() ?? 'Female',
      interestedIn: json['interestedIn']?.toString() ?? 'Everyone',
      datingGoals: json['datingGoals']?.toString() ?? 'Relationship',
      dob: (json['dob'] as Timestamp?)?.toDate() ?? DateTime(2003, 1, 1),
      photos: List<String>.from(json['photos'] ?? const <String>[]),
      isVerified: json['isVerified'] as bool? ?? false,
      onboardingCompleted: json['onboardingCompleted'] as bool? ?? false,
      occupation: json['occupation']?.toString() ?? 'Student',
      distanceKm: (json['distanceKm'] as num?)?.toInt() ?? 3,
      interests: List<String>.from(json['interests'] ?? const <String>[]),
      favInterest: json['favInterest']?.toString() ?? '',
      causes: List<String>.from(json['causes'] ?? const <String>[]),
      qualities: List<String>.from(json['qualities'] ?? const <String>[]),
      prompts:
          (json['prompts'] as List<dynamic>?)
              ?.map((dynamic p) => Map<String, String>.from(p as Map))
              .toList() ??
          const [],
      bio: json['bio']?.toString() ?? '',
      aboutYou: Map<String, dynamic>.from(json['aboutYou'] ?? const {}),
      moreAboutYou: Map<String, dynamic>.from(json['moreAboutYou'] ?? const {}),
      languages: List<String>.from(json['languages'] ?? const <String>[]),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'email': email,
      'name': name,
      'gender': gender,
      'interestedIn': interestedIn,
      'datingGoals': datingGoals,
      'dob': Timestamp.fromDate(dob),
      'photos': photos,
      'isVerified': isVerified,
      'onboardingCompleted': onboardingCompleted,
      'occupation': occupation,
      'distanceKm': distanceKm,
      'interests': interests,
      'favInterest': favInterest,
      'causes': causes,
      'qualities': qualities,
      'prompts': prompts,
      'bio': bio,
      'aboutYou': aboutYou,
      'moreAboutYou': moreAboutYou,
      'languages': languages,
    };
  }
}
