import 'package:material_ui/material_ui.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/core/widgets/profile_photo_widget.dart';
import 'package:uas/features/profile/data/models/user_models.dart';

class SwipeCandidateCard extends StatelessWidget {
  final UserModel user;
  final List<String> sharedItems;
  final Set<String> normalizedUserInterests;
  final bool isPreview;
  final String? draftNote;
  final ValueChanged<String?>? onOpenNoteSheet;
  final VoidCallback? onClearNote;
  final VoidCallback? onPass;
  final VoidCallback? onLike;
  final VoidCallback? onReport;

  const SwipeCandidateCard({
    required this.user,
    required this.sharedItems,
    required this.normalizedUserInterests,
    this.isPreview = false,
    this.draftNote,
    this.onOpenNoteSheet,
    this.onClearNote,
    this.onPass,
    this.onLike,
    this.onReport,
    super.key,
  });

  List<MapEntry<String, String>> _buildInfoEntries() {
    final entries = <MapEntry<String, String>>[];
    final combined = <String, dynamic>{
      ...user.aboutYou,
      ...user.moreAboutYou,
    };
    for (final entry in combined.entries) {
      if (entry.key == 'showGender') continue;
      final value = entry.value?.toString().trim() ?? '';
      if (value.isNotEmpty) {
        entries.add(MapEntry(entry.key, value));
      }
    }
    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final infoEntries = _buildInfoEntries();
    final extraPhotos = user.photos.length > 1
        ? user.photos.sublist(1)
        : const <String>[];
    final education = user.aboutYou['Pendidikan']?.toString().trim() ?? '';

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.softPink, width: 1.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x161E1E1E),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(25),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _HeroPhotoHeader(
                  user: user,
                  education: education,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Draft Note Banner
                      if (!isPreview &&
                          draftNote != null &&
                          draftNote!.trim().isNotEmpty) ...[
                        _DraftNoteBanner(
                          note: draftNote!,
                          onEdit: () => onOpenNoteSheet?.call(null),
                          onClear: () => onClearNote?.call(),
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (sharedItems.isNotEmpty) ...[
                        _SectionContainer(
                          title: 'Kita punya kesamaan',
                          icon: Icons.favorite_rounded,
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: sharedItems
                                .map(
                                  (item) => _PinkPillChip(
                                    label: item,
                                    highlighted: true,
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      _SectionContainer(
                        title: 'Tentang aku',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.bio.trim().isNotEmpty ? user.bio : 'Halo! Kenalan lebih dekat dengan menggeser ke kanan atau kirim catatan singkat.',
                              style: TextStyle(
                                color: user.bio.trim().isNotEmpty
                                    ? AppColors.darkText
                                    : AppColors.mutedText,
                                fontSize: 15,
                                height: 1.45,
                              ),
                            ),
                            // 2. Note Action di Tentang Aku
                            if (!isPreview) ...[
                              const SizedBox(height: 12),
                              Align(
                                alignment: Alignment.centerRight,
                                child: _NoteActionPill(
                                  label:
                                      (draftNote != null &&
                                          draftNote!.isNotEmpty)
                                      ? 'Ubah Catatan'
                                      : 'Kirim Catatan',
                                  onTap: () => onOpenNoteSheet?.call(null),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      ..._buildInterleavedMediaAndPrompts(extraPhotos),
                      if (infoEntries.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        _SectionContainer(
                          title: 'Info dasar & gaya hidup',
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: infoEntries
                                .map(
                                  (e) => Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.backgroundLight,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: AppColors.softPink,
                                      ),
                                    ),
                                    child: Text(
                                      e.value,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.darkText,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                      ],
                      if (user.interests.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        _SectionContainer(
                          title: 'Minat',
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: user.interests.map((interest) {
                              final isShared = normalizedUserInterests.contains(
                                interest.trim().toLowerCase(),
                              );
                              final isFav = interest == user.favInterest;
                              return _PinkPillChip(
                                label: isFav ? '★ $interest' : interest,
                                highlighted: isShared,
                              );
                            }).toList(),
                          ),
                        ),
                      ],

                      // 4. Tombol Aksi Bawah dan Laporkan (Dibungkus !isPreview)
                      if (!isPreview) ...[
                        const SizedBox(height: 26),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _BottomCircleButton(
                              icon: Icons.close_rounded,
                              iconColor: AppColors.darkText,
                              backgroundColor: Colors.white,
                              borderColor: Colors.grey.shade300,
                              tooltip: 'Lewati',
                              onTap: () => onPass?.call(),
                            ),
                            const SizedBox(width: 28),
                            _BottomCircleButton(
                              icon: Icons.favorite_rounded,
                              iconColor: Colors.white,
                              backgroundColor: AppColors.primaryPink,
                              borderColor: AppColors.primaryPink,
                              tooltip: 'Suka',
                              onTap: () => onLike?.call(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: TextButton.icon(
                            onPressed: onReport,
                            icon: const Icon(
                              Icons.flag_outlined,
                              size: 17,
                              color: AppColors.mutedText,
                            ),
                            label: const Text(
                              'Laporkan pengguna',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.mutedText,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildInterleavedMediaAndPrompts(List<String> extraPhotos) {
    final widgets = <Widget>[];
    final maxCount = extraPhotos.length > user.prompts.length
        ? extraPhotos.length
        : user.prompts.length;

    for (var i = 0; i < maxCount; i++) {
      if (i < user.prompts.length) {
        final prompt = user.prompts[i];
        final question = prompt['question']?.trim() ?? '';
        final answer = prompt['answer']?.trim() ?? '';
        if (question.isNotEmpty || answer.isNotEmpty) {
          widgets.add(const SizedBox(height: 14));
          widgets.add(
            _PromptCardWithNote(
              question: question,
              answer: answer,
              // 4. Cek isPreview sebelum menampilkan tombol komentar prompt
              onCommentPrompt: isPreview
                  ? null
                  : () => onOpenNoteSheet?.call(question),
            ),
          );
        }
      }

      if (i < extraPhotos.length) {
        widgets.add(const SizedBox(height: 14));
        widgets.add(
          ProfilePhotoWidget(
            photos: [extraPhotos[i]],
            fallbackName: user.name,
            width: double.infinity,
            height: 360,
            borderRadius: BorderRadius.circular(20),
          ),
        );
      }
    }
    return widgets;
  }
}

String _formatGenderLabel(String rawGender) {
  switch (rawGender.trim().toLowerCase()) {
    case 'male':
    case 'man':
    case 'laki-laki':
      return 'Laki-laki';
    case 'female':
    case 'woman':
    case 'perempuan':
      return 'Perempuan';
    case 'non-binary':
    case 'non_binary':
    case 'non-biner':
      return 'Non-biner';
    default:
      return rawGender.trim();
  }
}

class _HeroPhotoHeader extends StatelessWidget {
  final UserModel user;
  final String education;

  const _HeroPhotoHeader({
    required this.user,
    required this.education,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 440,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ProfilePhotoWidget(
            photos: user.photos,
            fallbackName: user.name,
            width: double.infinity,
            height: 440,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.45, 1.0],
                colors: [
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.82),
                ],
              ),
            ),
          ),
          if (user.photos.length > 1)
            Positioned(
              top: 14,
              right: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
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
                    const SizedBox(width: 4),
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
            left: 18,
            right: 18,
            bottom: 18,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (user.isVerified)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryPink,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.verified,
                          size: 14,
                          color: Colors.white,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Terverifikasi',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        '${user.name}, ${user.age}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (user.isVerified) ...[
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.verified,
                        color: Colors.lightBlueAccent,
                        size: 22,
                      ),
                    ],
                  ],
                ),
                if (user.gender.trim().isNotEmpty &&
                    user.aboutYou['showGender'] != false) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.person_outline,
                          color: Colors.white,
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatGenderLabel(user.gender),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (user.occupation.trim().isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(
                        Icons.work_outline_rounded,
                        size: 16,
                        color: Colors.white70,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          user.occupation,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (education.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.school_outlined,
                        size: 16,
                        color: Colors.white70,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          education,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DraftNoteBanner extends StatelessWidget {
  final String note;
  final VoidCallback onEdit;
  final VoidCallback onClear;

  const _DraftNoteBanner({
    required this.note,
    required this.onEdit,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: AppColors.softPink,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryPink),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.edit_note_rounded,
            color: AppColors.primaryPink,
            size: 22,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Catatan siap dikirim saat kamu Suka:',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryPink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '"$note"',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.darkText,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onEdit,
            tooltip: 'Ubah catatan',
            icon: const Icon(
              Icons.edit_outlined,
              size: 18,
              color: AppColors.primaryPink,
            ),
          ),
          IconButton(
            onPressed: onClear,
            tooltip: 'Hapus catatan',
            icon: const Icon(
              Icons.close_rounded,
              size: 18,
              color: AppColors.mutedText,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionContainer extends StatelessWidget {
  final String title;
  final Widget child;
  final IconData? icon;

  const _SectionContainer({
    required this.title,
    required this.child,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.softPink, width: 1.3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 17, color: AppColors.primaryPink),
                const SizedBox(width: 6),
              ],
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.darkText,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _PromptCardWithNote extends StatelessWidget {
  final String question;
  final String answer;
  final VoidCallback? onCommentPrompt; // 3. Dibuat optional (bisa null)

  const _PromptCardWithNote({
    required this.question,
    required this.answer,
    this.onCommentPrompt, // 3. Dihapus 'required'
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.backgroundLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.softPink, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (question.isNotEmpty)
            Text(
              question,
              style: const TextStyle(
                color: AppColors.primaryPink,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          if (question.isNotEmpty && answer.isNotEmpty)
            const SizedBox(height: 8),
          if (answer.isNotEmpty)
            Text(
              answer,
              style: const TextStyle(
                color: AppColors.darkText,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                height: 1.35,
              ),
            ),
          // 3. Tampilkan tombol hanya jika onCommentPrompt tidak null
          if (onCommentPrompt != null) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: _NoteActionPill(
                label: 'Komentari Prompt',
                onTap: onCommentPrompt!,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NoteActionPill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _NoteActionPill({
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.softPink,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.primaryPink.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.chat_bubble_outline_rounded,
              size: 15,
              color: AppColors.primaryPink,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryPink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PinkPillChip extends StatelessWidget {
  final String label;
  final bool highlighted;

  const _PinkPillChip({
    required this.label,
    required this.highlighted,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: highlighted ? AppColors.primaryPink : AppColors.softPink,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: highlighted ? Colors.white : AppColors.primaryPink,
        ),
      ),
    );
  }
}

class _BottomCircleButton extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
  final Color borderColor;
  final String tooltip;
  final VoidCallback onTap;

  const _BottomCircleButton({
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    required this.borderColor,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: backgroundColor,
        shape: CircleBorder(
          side: BorderSide(color: borderColor, width: 1.5),
        ),
        elevation: 3,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 62,
            height: 62,
            child: Icon(icon, color: iconColor, size: 30),
          ),
        ),
      ),
    );
  }
}

class SwipeDirectionOverlay extends StatelessWidget {
  final int percentThresholdX;

  const SwipeDirectionOverlay({
    required this.percentThresholdX,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    if (percentThresholdX.abs() < 18) {
      return const SizedBox.shrink();
    }

    final isLike = percentThresholdX > 0;
    final opacity = ((percentThresholdX.abs() - 18) / 60).clamp(0.0, 1.0);

    return IgnorePointer(
      child: Center(
        child: Opacity(
          opacity: opacity,
          child: Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(
              isLike ? Icons.favorite_rounded : Icons.close_rounded,
              size: 44,
              color: isLike ? AppColors.primaryPink : AppColors.darkText,
            ),
          ),
        ),
      ),
    );
  }
}

class SwipeEmptyStateView extends StatelessWidget {
  final bool hasActiveFilters;
  final VoidCallback onResetFilters;
  final VoidCallback onReload;

  const SwipeEmptyStateView({
    required this.hasActiveFilters,
    required this.onResetFilters,
    required this.onReload,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: const BoxDecoration(
                color: AppColors.softPink,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.favorite_border_rounded,
                size: 46,
                color: AppColors.primaryPink,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              hasActiveFilters
                  ? 'Tidak ada profil yang cocok dengan filtermu'
                  : 'Semua profil sudah kamu jelajahi',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.darkText,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hasActiveFilters
                  ? 'Coba longgarkan rentang usia atau hapus sebagian filter.'
                  : 'Muat ulang beberapa saat lagi untuk menemukan teman baru.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.mutedText,
                fontSize: 14,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 22),
            if (hasActiveFilters) ...[
              ElevatedButton.icon(
                onPressed: onResetFilters,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.filter_alt_off_rounded, size: 19),
                label: const Text(
                  'Atur Ulang Filter',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 10),
            ],
            OutlinedButton.icon(
              onPressed: onReload,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryPink,
                side: const BorderSide(color: AppColors.primaryPink),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 19),
              label: const Text(
                'Muat Ulang Profil',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NoteComposerBottomSheet extends StatefulWidget {
  final String targetName;
  final String initialNote;
  final String? promptQuestion;

  const NoteComposerBottomSheet({
    required this.targetName,
    this.initialNote = '',
    this.promptQuestion,
    super.key,
  });

  @override
  State<NoteComposerBottomSheet> createState() =>
      _NoteComposerBottomSheetState();
}

class _NoteComposerBottomSheetState extends State<NoteComposerBottomSheet> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    final prefix =
        widget.promptQuestion != null && widget.promptQuestion!.isNotEmpty
        ? '[${widget.promptQuestion!}] '
        : '';
    var cleanedInitial = widget.initialNote;
    if (prefix.isNotEmpty && cleanedInitial.startsWith(prefix)) {
      cleanedInitial = cleanedInitial.substring(prefix.length);
    }
    _controller = TextEditingController(text: cleanedInitial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final raw = _controller.text.trim();
    if (raw.isEmpty) return;

    final formatted =
        (widget.promptQuestion != null && widget.promptQuestion!.isNotEmpty)
        ? '[${widget.promptQuestion!}] $raw'
        : raw;

    Navigator.of(context).pop(formatted);
  }

  @override
  Widget build(BuildContext context) {
    final hasPrompt =
        widget.promptQuestion != null && widget.promptQuestion!.isNotEmpty;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Kirim Catatan ke ${widget.targetName}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.darkText,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            hasPrompt ? 'Mengomentari: "${widget.promptQuestion!}"' : 'Catatan akan terkirim otomatis saat kamu menggeser ke kanan (Suka).',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.mutedText,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            autofocus: true,
            maxLength: 140,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: 'Tulis sapaan atau komentar menarik...',
              filled: true,
              fillColor: AppColors.backgroundLight,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.softPink),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: AppColors.primaryPink,
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _submit,
              style: ElevatedButton.styleFrom(
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Simpan Catatan',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
