import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/features/auth/providers/auth_provider.dart';
import 'package:uas/features/profile/data/models/user_models.dart';
import 'package:uas/features/profile/data/onboarding_templates.dart';
import 'package:uas/features/profile/views/edit_profile_screen.dart';
import 'package:uas/features/profile/widgets/profile_view_widgets.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  String _resolveGenderLabel(String rawGender) {
    return OnboardingTemplates.genderOptions[rawGender] ?? rawGender;
  }

  String _resolveInterestedInLabel(String rawInterestedIn) {
    if (rawInterestedIn == 'Everyone') return 'Semua orang';
    return OnboardingTemplates.interestedInOptions[rawInterestedIn] ??
        rawInterestedIn;
  }

  void _openEditProfile(BuildContext context, UserModel user) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EditProfileScreen(user: user),
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Keluar dari akun?',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: const Text(
            'Kamu perlu masuk kembali untuk melihat match dan obrolanmu.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await ref.read(authRepositoryProvider).signOut();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProfileProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: SafeArea(
        child: userAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primaryPink),
          ),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Gagal memuat profil: $e',
                textAlign: TextAlign.center,
              ),
            ),
          ),
          data: (UserModel? user) {
            if (user == null) {
              return const Center(
                child: Text('Data profil tidak ditemukan.'),
              );
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Profil',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: AppColors.darkText,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _openEditProfile(context, user),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryPink,
                        side: const BorderSide(color: AppColors.primaryPink),
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 17),
                      label: const Text(
                        'Edit Profil',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      onPressed: () => _confirmSignOut(context, ref),
                      tooltip: 'Keluar',
                      icon: const Icon(
                        Icons.logout_rounded,
                        color: AppColors.mutedText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ProfileHeaderPhotoCard(
                  user: user,
                  genderLabel: _resolveGenderLabel(user.gender),
                  interestedInLabel: _resolveInterestedInLabel(
                    user.interestedIn,
                  ),
                  onEditPhotoTap: () => _openEditProfile(context, user),
                ),
                const SizedBox(height: 16),
                ProfileCompletionCard(
                  user: user,
                  onEditTap: () => _openEditProfile(context, user),
                ),
                const SizedBox(height: 16),
                ProfileSectionCard(
                  title: 'Bio',
                  onEditTap: () => _openEditProfile(context, user),
                  child: Text(
                    user.bio.trim().isNotEmpty ? user.bio : 'Belum ada bio. Ketuk ikon pensil untuk menambahkan cerita singkat tentang dirimu.',
                    style: TextStyle(
                      fontSize: 14.5,
                      height: 1.45,
                      color: user.bio.trim().isNotEmpty
                          ? AppColors.darkText
                          : AppColors.mutedText,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                ProfileSectionCard(
                  title: 'Tentang Aku',
                  onEditTap: () => _openEditProfile(context, user),
                  child: ProfileKeyValueList(
                    entries: user.aboutYou,
                    emptyText: 'Belum ada informasi dasar (tinggi badan, pendidikan, tujuan hubungan).',
                  ),
                ),
                const SizedBox(height: 14),
                ProfileSectionCard(
                  title: 'Gaya Hidup & Nilai Hidup',
                  onEditTap: () => _openEditProfile(context, user),
                  child: ProfileKeyValueList(
                    entries: user.moreAboutYou,
                    emptyText:
                        'Belum ada preferensi gaya hidup yang ditambahkan.',
                  ),
                ),
                const SizedBox(height: 14),
                ProfileSectionCard(
                  title: 'Minat & Hobi',
                  onEditTap: () => _openEditProfile(context, user),
                  child: user.interests.isEmpty
                      ? const Text(
                          'Belum ada minat yang dipilih.',
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.mutedText,
                          ),
                        )
                      : Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: user.interests.map((interest) {
                            final isFav = interest == user.favInterest;
                            return Chip(
                              label: Text(
                                isFav ? '★ $interest' : interest,
                                style: const TextStyle(
                                  color: AppColors.primaryPink,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              backgroundColor: AppColors.softPink,
                              side: isFav
                                  ? const BorderSide(
                                      color: AppColors.primaryPink,
                                    )
                                  : BorderSide.none,
                            );
                          }).toList(),
                        ),
                ),
                const SizedBox(height: 14),
                ProfileSectionCard(
                  title: 'Prompt Profil',
                  onEditTap: () => _openEditProfile(context, user),
                  child: ProfilePromptListView(
                    prompts: user.prompts,
                    emptyText: 'Belum ada prompt profil. Tambahkan jawaban menarik agar calon match mudah menyapamu.',
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: () => _openEditProfile(context, user),
                    style: ElevatedButton.styleFrom(
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.edit_rounded, size: 19),
                    label: const Text(
                      'Edit & Lengkapi Profil',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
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
