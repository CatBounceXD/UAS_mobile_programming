import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uas/core/services/match_service.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/core/widgets/profile_photo_widget.dart';
import 'package:uas/features/discover/views/discover_profile_detail_screen.dart';

import '../data/liked_you_repository.dart';
import '../models/liked_user_model.dart';

class LikedYouScreen extends ConsumerStatefulWidget {
  const LikedYouScreen({super.key});

  @override
  ConsumerState<LikedYouScreen> createState() => _LikedYouScreenState();
}

class _LikedYouScreenState extends ConsumerState<LikedYouScreen> {
  final LikedYouRepository _repository = LikedYouRepository();

  List<LikedUserModel> _users = [];
  bool _isLoading = true;
  String? _errorMessage;
  LikedFilterCategory _selectedCategory = LikedFilterCategory.all;

  @override
  void initState() {
    super.initState();
    _loadLikedUsers();
  }

  Future<void> _loadLikedUsers() async {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    if (currentUid == null) {
      if (!mounted) return;
      setState(() {
        _users = [];
        _isLoading = false;
        _errorMessage = 'Silakan masuk terlebih dahulu.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final swipedIds = await ref
          .read(matchServiceProvider)
          .getSwipedUserIds(currentUid);

      final fetched = await _repository.fetchIncomingLikes(
        currentUid: currentUid,
        swipedUserIds: swipedIds,
      );

      if (!mounted) return;
      setState(() {
        _users = fetched;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat data Suka Kamu: $e';
      });
    }
  }

  int _countForCategory(LikedFilterCategory category) {
    switch (category) {
      case LikedFilterCategory.reallyIntoYou:
        return _users.where((u) => u.isReallyIntoYou).length;
      case LikedFilterCategory.notes:
        return _users.where((u) => u.note != null && u.note!.isNotEmpty).length;
      case LikedFilterCategory.all:
        return _users.length;
      case LikedFilterCategory.nearby:
        return _users.where((u) => u.isNearby).length;
      case LikedFilterCategory.recentlyActive:
        return _users.where((u) => u.isRecentlyActive).length;
    }
  }

  List<LikedUserModel> get _filteredUsers {
    switch (_selectedCategory) {
      case LikedFilterCategory.reallyIntoYou:
        return _users.where((u) => u.isReallyIntoYou).toList();
      case LikedFilterCategory.notes:
        return _users
            .where((u) => u.note != null && u.note!.isNotEmpty)
            .toList();
      case LikedFilterCategory.all:
        return _users;
      case LikedFilterCategory.nearby:
        return _users.where((u) => u.isNearby).toList();
      case LikedFilterCategory.recentlyActive:
        return _users.where((u) => u.isRecentlyActive).toList();
    }
  }

  Future<void> _handleSwipe(LikedUserModel user, String action) async {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    if (currentUid == null) return;

    setState(() {
      _users.removeWhere((item) => item.id == user.id);
    });

    try {
      await ref
          .read(matchServiceProvider)
          .swipeUser(
            fromUid: currentUid,
            toUid: user.id,
            action: action,
          );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memproses aksi: $e')),
      );
      await _loadLikedUsers();
    }
  }

  void _openUserDetail(LikedUserModel user) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ProfileAvatarWidget(
                    photos: user.photos,
                    fallbackName: user.name,
                    radius: 30,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${user.name}, ${user.age}',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${user.occupation} • ${user.distanceKm} km dari sini',
                          style: const TextStyle(color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              DiscoverProfileDetailScreen(userId: user.id),
                        ),
                      );
                    },
                    child: const Text(
                      'Profil penuh',
                      style: TextStyle(
                        color: AppColors.primaryPink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              if (user.note != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.softPink,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '"${user.note!}"',
                    style: const TextStyle(fontStyle: FontStyle.italic),
                  ),
                ),
              ],
              if (user.bio.trim().isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  user.bio,
                  style: const TextStyle(fontSize: 14, height: 1.4),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        _handleSwipe(user, 'pass');
                      },
                      icon: const Icon(Icons.close),
                      label: const Text('Lewati'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryPink,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        _handleSwipe(user, 'like');
                      },
                      icon: const Icon(Icons.favorite),
                      label: const Text('Suka Balik'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final mustSeeUsers = _users.where((u) => u.isMustSee).toList();
    final displayedUsers = _filteredUsers;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Suka Kamu',
                            style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Lihat siapa yang menyukaimu dan balas suka untuk langsung match.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _loadLikedUsers,
                      tooltip: 'Muat ulang',
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
              ),
            ),
            if (!_isLoading && mustSeeUsers.isNotEmpty)
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'Profil pilihan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 155,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        scrollDirection: Axis.horizontal,
                        itemCount: mustSeeUsers.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (context, index) {
                          final item = mustSeeUsers[index];
                          return _MustSeeCard(
                            user: item,
                            onTap: () => _openUserDetail(item),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                ),
              ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 42,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: LikedFilterCategory.values.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final category = LikedFilterCategory.values[index];
                    final isSelected = category == _selectedCategory;
                    final count = _countForCategory(category);

                    return InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        setState(() => _selectedCategory = category);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.softPink
                              : AppColors.cardSurface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primaryPink
                                : Colors.black12,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isSelected) ...[
                              const Icon(
                                Icons.check,
                                size: 15,
                                color: AppColors.primaryPink,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              '${category.label} • $count',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? AppColors.primaryPink
                                    : AppColors.darkText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 14)),
            if (_isLoading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primaryPink,
                  ),
                ),
              )
            else if (_errorMessage != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.mutedText),
                    ),
                  ),
                ),
              )
            else if (displayedUsers.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Belum ada profil pada kategori ini.',
                        style: TextStyle(color: AppColors.mutedText),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _loadLikedUsers,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primaryPink,
                        ),
                        child: const Text('Muat ulang data'),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverList.separated(
                  itemCount: displayedUsers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    final user = displayedUsers[index];
                    return _FeedProfileCard(
                      user: user,
                      onTapDetail: () => _openUserDetail(user),
                      onPass: () => _handleSwipe(user, 'pass'),
                      onLike: () => _handleSwipe(user, 'like'),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MustSeeCard extends StatelessWidget {
  final LikedUserModel user;
  final VoidCallback onTap;

  const _MustSeeCard({required this.user, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 132,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.softPink,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.black12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: ProfileAvatarWidget(
                photos: user.photos,
                fallbackName: user.name,
                radius: 32,
              ),
            ),
            Text(
              '${user.name}, ${user.age}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeedProfileCard extends StatelessWidget {
  final LikedUserModel user;
  final VoidCallback onTapDetail;
  final VoidCallback onPass;
  final VoidCallback onLike;

  const _FeedProfileCard({
    required this.user,
    required this.onTapDetail,
    required this.onPass,
    required this.onLike,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTapDetail,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.softPink,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.black12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (user.superSwipeLabel != null)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star,
                      size: 15,
                      color: AppColors.primaryPink,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      user.superSwipeLabel!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ProfilePhotoWidget(
              photos: user.photos,
              fallbackName: user.name,
              width: double.infinity,
              height: 185,
              borderRadius: BorderRadius.circular(14),
              fit: BoxFit.cover,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              '${user.name}, ${user.age}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (user.isVerified) ...[
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.verified,
                              size: 17,
                              color: AppColors.primaryPink,
                            ),
                          ],
                        ],
                      ),
                      Text(
                        '${user.occupation} • ${user.distanceKm} km dari sini',
                        style: const TextStyle(
                          color: AppColors.mutedText,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: onPass,
                      tooltip: 'Lewati',
                      icon: const Icon(Icons.close, color: AppColors.mutedText),
                    ),
                    IconButton(
                      onPressed: onLike,
                      tooltip: 'Suka balik',
                      icon: const Icon(
                        Icons.favorite,
                        color: AppColors.primaryPink,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
