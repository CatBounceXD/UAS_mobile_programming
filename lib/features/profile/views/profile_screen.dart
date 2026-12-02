import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/core/widgets/profile_photo_widget.dart';
import 'package:uas/features/auth/providers/auth_provider.dart';
import 'package:uas/features/profile/data/models/user_models.dart';
import 'package:uas/features/profile/views/edit_profile_screen.dart';
import 'package:uas/features/profile/views/settings_screen.dart';
import 'package:uas/features/profile/widgets/photo_verification_sheet.dart';
import 'package:uas/features/profile/widgets/profile_preview_screen.dart';

int calculateProfileCompletion(UserModel user) {
  var score = 0;
  if (user.photos.isNotEmpty) score += 20;
  if (user.photos.length >= 3) score += 10;
  if (user.bio.trim().isNotEmpty) score += 15;
  if (user.interests.length >= 3) score += 15;
  if (user.favInterest.trim().isNotEmpty) score += 10;
  if (user.prompts.isNotEmpty) score += 15;
  if (user.occupation.trim().isNotEmpty || user.aboutYou.isNotEmpty) {
    score += 10;
  }
  if (user.isVerified) score += 5;
  return score.clamp(0, 100);
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  void _showProfileTips(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) {
        return const Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tips Profil Menarik di BeeNee',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.darkText,
                ),
              ),
              SizedBox(height: 10),
              Text(
                '• Unggah minimal 3 foto dengan pencahayaan jelas.\n'
                '• Pilih minat favorit agar muncul di bagian teratas profilmu.\n'
                '• Lakukan verifikasi foto untuk mendapatkan lencana centang pink.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.darkText,
                  height: 1.5,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentUserProfileProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundLight,
        elevation: 0,
        title: const Text(
          'Profil',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            color: AppColors.darkText,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () => _showProfileTips(context),
            tooltip: 'Tips Profil',
            icon: const Icon(
              Icons.help_outline_rounded,
              color: AppColors.darkText,
              size: 25,
            ),
          ),
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const SettingsScreen(),
                ),
              );
            },
            tooltip: 'Pengaturan',
            icon: const Icon(
              Icons.settings_outlined,
              color: AppColors.darkText,
              size: 25,
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: profileAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primaryPink),
        ),
        error: (err, _) => Center(
          child: Text('Gagal memuat profil: $err'),
        ),
        data: (user) {
          if (user == null) {
            return const Center(child: Text('Data profil tidak tersedia.'));
          }

          final completion = calculateProfileCompletion(user);

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 32),
            child: Column(
              children: [
                _ProfileIdentityHeader(
                  user: user,
                  completionPercent: completion,
                  onEditTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const EditProfileScreen(),
                      ),
                    );
                  },
                  onPreviewTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => ProfilePreviewScreen(user: user),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 22),
                _ProfileStrengthCard(
                  user: user,
                  completionPercent: completion,
                  onVerifyTap: () {
                    showModalBottomSheet<bool>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.white,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(26),
                        ),
                      ),
                      builder: (_) => PhotoVerificationSheet(user: user),
                    );
                  },
                  onEditProfileTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const EditProfileScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
                _ProfileQuickSummaryCard(user: user),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ProfileIdentityHeader extends StatelessWidget {
  final UserModel user;
  final int completionPercent;
  final VoidCallback onEditTap;
  final VoidCallback onPreviewTap;

  const _ProfileIdentityHeader({
    required this.user,
    required this.completionPercent,
    required this.onEditTap,
    required this.onPreviewTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            SizedBox(
              width: 124,
              height: 124,
              child: CircularProgressIndicator(
                value: completionPercent / 100,
                strokeWidth: 5,
                backgroundColor: AppColors.softPink,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.primaryPink,
                ),
              ),
            ),
            ProfileAvatarWidget(
              photos: user.photos,
              fallbackName: user.name,
              radius: 54,
            ),
            Positioned(
              bottom: -8,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryPink,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x26E91E63),
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  '$completionPercent%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                '${user.name}, ${user.age}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: AppColors.darkText,
                ),
              ),
            ),
            if (user.isVerified) ...[
              const SizedBox(width: 6),
              const Icon(
                Icons.verified_rounded,
                color: AppColors.primaryPink,
                size: 22,
              ),
            ],
          ],
        ),
        if (user.occupation.trim().isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            user.occupation,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.mutedText,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton.icon(
              onPressed: onEditTap,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 11,
                ),
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text(
                'Edit Profil',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: onPreviewTap,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryPink,
                side: const BorderSide(color: AppColors.primaryPink),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 11,
                ),
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.visibility_outlined, size: 18),
              label: const Text(
                'Pratinjau',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ProfileStrengthCard extends StatelessWidget {
  final UserModel user;
  final int completionPercent;
  final VoidCallback onVerifyTap;
  final VoidCallback onEditProfileTap;

  const _ProfileStrengthCard({
    required this.user,
    required this.completionPercent,
    required this.onVerifyTap,
    required this.onEditProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    final suggestions = <({String label, IconData icon, VoidCallback onTap})>[];

    if (!user.isVerified) {
      suggestions.add((
        label: 'Verifikasi foto profilmu',
        icon: Icons.verified_user_outlined,
        onTap: onVerifyTap,
      ));
    }
    if (user.photos.length < 3) {
      suggestions.add((
        label: 'Tambahkan minimal 3 foto profil',
        icon: Icons.add_photo_alternate_outlined,
        onTap: onEditProfileTap,
      ));
    }
    if (user.bio.trim().isEmpty) {
      suggestions.add((
        label: 'Tulis bio singkat tentang dirimu',
        icon: Icons.notes_rounded,
        onTap: onEditProfileTap,
      ));
    }
    if (user.favInterest.trim().isEmpty) {
      suggestions.add((
        label: 'Pilih minat favoritmu',
        icon: Icons.star_outline_rounded,
        onTap: onEditProfileTap,
      ));
    }
    if (user.prompts.isEmpty) {
      suggestions.add((
        label: 'Jawab minimal 1 prompt profil',
        icon: Icons.chat_bubble_outline_rounded,
        onTap: onEditProfileTap,
      ));
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.softPink, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Kekuatan Profil',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.darkText,
                  ),
                ),
              ),
              Text(
                '$completionPercent% lengkap',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryPink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: completionPercent / 100,
              minHeight: 7,
              backgroundColor: AppColors.softPink,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.primaryPink,
              ),
            ),
          ),
          if (suggestions.isEmpty) ...[
            const SizedBox(height: 12),
            const Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.primaryPink,
                  size: 19,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Profilmu sudah sangat lengkap dan siap menarik perhatian!',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.darkText,
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 12),
            ...suggestions
                .take(3)
                .map(
                  (item) => InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: item.onTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: const BoxDecoration(
                              color: AppColors.softPink,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              item.icon,
                              size: 17,
                              color: AppColors.primaryPink,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item.label,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.darkText,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.mutedText,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
          ],
        ],
      ),
    );
  }
}

class _ProfileQuickSummaryCard extends StatelessWidget {
  final UserModel user;

  const _ProfileQuickSummaryCard({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.softPink, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ringkasan Profil',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.darkText,
            ),
          ),
          const SizedBox(height: 12),
          _SummaryRow(
            icon: Icons.favorite_border_rounded,
            label: 'Tujuan Hubungan',
            value: user.datingGoals.trim().isNotEmpty
                ? user.datingGoals
                : 'Belum diatur',
          ),
          const Divider(height: 16),
          _SummaryRow(
            icon: Icons.star_border_rounded,
            label: 'Minat Favorit',
            value: user.favInterest.trim().isNotEmpty
                ? user.favInterest
                : 'Belum dipilih',
          ),
          const Divider(height: 16),
          _SummaryRow(
            icon: Icons.interests_outlined,
            label: 'Total Minat',
            value: '${user.interests.length} minat dipilih',
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 19, color: AppColors.primaryPink),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13.5,
            color: AppColors.mutedText,
            fontWeight: FontWeight.w500,
          ),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.darkText,
            ),
          ),
        ),
      ],
    );
  }
}
