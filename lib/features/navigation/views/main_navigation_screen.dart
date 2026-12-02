import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uas/core/services/firestore_seeder_service.dart';
import 'package:uas/core/services/local_storage_service.dart'; // <-- 1. Import ini ditambahkan
import 'package:uas/core/services/match_service.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/core/widgets/profile_photo_widget.dart';
import 'package:uas/features/auth/providers/auth_provider.dart';
import 'package:uas/features/chat/views/chat_list_screen.dart';
import 'package:uas/features/chat/views/chat_room_screen.dart';
import 'package:uas/features/discover/views/discover_screen.dart';
import 'package:uas/features/liked_you/views/liked_you_screen.dart';
import 'package:uas/features/profile/data/models/user_models.dart';
import 'package:uas/features/profile/views/profile_screen.dart';
import 'package:uas/features/swipe/views/home_swipe_screen.dart';

class MainNavigationScreen extends ConsumerStatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  ConsumerState<MainNavigationScreen> createState() =>
      _MainNavigationScreenState();
}

class _MainNavigationScreenState extends ConsumerState<MainNavigationScreen> {
  final LocalStorageService _localStorage = LocalStorageService();
  int _currentIndex = 0;
  StreamSubscription<UserModel>? _matchSubscription;
  bool _hasTriggeredAutoSeed = false;

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      const ProfileScreen(),
      const DiscoverScreen(),
      const HomeSwipeScreen(),
      const LikedYouScreen(),
      ChatScreen(
        onNavigateToPeople: () => setState(() => _currentIndex = 2),
        onNavigateToLikedYou: () => setState(() => _currentIndex = 3),
      ),
    ];

    _matchSubscription = ref
        .read(matchServiceProvider)
        .onMatchStream
        .listen(_showMatchPopup);
    _runInitialAutoSeed();
  }

  Future<void> _runInitialAutoSeed() async {
    if (_hasTriggeredAutoSeed) return;
    _hasTriggeredAutoSeed = true;
    final currentUser = ref.read(authStateProvider).value;
    if (currentUser != null) {
      await FirestoreSeederService().ensureSeeded(currentUser.uid);
    }
  }

  // <-- 2. Parameter diubah menjadi UserModel matchedUser
  Future<void> _showMatchPopup(UserModel matchedUser) async {
    final shouldNotify = await _localStorage.getNotifyMatches();
    if (!shouldNotify || !mounted) return;

    final currentUid = ref.read(authStateProvider).value?.uid ?? '';

    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.softPink,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'KAMU MATCH!',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                      color: AppColors.primaryPink,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ProfileAvatarWidget(
                  photos: matchedUser.photos,
                  fallbackName: matchedUser.name,
                  radius: 48,
                ),
                const SizedBox(height: 14),
                Text(
                  'Kamu dan ${matchedUser.name}, ${matchedUser.age} saling menyukai!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Kirim sapaan pertamamu sekarang juga.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      setState(() => _currentIndex = 4);
                      if (currentUid.isNotEmpty) {
                        final matchId = ref
                            .read(matchServiceProvider)
                            .buildMatchId(currentUid, matchedUser.uid);
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ChatRoomScreen(
                              matchId: matchId,
                              partnerId: matchedUser.uid,
                              partnerName: matchedUser.name,
                              partnerPhotos: matchedUser.photos,
                              isPartnerVerified: matchedUser.isVerified,
                            ),
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      shape: const StadiumBorder(),
                    ),
                    child: const Text(
                      'Mulai Chat',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _matchSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (int index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primaryPink,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profil',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.compass_calibration),
            label: 'Jelajah',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.local_fire_department),
            label: 'Swipe',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.favorite),
            label: 'Suka Kamu',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble),
            label: 'Obrolan',
          ),
        ],
      ),
    );
  }
}
