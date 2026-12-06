import 'package:firebase_auth/firebase_auth.dart';
import 'package:ringbak/core/constants/app_constants.dart';
import 'package:ringbak/features/auth/domain/app_user.dart';
import 'package:ringbak/features/auth/domain/auth_repository.dart';
import 'package:ringbak/features/auth/domain/user_role.dart';

/// Production Firebase Authentication repository:
/// - Students use the app openly without signing in.
/// - Drivers sign in with admin-issued credentials (`username` -> `{username}@drivers.ringbak.app`).
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  @override
  AppUser? get currentUser => _mapUser(_auth.currentUser);

  @override
  Stream<AppUser?> watchAuthState() => _auth.authStateChanges().map(_mapUser);

  @override
  Future<AppUser> enterAsStudent() async {
    return const AppUser(
      uid: 'student_guest',
      role: UserRole.student,
      uniId: AppConstants.defaultUniversityId,
    );
  }

  @override
  Future<AppUser> signInDriver({
    required String username,
    required String password,
  }) async {
    final trimmed = username.trim();
    final email =
        trimmed.contains('@') ? trimmed : '$trimmed@drivers.ringbak.app';
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final mapped = _mapUser(cred.user);
      if (mapped == null) {
        throw const InvalidDriverCredentialsException();
      }
      return mapped;
    } on FirebaseAuthException {
      throw const InvalidDriverCredentialsException();
    }
  }

  @override
  Future<AppUser> signInDemo(UserRole role) {
    throw UnimplementedError(
      'Demo sign-in is disabled when FirebaseAuthRepository is active.',
    );
  }

  @override
  Future<void> signOut() => _auth.signOut();

  AppUser? _mapUser(User? user) {
    if (user == null || user.isAnonymous) return null;
    return AppUser(
      uid: user.uid,
      role: UserRole.driver,
      uniId: AppConstants.defaultUniversityId,
      displayName: user.email,
    );
  }

  @override
  void dispose() {}
}
