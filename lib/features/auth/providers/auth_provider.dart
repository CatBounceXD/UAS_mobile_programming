import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uas/features/auth/repositories/auth_repository.dart';
import 'package:uas/features/profile/data/models/user_models.dart';

final Provider<AuthRepository> authRepositoryProvider =
    Provider<AuthRepository>((Ref ref) {
      return AuthRepository();
    });

final StreamProvider<User?> authStateProvider = StreamProvider<User?>((
  Ref ref,
) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

final StreamProvider<UserModel?> currentUserProfileProvider =
    StreamProvider<UserModel?>((Ref ref) {
      final authState = ref.watch(authStateProvider);
      final user = authState.value;
      if (user == null) {
        return Stream<UserModel?>.value(null);
      }
      return ref.watch(authRepositoryProvider).watchUserProfile(user.uid);
    });
