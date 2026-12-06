import 'package:ringbak/features/auth/domain/app_user.dart';
import 'package:ringbak/features/auth/domain/user_role.dart';

/// Contract for authentication and role session management.
/// Students have open access (`enterAsStudent`); Drivers sign in with
/// admin-issued username & password (`signInDriver`).
abstract interface class AuthRepository {
  /// Emits the current user or `null` when signed out.
  Stream<AppUser?> watchAuthState();

  /// Returns the latest known user synchronously if available.
  AppUser? get currentUser;

  /// Enters directly as a Student without credentials (open access).
  Future<AppUser> enterAsStudent();

  /// Signs in a Driver using admin-issued username and password.
  Future<AppUser> signInDriver({
    required String username,
    required String password,
  });

  /// Legacy/demo helper for role switching in tests.
  Future<AppUser> signInDemo(UserRole role);

  /// Signs out the current user and clears local session state.
  Future<void> signOut();

  /// Releases any internal resources.
  void dispose();
}

class InvalidDriverCredentialsException implements Exception {
  const InvalidDriverCredentialsException();
}
