import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uas/core/services/match_service.dart';
import 'package:uas/features/auth/providers/auth_provider.dart';

import '../models/discover_user_model.dart';
import '../repositories/discover_repository.dart';
import '../widgets/discover_profile_card.dart';
import 'discover_profile_detail_screen.dart';

class DiscoverScreen extends ConsumerStatefulWidget {
  final DiscoverRepository? repository;

  const DiscoverScreen({
    super.key,
    this.repository,
  });

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  late final DiscoverRepository _repository;

  List<DiscoverUserModel> _profiles = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? FirestoreDiscoverRepository();
    _loadProfiles();
  }

  Future<void> _loadProfiles() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final authUser = await ref.read(authStateProvider.future);

      if (authUser == null) {
        throw Exception('Silakan login terlebih dahulu.');
      }

      final currentUser = await ref.read(currentUserProfileProvider.future);

      if (currentUser == null) {
        throw Exception('Profil kamu belum ditemukan.');
      }

      final matchService = ref.read(matchServiceProvider);
      final swipedUserIds = await matchService.getSwipedUserIds(authUser.uid);

      final data = await _repository.fetchDiscoverProfiles(
        currentUser: currentUser,
        excludedUserIds: swipedUserIds,
      );

      if (!mounted) return;

      setState(() {
        _profiles = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleLike(String id, {String action = 'like'}) async {
    final index = _profiles.indexWhere((item) => item.id == id);

    if (index == -1 || _profiles[index].isLiked) return;

    final authUser = await ref.read(authStateProvider.future);
    if (authUser == null) return;

    final previousProfile = _profiles[index];

    setState(() {
      _profiles[index] = previousProfile.copyWith(isLiked: true);
    });

    try {
      final isInstantMatch = await ref
          .read(matchServiceProvider)
          .swipeUser(
            fromUid: authUser.uid,
            toUid: id,
            action: action,
          );

      if (!mounted) return;
      if (action == 'super_like' && !isInstantMatch) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'SuperSwipe terkirim ke ${previousProfile.name}! ✨',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        final currentIndex = _profiles.indexWhere((item) => item.id == id);

        if (currentIndex != -1) {
          _profiles[currentIndex] = previousProfile;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyukai profil: $e'),
        ),
      );
    }
  }

  void _showDiscoverInfo(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return const Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Cara kerja rekomendasi',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Profil di halaman Jelajah dikelompokkan berdasarkan kesamaan '
                'minat, tujuan hubungan, dan preferensi profilmu.',
              ),
            ],
          ),
        );
      },
    );
  }

  List<DiscoverUserModel> _byCategory(
    DiscoverCategory category,
  ) {
    return _profiles.where((profile) => profile.category == category).toList();
  }

  Widget _buildSection({
    required BuildContext context,
    required String title,
    required DiscoverCategory category,
    String? subtitleNote,
  }) {
    final items = _byCategory(category);
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 24,
            ),
          ),
        ),

        if (subtitleNote != null) ...[
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    subtitleNote,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 16),

        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 12,
            ),
            child: Text(
              'Belum ada profil untuk kategori ini.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          SizedBox(
            height: 315,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, index) {
                final profile = items[index];

                return DiscoverProfileCard(
                  profile: profile,
                  onToggleLike: () => _toggleLike(profile.id),
                  onSuperSwipe: () =>
                      _toggleLike(profile.id, action: 'super_like'),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => DiscoverProfileDetailScreen(
                          userId: profile.id,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : _errorMessage != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 40,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _errorMessage!,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadProfiles,
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              )
            : RefreshIndicator(
                onRefresh: _loadProfiles,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(top: 16, bottom: 24),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Jelajah',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          IconButton(
                            onPressed: () => _showDiscoverInfo(context),
                            icon: const Icon(Icons.help_outline),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    _buildSection(
                      context: context,
                      title: 'Rekomendasi untukmu',
                      category: DiscoverCategory.recommended,
                      subtitleNote: 'Berdasarkan profil dan preferensimu',
                    ),

                    const SizedBox(height: 32),

                    _buildSection(
                      context: context,
                      title: 'Minat yang sama',
                      category: DiscoverCategory.similarInterests,
                    ),

                    const SizedBox(height: 32),

                    _buildSection(
                      context: context,
                      title: 'Tujuan hubungan yang sama',
                      category: DiscoverCategory.sameGoals,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
