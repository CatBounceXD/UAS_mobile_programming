import 'package:material_ui/material_ui.dart';

// Sesuaikan path import di bawah ini dengan lokasi file proyek tim:
// import '../../../core/theme/app_colors.dart';
// import '../../../core/widgets/profile_photo_widget.dart';
import '../models/liked_user_model.dart';

class LikedUserCard extends StatelessWidget {
  final LikedUserModel user;
  final bool isHighlightMode;
  final VoidCallback onTap;

  const LikedUserCard({
    required this.user,
    required this.isHighlightMode,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: isHighlightMode
              ? Border.all(color: AppColors.primaryPink, width: 2.5)
              : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Foto profil dari widget bersama tim
              Container(
                color: AppColors.softPink,
                child: ProfilePhotoWidget(
                  photoUrl: user.photoUrl,
                  name: user.name,
                ),
              ),

              // Gradient gelap di bawah agar teks nama dan jarak mudah dibaca
              const _BottomGradient(),

              // Badge waktu like di pojok kiri atas
              Positioned(
                top: 10,
                left: 10,
                child: _TimeBadge(label: user.likedAgo),
              ),

              // Indikator saat mode lihat aktif
              if (isHighlightMode)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.visibility,
                          color: AppColors.primaryPink,
                          size: 12,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Lihat',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Informasi singkat di bagian bawah kartu
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: _UserCardInfo(user: user),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomGradient extends StatelessWidget {
  const _BottomGradient();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.05),
            Colors.transparent,
            Colors.black.withValues(alpha: 0.72),
          ],
        ),
      ),
    );
  }
}

class _TimeBadge extends StatelessWidget {
  final String label;

  const _TimeBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primaryPink,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _UserCardInfo extends StatelessWidget {
  final LikedUserModel user;

  const _UserCardInfo({required this.user});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                '${user.name}, ${user.age}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (user.isVerified) ...[
              const SizedBox(width: 4),
              const Icon(
                Icons.verified,
                color: AppColors.primaryPink,
                size: 16,
              ),
            ],
          ],
        ),
        const SizedBox(height: 2),
        Text(
          '${user.distanceKm} km away',
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }
}