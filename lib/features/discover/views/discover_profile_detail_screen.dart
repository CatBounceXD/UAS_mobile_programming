import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/features/auth/providers/auth_provider.dart';
import 'package:uas/features/profile/data/models/user_models.dart';
import 'package:uas/features/swipe/widgets/swipe_card_widgets.dart';

class DiscoverProfileDetailScreen extends ConsumerWidget {
  final String userId;

  const DiscoverProfileDetailScreen({
    required this.userId,
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(currentUserProfileProvider).value;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundLight,
        elevation: 0,
        title: const Text(
          'Detail Profil',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.darkText,
          ),
        ),
      ),
      body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future: FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryPink,
              ),
            );
          }

          final data = snapshot.data?.data();
          if (data == null) {
            return const Center(
              child: Text(
                'Profil pengguna tidak ditemukan.',
                style: TextStyle(color: AppColors.mutedText),
              ),
            );
          }

          final targetUser = UserModel.fromJson(
            data,
            snapshot.data!.id,
          );
          final normalizedUserInterests =
              (currentUser?.interests ?? const <String>[])
                  .map((e) => e.trim().toLowerCase())
                  .toSet();
          final normalizedUserGoals = (currentUser?.datingGoals ?? '')
              .split(',')
              .map((e) => e.trim().toLowerCase())
              .where((e) => e.isNotEmpty)
              .toSet();

          final sharedItems = <String>[
            ...targetUser.interests.where(
              (i) => normalizedUserInterests.contains(
                i.trim().toLowerCase(),
              ),
            ),
            ...targetUser.datingGoals
                .split(',')
                .map((g) => g.trim())
                .where(
                  (g) =>
                      g.isNotEmpty &&
                      normalizedUserGoals.contains(g.toLowerCase()),
                ),
          ];

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
              child: SwipeCandidateCard(
                user: targetUser,
                sharedItems: sharedItems,
                normalizedUserInterests: normalizedUserInterests,
                isPreview: true,
              ),
            ),
          );
        },
      ),
    );
  }
}
