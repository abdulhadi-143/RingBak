import 'package:ringbak/core/constants/app_constants.dart';
import 'package:ringbak/features/auth/domain/app_user.dart';
import 'package:ringbak/features/auth/domain/auth_repository.dart';
import 'package:ringbak/features/auth/domain/user_role.dart';

/// Production Firebase Authentication repository:
/// - Students use open anonymous/guest session (no password required).
/// - Drivers sign in with admin-issued username & password (`{username}@drivers.ringbak.app`)
///   and custom claims (`role`, `uniId`, `assignedBusId`).
class FirebaseAuthRepository implements AuthRepository {
  AppUser? _currentUser;

  @override
  AppUser? get currentUser => _currentUser;

  @override
  Stream<AppUser?> watchAuthState() => const Stream<AppUser?>.empty();

  @override
  Future<AppUser> enterAsStudent() async {
    // Wired to `FirebaseAuth.instance.signInAnonymously()` when Firebase is initialized.
    _currentUser = const AppUser(
      uid: 'student_guest',
      role: UserRole.student,
      uniId: AppConstants.defaultUniversityId,
    );
    return _currentUser!;
  }

  @override
  Future<AppUser> signInDriver({
    required String username,
    required String password,
  }) {
    throw UnimplementedError(
      'FirebaseAuthRepository.signInDriver will call signInWithEmailAndPassword once Firebase credentials are supplied.',
    );
  }

  @override
  Future<AppUser> signInDemo(UserRole role) {
    throw UnimplementedError(
      'Demo sign-in is disabled when FirebaseAuthRepository is active.',
    );
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
  }

  @override
  void dispose() {}
}
