import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uas/core/services/firestore_seeder_service.dart';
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
  final Set<String> _optimisticallyRemovedIds = {};

  LikedFilterCategory _selectedCategory = LikedFilterCategory.all;
  int _refreshSeed = 0;

  Future<void> _manualRefresh(String currentUid) async {
    _optimisticallyRemovedIds.clear();
    await FirestoreSeederService().ensureSeeded(currentUid);
    if (mounted) {
      setState(() => _refreshSeed++);
    }
  }

  int _countForCategory(
    List<LikedUserModel> users,
    LikedFilterCategory category,
  ) {
    switch (category) {
      case LikedFilterCategory.reallyIntoYou:
        return users.where((u) => u.isReallyIntoYou).length;
      case LikedFilterCategory.notes:
        return users.where((u) => u.note != null && u.note!.isNotEmpty).length;
      case LikedFilterCategory.all:
        return users.length;
      case LikedFilterCategory.nearby:
        return users.where((u) => u.isNearby).length;
      case LikedFilterCategory.recentlyActive:
        return users.where((u) => u.isRecentlyActive).length;
    }
  }

  List<LikedUserModel> _filterUsers(List<LikedUserModel> users) {
    switch (_selectedCategory) {
      case LikedFilterCategory.reallyIntoYou:
        return users.where((u) => u.isReallyIntoYou).toList();
      case LikedFilterCategory.notes:
        return users
            .where((u) => u.note != null && u.note!.isNotEmpty)
            .toList();
      case LikedFilterCategory.all:
        return users;
      case LikedFilterCategory.nearby:
        return users.where((u) => u.isNearby).toList();
      case LikedFilterCategory.recentlyActive:
        return users.where((u) => u.isRecentlyActive).toList();
    }
  }

  Future<void> _handleSwipe(LikedUserModel user, String action) async {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    if (currentUid == null) return;

    setState(() {
      _optimisticallyRemovedIds.add(user.id);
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
      setState(() {
        _optimisticallyRemovedIds.remove(user.id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memproses aksi: $e')),
      );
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
                          user.occupation,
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
                    style: const TextStyle(
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w600,
                    ),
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
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';

    if (currentUid.isEmpty) {
      return const Scaffold(
        backgroundColor: AppColors.backgroundLight,
        body: Center(child: Text('Silakan masuk terlebih dahulu.')),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: SafeArea(
        child: StreamBuilder<List<LikedUserModel>>(
          key: ValueKey<String>('${currentUid}_$_refreshSeed'),
          stream: _repository.watchIncomingLikes(currentUid),
          builder: (context, snapshot) {
            final isLoading =
                snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData;
            final allUsers = (snapshot.data ?? const <LikedUserModel>[])
                .where((u) => !_optimisticallyRemovedIds.contains(u.id))
                .toList();
            final mustSeeUsers = allUsers.where((u) => u.isMustSee).toList();
            final displayedUsers = _filterUsers(allUsers);

            return CustomScrollView(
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
                          onPressed: () => _manualRefresh(currentUid),
                          tooltip: 'Muat ulang',
                          icon: const Icon(Icons.refresh),
                        ),
                      ],
                    ),
                  ),
                ),
                if (!isLoading && mustSeeUsers.isNotEmpty)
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
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 10),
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
                        final count = _countForCategory(allUsers, category);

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
                if (isLoading)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primaryPink,
                      ),
                    ),
                  )
                else if (snapshot.hasError)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'Gagal memuat data Suka Kamu: ${snapshot.error}',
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
                            onPressed: () => _manualRefresh(currentUid),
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
            );
          },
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
            if (user.note != null && user.note!.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 15,
                      color: AppColors.primaryPink,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '"${user.note!}"',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.darkText,
                        ),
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
                        user.occupation,
                        style: const TextStyle(
                          color: AppColors.mutedText,
                          fontSize: 12.5,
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
