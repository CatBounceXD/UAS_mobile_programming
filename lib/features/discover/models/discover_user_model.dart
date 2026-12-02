enum DiscoverCategory {
  recommended,
  similarInterests,
  sameGoals,
}

class DiscoverUserModel {
  final String id;
  final String name;
  final int age;
  final List<String> photos;
  final List<String> badges;
  final DiscoverCategory category;
  final bool isVerified;
  final bool isLiked;

  const DiscoverUserModel({
    required this.id,
    required this.name,
    required this.age,
    required this.photos,
    required this.badges,
    required this.category,
    this.isVerified = false,
    this.isLiked = false,
  });

  String? get photoUrl => photos.isNotEmpty ? photos.first : null;

  DiscoverUserModel copyWith({
    String? id,
    String? name,
    int? age,
    List<String>? photos,
    List<String>? badges,
    DiscoverCategory? category,
    bool? isVerified,
    bool? isLiked,
  }) {
    return DiscoverUserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      age: age ?? this.age,
      photos: photos ?? this.photos,
      badges: badges ?? this.badges,
      category: category ?? this.category,
      isVerified: isVerified ?? this.isVerified,
      isLiked: isLiked ?? this.isLiked,
    );
  }
}
