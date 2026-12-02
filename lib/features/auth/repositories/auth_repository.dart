import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uas/core/services/local_storage_service.dart';
import 'package:uas/features/profile/data/models/user_models.dart';

class AuthRepository {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final LocalStorageService _localStorage;

  AuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    LocalStorageService? localStorage,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _localStorage = localStorage ?? LocalStorageService();

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final uid = credential.user?.uid;
    if (uid != null) {
      final doc = await _firestore.collection('users').doc(uid).get();
      final completed = doc.data()?['onboardingCompleted'] as bool? ?? false;
      await _localStorage.saveUserSession(
        uid: uid,
        onboardingCompleted: completed,
      );
    }
    return credential;
  }

  Future<UserCredential> register({
    required String email,
    required String password,
    required String name,
    required String gender,
    required DateTime dob,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final uid = credential.user!.uid;

    final newUser = UserModel(
      uid: uid,
      email: email.trim(),
      name: name.trim(),
      gender: gender,
      dob: dob,
      photos: const [],
      onboardingCompleted: false,
    );

    await _firestore.collection('users').doc(uid).set(newUser.toJson());
    await _localStorage.saveUserSession(
      uid: uid,
      onboardingCompleted: false,
    );
    return credential;
  }

  Stream<UserModel?> watchUserProfile(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map((doc) {
      final data = doc.data();
      if (!doc.exists || data == null) {
        return null;
      }
      return UserModel.fromJson(data, doc.id);
    });
  }

  Future<void> saveUserProfile(UserModel user) async {
    await _firestore
        .collection('users')
        .doc(user.uid)
        .set(
          user.toJson(),
          SetOptions(merge: true),
        );
    await _localStorage.saveUserSession(
      uid: user.uid,
      onboardingCompleted: user.onboardingCompleted,
    );
  }

  Future<void> signOut() async {
    await _localStorage.clearSession();
    await _auth.signOut();
  }
}
