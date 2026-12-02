import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uas/core/services/match_service.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/features/auth/providers/auth_provider.dart';
import 'package:uas/features/chat/repositories/chat_repository.dart';
import 'package:uas/features/profile/data/models/user_models.dart';
import 'package:uas/features/swipe/widgets/swipe_card_widgets.dart';
import 'package:uas/features/swipe/widgets/swipe_filter_sheet.dart';

class HomeSwipeScreen extends ConsumerStatefulWidget {
  const HomeSwipeScreen({super.key});

  @override
  ConsumerState<HomeSwipeScreen> createState() => _HomeSwipeScreenState();
}

class _HomeSwipeScreenState extends ConsumerState<HomeSwipeScreen> {
  final CardSwiperController _swiperController = CardSwiperController();
  final ChatRepository _chatRepository = ChatRepository();

  List<UserModel> _allAvailableUsers = const [];
  List<UserModel> _candidates = const [];
  final Map<String, String> _draftNotes = {};
  final Map<String, Widget> _cardCache = {};

  SwipeFilterCriteria _filter = const SwipeFilterCriteria();
  bool _hasSyncedInitialPreference = false;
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
      if (!_hasSyncedInitialPreference && currentUser != null) {
        _filter = _filter.copyWith(
          interestedIn: currentUser.interestedIn.isNotEmpty
              ? currentUser.interestedIn
              : 'Everyone',
        );
        _hasSyncedInitialPreference = true;
      }

      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('onboardingCompleted', isEqualTo: true)
          .get();

      final List<UserModel> available = snapshot.docs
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
            return name.isNotEmpty;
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

      _allAvailableUsers = available;
      _applyFilterAndRebuildCache();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat daftar profil: $e';
      });
    }
  }

  void _applyFilterAndRebuildCache() {
    final normalizedSelectedInterests = _filter.selectedInterests
        .map((e) => e.trim().toLowerCase())
        .toSet();
    final targetGoal = _filter.datingGoal?.trim().toLowerCase();

    final filtered = _allAvailableUsers.where((candidate) {
      if (_filter.interestedIn != 'Everyone' &&
          _filter.interestedIn.isNotEmpty &&
          candidate.gender != _filter.interestedIn) {
        return false;
      }

      if (candidate.age < _filter.minAge || candidate.age > _filter.maxAge) {
        return false;
      }

      if (_filter.verifiedOnly && !candidate.isVerified) {
        return false;
      }

      if (normalizedSelectedInterests.isNotEmpty) {
        final candidateInterests = candidate.interests
            .map((e) => e.trim().toLowerCase())
            .toSet();
        if (candidateInterests
            .intersection(normalizedSelectedInterests)
            .isEmpty) {
          return false;
        }
      }

      if (targetGoal != null && targetGoal.isNotEmpty) {
        final candidateGoals = candidate.datingGoals
            .split(',')
            .map((e) => e.trim().toLowerCase())
            .toSet();
        if (!candidateGoals.contains(targetGoal)) {
          return false;
        }
      }

      return true;
    }).toList();

    _cardCache.clear();
    setState(() {
      _candidates = filtered;
      _isLoading = false;
    });
  }

  Future<void> _openFilterSheet() async {
    final currentUser = ref.read(currentUserProfileProvider).value;
    final result = await showModalBottomSheet<SwipeFilterCriteria>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SwipeFilterBottomSheet(
        initialFilter: _filter,
        availableUserInterests: currentUser?.interests ?? const [],
      ),
    );

    if (result != null && mounted) {
      _filter = result;
      _applyFilterAndRebuildCache();
    }
  }

  Future<void> _openNoteComposer(
    UserModel targetUser,
    String? promptQuestion,
  ) async {
    final savedText = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => NoteComposerBottomSheet(
        targetName: targetUser.name,
        initialNote: _draftNotes[targetUser.uid] ?? '',
        promptQuestion: promptQuestion,
      ),
    );

    if (savedText != null && mounted) {
      setState(() {
        _draftNotes[targetUser.uid] = savedText;
        _cardCache.remove(targetUser.uid);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Catatan disimpan! Geser ke kanan untuk mengirim Suka beserta catatan.',
          ),
        ),
      );
    }
  }

  Future<void> _confirmReportCandidate(
    String currentUid,
    UserModel targetUser,
  ) async {
    const reasons = [
      'Profil palsu atau spam',
      'Foto melanggar pedoman komunitas',
      'Bio atau teks tidak pantas',
      'Perilaku mencurigakan',
    ];

    final selectedReason = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) {
        return SimpleDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Laporkan ${targetUser.name}',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
          children: reasons
              .map(
                (reason) => SimpleDialogOption(
                  onPressed: () => Navigator.of(ctx).pop(reason),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(reason, style: const TextStyle(fontSize: 15)),
                  ),
                ),
              )
              .toList(),
        );
      },
    );

    if (selectedReason != null && mounted) {
      final matchId = ref
          .read(matchServiceProvider)
          .buildMatchId(currentUid, targetUser.uid);
      await _chatRepository.reportUser(
        reporterId: currentUid,
        reportedUserId: targetUser.uid,
        matchId: matchId,
        reason: selectedReason,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Laporan berhasil dikirim.')),
        );
        _swiperController.swipe(CardSwiperDirection.left);
      }
    }
  }

  Future<void> _handleSwipeAction({
    required String currentUid,
    required UserModel targetUser,
    required String action,
  }) async {
    if (_isSubmittingSwipe) return;

    final attachedNote = action == 'like'
        ? _draftNotes.remove(targetUser.uid)
        : null;
    if (action != 'like') {
      _draftNotes.remove(targetUser.uid);
    }
    _allAvailableUsers.removeWhere((u) => u.uid == targetUser.uid);
    _cardCache.remove(targetUser.uid);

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
            note: attachedNote,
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

  Widget _getOrBuildCardWidget(String currentUid, UserModel candidate) {
    final existing = _cardCache[candidate.uid];
    if (existing != null) return existing;

    final currentUser = ref.read(currentUserProfileProvider).value;
    final normalizedUserInterests = (currentUser?.interests ?? const <String>[])
        .map((e) => e.trim().toLowerCase())
        .toSet();
    final normalizedUserGoals = (currentUser?.datingGoals ?? '')
        .split(',')
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toSet();

    final sharedItems = <String>[
      ...candidate.interests.where(
        (i) => normalizedUserInterests.contains(i.trim().toLowerCase()),
      ),
      ...candidate.datingGoals
          .split(',')
          .map((g) => g.trim())
          .where(
            (g) =>
                g.isNotEmpty && normalizedUserGoals.contains(g.toLowerCase()),
          ),
    ];

    final widget = SwipeCandidateCard(
      user: candidate,
      sharedItems: sharedItems,
      normalizedUserInterests: normalizedUserInterests,
      draftNote: _draftNotes[candidate.uid],
      onOpenNoteSheet: (String? promptQuestion) =>
          _openNoteComposer(candidate, promptQuestion),
      onClearNote: () {
        setState(() {
          _draftNotes.remove(candidate.uid);
          _cardCache.remove(candidate.uid);
        });
      },
      onPass: () => _swiperController.swipe(CardSwiperDirection.left),
      onLike: () => _swiperController.swipe(CardSwiperDirection.right),
      onReport: () => _confirmReportCandidate(currentUid, candidate),
    );

    _cardCache[candidate.uid] = widget;
    return widget;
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
          _allAvailableUsers = const [];
          _cardCache.clear();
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

    final activeCount = _filter.activeFilterCount;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundLight,
        elevation: 0,
        title: const Text(
          'BeeNee',
          style: TextStyle(
            color: AppColors.primaryPink,
            fontWeight: FontWeight.w900,
            fontSize: 25,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  onPressed: _isLoading ? null : _openFilterSheet,
                  icon: const Icon(
                    Icons.tune_rounded,
                    color: AppColors.darkText,
                    size: 26,
                  ),
                  tooltip: 'Preferensi Pencarian',
                ),
                if (activeCount > 0)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.primaryPink,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$activeCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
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
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (_candidates.isEmpty) {
      return SwipeEmptyStateView(
        hasActiveFilters: _filter.hasSecondaryFilters,
        onResetFilters: () {
          _filter = SwipeFilterCriteria(interestedIn: _filter.interestedIn);
          _applyFilterAndRebuildCache();
        },
        onReload: () => _loadCandidates(currentUid),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
      child: CardSwiper(
        key: ValueKey<String>(
          '${_filter.hashCode}_${_candidates.length}_${_candidates.first.uid}',
        ),
        controller: _swiperController,
        cardsCount: _candidates.length,
        numberOfCardsDisplayed: _candidates.length > 1 ? 2 : 1,
        allowedSwipeDirection: const AllowedSwipeDirection.only(
          left: true,
          right: true,
        ),
        padding: EdgeInsets.zero,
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
              final candidate = _candidates[index];
              return Stack(
                fit: StackFit.expand,
                children: [
                  _getOrBuildCardWidget(currentUid, candidate),
                  SwipeDirectionOverlay(
                    percentThresholdX: percentThresholdX,
                  ),
                ],
              );
            },
      ),
    );
  }
}
