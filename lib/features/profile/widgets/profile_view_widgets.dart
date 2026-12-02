import 'package:material_ui/material_ui.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/core/widgets/profile_photo_widget.dart';
import 'package:uas/features/profile/data/models/user_models.dart';

class ProfileCompletionCard extends StatelessWidget {
  final UserModel user;
  final VoidCallback onEditTap;

  const ProfileCompletionCard({
    required this.user,
    required this.onEditTap,
    super.key,
  });

  int _calculateCompletionPercent() {
    var score = 0;
    const totalChecks = 8;

    if (user.photos.isNotEmpty) score++;
    if (user.photos.length >= 2) score++;
    if (user.bio.trim().isNotEmpty) score++;
    if (user.occupation.trim().isNotEmpty) score++;
    if (user.datingGoals.trim().isNotEmpty) score++;
    if (user.interests.isNotEmpty) score++;
    if (user.prompts.isNotEmpty) score++;
    if (user.moreAboutYou.isNotEmpty ||
        (user.aboutYou['Tinggi badan']?.toString().isNotEmpty ?? false)) {
      score++;
    }

    return ((score / totalChecks) * 100).round();
  }

  @override
  Widget build(BuildContext context) {
    final percent = _calculateCompletionPercent();
    if (percent >= 100) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.softPink.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primaryPink.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                color: AppColors.primaryPink,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Kelengkapan profil: $percent%',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.darkText,
                  ),
                ),
              ),
              TextButton(
                onPressed: onEditTap,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryPink,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Lengkapi',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: percent / 100,
              minHeight: 7,
              color: AppColors.primaryPink,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Tambahkan bio, pekerjaan, foto tambahan, atau prompt agar peluang match meningkat.',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.mutedText,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileHeaderPhotoCard extends StatelessWidget {
  final UserModel user;
  final String genderLabel;
  final String interestedInLabel;
  final VoidCallback onEditPhotoTap;

  const ProfileHeaderPhotoCard({
    required this.user,
    required this.genderLabel,
    required this.interestedInLabel,
    required this.onEditPhotoTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final showGender = user.aboutYou['showGender'] != false;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.softPink, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x101E1E1E),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(22),
                ),
                child: SizedBox(
                  height: 340,
                  width: double.infinity,
                  child: ProfilePhotoWidget(
                    photos: user.photos,
                    fallbackName: user.name,
                    width: double.infinity,
                    height: 340,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              if (user.photos.length > 1)
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.photo_library_outlined,
                          size: 14,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${user.photos.length} foto',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Positioned(
                right: 12,
                bottom: 12,
                child: FloatingActionButton.small(
                  heroTag: 'edit_profile_photo_btn',
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primaryPink,
                  onPressed: onEditPhotoTap,
                  tooltip: 'Kelola foto',
                  child: const Icon(Icons.camera_alt_rounded, size: 20),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${user.name}, ${user.age}',
                        style: const TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w800,
                          color: AppColors.darkText,
                        ),
                      ),
                    ),
                    if (user.isVerified)
                      const Icon(
                        Icons.verified,
                        color: AppColors.primaryPink,
                        size: 23,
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
                        user.occupation.trim().isNotEmpty
                            ? user.occupation
                            : 'Pekerjaan belum diisi',
                        style: TextStyle(
                          fontSize: 14,
                          color: user.occupation.trim().isNotEmpty
                              ? AppColors.darkText
                              : AppColors.mutedText,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (showGender && genderLabel.isNotEmpty)
                      _MetaBadge(
                        icon: Icons.person_outline,
                        label: genderLabel,
                      ),
                    if (interestedInLabel.isNotEmpty)
                      _MetaBadge(
                        icon: Icons.favorite_border,
                        label: 'Mencari: $interestedInLabel',
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaBadge extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaBadge({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.softPink,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.primaryPink),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryPink,
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileSectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  final VoidCallback? onEditTap;

  const ProfileSectionCard({
    required this.title,
    required this.child,
    this.onEditTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.darkText,
                  ),
                ),
              ),
              if (onEditTap != null)
                GestureDetector(
                  onTap: onEditTap,
                  child: const Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: AppColors.primaryPink,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class ProfileKeyValueList extends StatelessWidget {
  final Map<String, dynamic> entries;
  final String emptyText;

  const ProfileKeyValueList({
    required this.entries,
    required this.emptyText,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final cleaned = <MapEntry<String, String>>[];
    entries.forEach((key, value) {
      if (key == 'showGender') return;
      final str = value?.toString().trim() ?? '';
      if (str.isNotEmpty) {
        cleaned.add(MapEntry(key, str));
      }
    });

    if (cleaned.isEmpty) {
      return Text(
        emptyText,
        style: const TextStyle(
          fontSize: 13.5,
          color: AppColors.mutedText,
        ),
      );
    }

    return Column(
      children: cleaned.map((entry) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: Text(
                  entry.key,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.mutedText,
                  ),
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  entry.value,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.darkText,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class ProfilePromptListView extends StatelessWidget {
  final List<Map<String, String>> prompts;
  final String emptyText;

  const ProfilePromptListView({
    required this.prompts,
    required this.emptyText,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    if (prompts.isEmpty) {
      return Text(
        emptyText,
        style: const TextStyle(
          fontSize: 13.5,
          color: AppColors.mutedText,
        ),
      );
    }

    return Column(
      children: prompts.map((prompt) {
        final question = prompt['question']?.trim() ?? '';
        final answer = prompt['answer']?.trim() ?? '';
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
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryPink,
                  ),
                ),
              if (question.isNotEmpty && answer.isNotEmpty)
                const SizedBox(height: 5),
              if (answer.isNotEmpty)
                Text(
                  answer,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.darkText,
                    height: 1.35,
                  ),
                ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
