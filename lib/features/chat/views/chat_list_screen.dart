import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/core/widgets/profile_photo_widget.dart';
import 'package:uas/features/chat/models/match_model.dart';
import 'package:uas/features/chat/repositories/chat_repository.dart';
import 'package:uas/features/chat/views/chat_room_screen.dart';
import 'package:uas/features/liked_you/views/liked_you_screen.dart';

class ChatScreen extends StatefulWidget {
  final VoidCallback? onNavigateToLikedYou;
  final VoidCallback? onNavigateToPeople;

  const ChatScreen({
    super.key,
    this.onNavigateToLikedYou,
    this.onNavigateToPeople,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ChatRepository _chatRepository = ChatRepository();
  final String _currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';

  final List<String> _filters = ['Semua', 'Aktif', 'Baru', 'Match Ulang'];
  String _selectedFilter = 'Semua';

  List<MatchModel> _applyFilter(List<MatchModel> matches) {
    switch (_selectedFilter) {
      case 'Aktif':
        return matches.where((m) => m.lastMessage.isNotEmpty).toList();
      case 'Baru':
        return matches.where((m) => m.lastMessage.isEmpty).toList();
      case 'Match Ulang':
        return [];
      case 'Semua':
      default:
        return matches;
    }
  }

  String _formatTime(DateTime? dateTime) {
    if (dateTime == null) return 'Baru saja';
    final diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inHours < 1) return '${diff.inMinutes}m lalu';
    if (diff.inDays < 1) return '${diff.inHours}j lalu';
    return '${diff.inDays}h lalu';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 12),
              child: Text(
                'Obrolan',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E1E1E),
                  letterSpacing: -0.5,
                ),
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final filter = _filters[index];
                  final isSelected = _selectedFilter == filter;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedFilter = filter),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.softPink : Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primaryPink
                              : Colors.grey.shade300,
                          width: isSelected ? 1.4 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isSelected) ...[
                            const Icon(
                              Icons.check,
                              size: 16,
                              color: AppColors.primaryPink,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Text(
                            filter,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? AppColors.primaryPink
                                  : const Color(0xFF4A4A4A),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _currentUid.isEmpty
                  ? const Center(child: Text('Silakan masuk terlebih dahulu.'))
                  : StreamBuilder<List<MatchModel>>(
                      stream: _chatRepository.getMatchesStream(_currentUid),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primaryPink,
                            ),
                          );
                        }

                        if (snapshot.hasError) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'Gagal memuat daftar match:\n${snapshot.error}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.redAccent),
                              ),
                            ),
                          );
                        }

                        final allMatches = snapshot.data ?? [];
                        final filteredMatches = _applyFilter(allMatches);

                        if (_selectedFilter == 'Match Ulang' &&
                            filteredMatches.isEmpty) {
                          return _buildEmptyRematchState();
                        }

                        return ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          children: [
                            _buildLikedYouBanner(),
                            const SizedBox(height: 18),
                            if (filteredMatches.isEmpty)
                              _buildEmptyMatchesState()
                            else
                              ...filteredMatches.map(
                                _buildMatchTile,
                              ),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLikedYouBanner() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (widget.onNavigateToLikedYou != null) {
          widget.onNavigateToLikedYou!();
        } else {
          Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const LikedYouScreen()),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF5FA),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFF6C6DF)),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryPink.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                color: AppColors.primaryPink,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.favorite,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Siap untuk obrolan baru?',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E1E1E),
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Lihat siapa saja yang menyukaimu',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF6E6E6E),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.primaryPink,
              size: 26,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMatchTile(MatchModel match) {
    final hasLastMessage = match.lastMessage.isNotEmpty;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => ChatRoomScreen(
              matchId: match.matchId,
              partnerId: match.partnerId,
              partnerName: match.partnerName,
              partnerPhotos: match.partnerPhotos,
              isPartnerVerified: match.isPartnerVerified,
            ),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            ProfileAvatarWidget(
              photos: match.partnerPhotos,
              fallbackName: match.partnerName,
              radius: 28,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          match.partnerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E1E1E),
                          ),
                        ),
                      ),
                      if (match.isPartnerVerified) ...[
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.verified,
                          size: 16,
                          color: AppColors.primaryPink,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hasLastMessage
                        ? match.lastMessage
                        : 'Kirim pesan pertama sekarang 💕',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: hasLastMessage
                          ? FontWeight.w400
                          : FontWeight.w600,
                      color: hasLastMessage
                          ? const Color(0xFF6E6E6E)
                          : AppColors.primaryPink,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _formatTime(match.lastMessageAt ?? match.createdAt),
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade500,
                  ),
                ),
                if (!hasLastMessage) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.softPink,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Baru',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryPink,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyMatchesState() {
    return Padding(
      padding: const EdgeInsets.only(top: 56),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: const BoxDecoration(
              color: AppColors.softPink,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.chat_bubble_outline_rounded,
              size: 36,
              color: AppColors.primaryPink,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Belum ada match di kategori ini',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1E1E1E),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Mulai swipe di tab Swipe atau balas suka di Suka Kamu\nuntuk memulai obrolan baru!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              color: Color(0xFF757575),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: widget.onNavigateToPeople,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryPink,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 13),
              shape: const StadiumBorder(),
            ),
            child: const Text(
              'Cari teman baru',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyRematchState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Belum ada obrolan kedaluwarsa',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E1E1E),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Sekarang waktunya menyapa orang-orang yang menunggumu membalas pesan.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF6E6E6E),
              ),
            ),
            const SizedBox(height: 22),
            ElevatedButton(
              onPressed: widget.onNavigateToPeople,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryPink,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 14,
                ),
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Cari teman baru',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
