import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uas/core/theme/app_theme.dart';
import 'package:uas/features/auth/providers/auth_provider.dart';
import 'package:uas/features/auth/views/login_register_screen.dart';
import 'package:uas/features/navigation/views/main_navigation_screen.dart';
import 'package:uas/features/profile/views/onboarding_screen.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    return authState.when(
      loading: () => const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primaryPink),
        ),
      ),
      error: (Object err, StackTrace _) => Scaffold(
        body: Center(child: Text('Auth Error: $err')),
      ),
      data: (user) {
        if (user == null) {
          return const LoginRegisterScreen();
        }

        final profileState = ref.watch(currentUserProfileProvider);
        return profileState.when(
          loading: () => const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primaryPink),
            ),
          ),
          error: (Object err, StackTrace _) => Scaffold(
            body: Center(child: Text('Profile Error: $err')),
          ),
          data: (profile) {
            if (profile == null || !profile.onboardingCompleted) {
              return OnboardingScreen(
                uid: user.uid,
                email: user.email ?? '',
                existingProfile: profile,
              );
            }
            return const MainNavigationScreen();
          },
        );
      },
    );
  }
}