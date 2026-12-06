import 'dart:async';

import 'package:ringbak/core/constants/app_constants.dart';
import 'package:ringbak/features/auth/domain/app_user.dart';
import 'package:ringbak/features/auth/domain/auth_repository.dart';
import 'package:ringbak/features/auth/domain/user_role.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local/Demo implementation of [AuthRepository]:
/// - Students enter openly with no credentials.
/// - Drivers authenticate against admin-issued username & password credentials.
class DemoAuthRepository implements AuthRepository {
  DemoAuthRepository({
    SharedPreferences? prefs,
    String uniId = AppConstants.defaultUniversityId,
    Map<String, String>? driverCredentials,
  })  : _prefs = prefs,
        _uniId = uniId,
        _driverCredentials = driverCredentials ??
            const <String, String>{
              'driver1': 'MersinRing2026!',
            } {
    final savedRole = UserRole.fromStorage(
      _prefs?.getString(AppConstants.demoRoleStorageKey),
    );
    if (savedRole != null) {
      _currentUser = _userForRole(savedRole);
    }
  }

  final SharedPreferences? _prefs;
  final String _uniId;
  final Map<String, String> _driverCredentials;
  final StreamController<AppUser?> _controller =
      StreamController<AppUser?>.broadcast();

  AppUser? _currentUser;

  @override
  AppUser? get currentUser => _currentUser;

  @override
  Stream<AppUser?> watchAuthState() => _controller.stream;

  @override
  Future<AppUser> enterAsStudent() => signInDemo(UserRole.student);

  @override
  Future<AppUser> signInDriver({
    required String username,
    required String password,
  }) async {
    final normalized = username.trim();
    final expected = _driverCredentials[normalized];
    if (expected == null || expected != password) {
      throw const InvalidDriverCredentialsException();
    }

    final user = AppUser(
      uid: normalized,
      role: UserRole.driver,
      uniId: _uniId,
      displayName: normalized,
      isDemo: true,
    );
    _currentUser = user;
    await _prefs?.setString(
      AppConstants.demoRoleStorageKey,
      UserRole.driver.name,
    );
    _controller.add(user);
    return user;
  }

  @override
  Future<AppUser> signInDemo(UserRole role) async {
    final user = _userForRole(role);
    _currentUser = user;
    await _prefs?.setString(AppConstants.demoRoleStorageKey, role.name);
    _controller.add(user);
    return user;
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    await _prefs?.remove(AppConstants.demoRoleStorageKey);
    _controller.add(null);
  }

  AppUser _userForRole(UserRole role) {
    return AppUser(
      uid: 'demo_${role.name}',
      role: role,
      uniId: _uniId,
      isDemo: true,
    );
  }

  @override
  void dispose() {
    unawaited(_controller.close());
  }
}
