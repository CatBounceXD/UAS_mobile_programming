import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uas/core/services/match_service.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/core/widgets/profile_photo_widget.dart';
import 'package:uas/features/auth/providers/auth_provider.dart';
import 'package:uas/features/profile/data/models/user_models.dart';

class HomeSwipeScreen extends ConsumerStatefulWidget {
  const HomeSwipeScreen({super.key});

  @override
  ConsumerState<HomeSwipeScreen> createState() => _HomeSwipeScreenState();
}

class _HomeSwipeScreenState extends ConsumerState<HomeSwipeScreen> {
  final CardSwiperController _swiperController = CardSwiperController();

  List<UserModel> _candidates = const [];
  bool _isLoading = true;
  bool _isSubmittingSwipe = false;
  String? _errorMessage;
  String? _loadedForUid;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final User? authUser = ref.read(authStateProvider).value;
      if (authUser != null && _loadedForUid != authUser.uid) {
        _loadCandidates(authUser.uid);
      } else if (authUser == null && mounted) {
        setState(() {
          _isLoading = false;
          _candidates = const [];
        });
      }
    });
  }

  @override
  void dispose() {
    _swiperController.dispose();
    super.dispose();
  }

  Future<void> _loadCandidates(String currentUid) async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _loadedForUid = currentUid;
    });

    try {
      final Set<String> swipedIds = await ref
          .read(matchServiceProvider)
          .getSwipedUserIds(currentUid);

      final currentUser = ref.read(currentUserProfileProvider).value;
      final preferredGender = currentUser?.interestedIn ?? 'Everyone';

      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('onboardingCompleted', isEqualTo: true)
          .get();

      final List<UserModel> filtered = snapshot.docs
          .where((doc) {
            final Map<String, dynamic> data = doc.data();
            final String docUid = doc.id;
            final String? fieldUid = data['uid']?.toString();
            final String resolvedUid = (fieldUid != null && fieldUid.isNotEmpty)
                ? fieldUid
                : docUid;

            if (resolvedUid == currentUid || docUid == currentUid) {
              return false;
            }
            if (swipedIds.contains(resolvedUid) || swipedIds.contains(docUid)) {
              return false;
            }

            final name = data['name']?.toString().trim() ?? '';
            if (name.isEmpty) {
              return false;
            }

            if (preferredGender != 'Everyone' && preferredGender.isNotEmpty) {
              final candidateGender = data['gender']?.toString() ?? '';
              if (candidateGender != preferredGender) {
                return false;
              }
            }

            return true;
          })
          .map((doc) {
            final Map<String, dynamic> data = doc.data();
            final String? fieldUid = data['uid']?.toString();
            final String resolvedUid = (fieldUid != null && fieldUid.isNotEmpty)
                ? fieldUid
                : doc.id;
            return UserModel.fromJson(data, resolvedUid);
          })
          .toList();

      if (!mounted) return;

      setState(() {
        _candidates = filtered;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat daftar profil: $e';
      });
    }
  }

  Future<void> _handleSwipeAction({
    required String currentUid,
    required UserModel targetUser,
    required String action,
  }) async {
    if (_isSubmittingSwipe) return;

    setState(() {
      _isSubmittingSwipe = true;
    });

    try {
      await ref
          .read(matchServiceProvider)
          .swipeUser(
            fromUid: currentUid,
            toUid: targetUser.uid,
            action: action,
          );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengirim aksi $action: $e'),
            backgroundColor: AppColors.accentCoral,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmittingSwipe = false;
        });
      }
    }
  }

  bool _onCardSwipe(
    String currentUid,
    int previousIndex,
    int? currentIndex,
    CardSwiperDirection direction,
  ) {
    if (previousIndex < 0 || previousIndex >= _candidates.length) {
      return true;
    }

    final UserModel swipedUser = _candidates[previousIndex];
    final String action = direction == CardSwiperDirection.right
        ? 'like'
        : 'pass';

    _handleSwipeAction(
      currentUid: currentUid,
      targetUser: swipedUser,
      action: action,
    );

    return true;
  }

  void _onCardsEnd() {
    if (!mounted) return;
    setState(() {
      _candidates = const [];
    });
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<User?> authAsync = ref.watch(authStateProvider);
    final AsyncValue<UserModel?> profileAsync = ref.watch(
      currentUserProfileProvider,
    );

    ref.listen<AsyncValue<User?>>(authStateProvider, (
      AsyncValue<User?>? previous,
      AsyncValue<User?> next,
    ) {
      final User? nextUser = next.value;
      if (nextUser != null && nextUser.uid != _loadedForUid) {
        _loadCandidates(nextUser.uid);
      } else if (nextUser == null && mounted) {
        setState(() {
          _loadedForUid = null;
          _candidates = const [];
          _isLoading = false;
        });
      }
    });

    final String? currentUid = profileAsync.value?.uid ?? authAsync.value?.uid;

    if (authAsync.isLoading && _isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.backgroundLight,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primaryPink),
        ),
      );
    }

    if (currentUid == null || currentUid.isEmpty) {
      return const Scaffold(
        backgroundColor: AppColors.backgroundLight,
        body: Center(
          child: Text(
            'Silakan masuk terlebih dahulu untuk melihat profil.',
            style: TextStyle(color: AppColors.darkText, fontSize: 16),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundLight,
        elevation: 0,
        title: const Text(
          'BeeNee',
          style: TextStyle(
            color: AppColors.primaryPink,
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : () => _loadCandidates(currentUid),
            icon: const Icon(Icons.refresh, color: AppColors.primaryPink),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: SafeArea(
        child: _buildBody(currentUid),
      ),
    );
  }

  Widget _buildBody(String currentUid) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryPink),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.darkText, fontSize: 15),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => _loadCandidates(currentUid),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryPink,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (_candidates.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.favorite_border,
                size: 56,
                color: AppColors.primaryPink,
              ),
              const SizedBox(height: 12),
              const Text(
                'Belum ada profil baru di sekitarmu',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.darkText,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Coba muat ulang beberapa saat lagi untuk melihat pengguna lain.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.mutedText, fontSize: 14),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: () => _loadCandidates(currentUid),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryPink,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.refresh),
                label: const Text('Muat Ulang'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: CardSwiper(
              controller: _swiperController,
              cardsCount: _candidates.length,
              numberOfCardsDisplayed: _candidates.length > 1 ? 2 : 1,
              onSwipe:
                  (
                    int previousIndex,
                    int? currentIndex,
                    CardSwiperDirection direction,
                  ) => _onCardSwipe(
                    currentUid,
                    previousIndex,
                    currentIndex,
                    direction,
                  ),
              onEnd: _onCardsEnd,
              cardBuilder:
                  (
                    BuildContext context,
                    int index,
                    int percentThresholdX,
                    int percentThresholdY,
                  ) {
                    return _SwipeProfileCard(user: _candidates[index]);
                  },
            ),
          ),
        ),
        _SwipeActionButtons(
          isDisabled: _isSubmittingSwipe || _candidates.isEmpty,
          onPass: () => _swiperController.swipe(CardSwiperDirection.left),
          onLike: () => _swiperController.swipe(CardSwiperDirection.right),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _SwipeProfileCard extends StatelessWidget {
  final UserModel user;

  const _SwipeProfileCard({
    required this.user,
  });

  List<String> _buildAttributeBadges() {
    final badges = <String>[];
    final combined = <String, dynamic>{
      ...user.aboutYou,
      ...user.moreAboutYou,
    };
    for (final entry in combined.entries) {
      if (entry.key == 'showGender') continue;
      final value = entry.value?.toString().trim() ?? '';
      if (value.isNotEmpty) {
        badges.add(value);
      }
    }
    return badges;
  }

  @override
  Widget build(BuildContext context) {
    final attributeBadges = _buildAttributeBadges();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.softPink, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x141E1E1E),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 360,
                width: double.infinity,
                child: ProfilePhotoWidget(
                  photos: user.photos,
                  fallbackName: user.name,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${user.name}, ${user.age}',
                            style: const TextStyle(
                              color: AppColors.darkText,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (user.isVerified)
                          const Icon(
                            Icons.verified,
                            color: AppColors.primaryPink,
                            size: 22,
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.work_outline,
                          size: 16,
                          color: AppColors.mutedText,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            user.occupation.isNotEmpty
                                ? user.occupation
                                : 'Anggota BeeNee',
                            style: const TextStyle(
                              color: AppColors.mutedText,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        Text(
                          '${user.distanceKm} km',
                          style: const TextStyle(
                            color: AppColors.mutedText,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    if (user.bio.trim().isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const Text(
                        'Tentang aku',
                        style: TextStyle(
                          color: AppColors.darkText,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user.bio,
                        style: const TextStyle(
                          color: AppColors.darkText,
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),
                    ],
                    if (user.interests.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const Text(
                        'Minat',
                        style: TextStyle(
                          color: AppColors.darkText,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: user.interests
                            .map(
                              (String item) => Chip(
                                label: Text(
                                  item,
                                  style: const TextStyle(
                                    color: AppColors.primaryPink,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                backgroundColor: AppColors.softPink,
                                side: BorderSide.none,
                              ),
                            )
                            .toList(),
                      ),
                    ],
                    if (attributeBadges.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const Text(
                        'Info dasar',
                        style: TextStyle(
                          color: AppColors.darkText,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: attributeBadges
                            .map(
                              (String item) => Chip(
                                label: Text(
                                  item,
                                  style: const TextStyle(
                                    color: AppColors.darkText,
                                    fontSize: 12.5,
                                  ),
                                ),
                                backgroundColor: Colors.grey.shade100,
                                side: BorderSide.none,
                              ),
                            )
                            .toList(),
                      ),
                    ],
                    if (user.prompts.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Prompt profil',
                        style: TextStyle(
                          color: AppColors.darkText,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...user.prompts.map(
                        (Map<String, String> promptMap) =>
                            _PromptTile(promptMap: promptMap),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PromptTile extends StatelessWidget {
  final Map<String, String> promptMap;

  const _PromptTile({
    required this.promptMap,
  });

  @override
  Widget build(BuildContext context) {
    final question = promptMap['question']?.trim() ?? '';
    final answer = promptMap['answer']?.trim() ?? '';

    if (question.isEmpty && answer.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.backgroundLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.softPink),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (question.isNotEmpty)
            Text(
              question,
              style: const TextStyle(
                color: AppColors.primaryPink,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          if (question.isNotEmpty && answer.isNotEmpty)
            const SizedBox(height: 4),
          if (answer.isNotEmpty)
            Text(
              answer,
              style: const TextStyle(
                color: AppColors.darkText,
                fontSize: 15,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
        ],
      ),
    );
  }
}

class _SwipeActionButtons extends StatelessWidget {
  final bool isDisabled;
  final VoidCallback onPass;
  final VoidCallback onLike;

  const _SwipeActionButtons({
    required this.isDisabled,
    required this.onPass,
    required this.onLike,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _ActionCircleButton(
          icon: Icons.close,
          iconColor: AppColors.darkText,
          backgroundColor: AppColors.cardSurface,
          borderColor: AppColors.softPink,
          onPressed: isDisabled ? null : onPass,
        ),
        const SizedBox(width: 28),
        _ActionCircleButton(
          icon: Icons.favorite,
          iconColor: Colors.white,
          backgroundColor: AppColors.primaryPink,
          borderColor: AppColors.primaryPink,
          onPressed: isDisabled ? null : onLike,
        ),
      ],
    );
  }
}

class _ActionCircleButton extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
  final Color borderColor;
  final VoidCallback? onPressed;

  const _ActionCircleButton({
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    required this.borderColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      shape: CircleBorder(
        side: BorderSide(color: borderColor, width: 1.5),
      ),
      elevation: 3,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: SizedBox(
          width: 60,
          height: 60,
          child: Icon(
            icon,
            color: iconColor,
            size: 28,
          ),
        ),
      ),
    );
  }
}
