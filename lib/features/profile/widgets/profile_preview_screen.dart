import 'package:material_ui/material_ui.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/features/profile/data/models/user_models.dart';
import 'package:uas/features/swipe/widgets/swipe_card_widgets.dart';

class ProfilePreviewScreen extends StatelessWidget {
  final UserModel user;

  const ProfilePreviewScreen({
    required this.user,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final normalizedInterests = user.interests
        .map((e) => e.trim().toLowerCase())
        .toSet();

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundLight,
        elevation: 0,
        title: const Text(
          'Pratinjau Profil',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: AppColors.darkText,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(14, 2, 14, 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.softPink,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.visibility_outlined,
                    size: 18,
                    color: AppColors.primaryPink,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Begini tampilan kartumu saat dilihat pengguna lain di halaman Swipe.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.darkText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: SwipeCandidateCard(
                  user: user,
                  sharedItems: const [],
                  normalizedUserInterests: normalizedInterests,
                  isPreview: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
