import 'package:flutter_test/flutter_test.dart';
import 'package:ringbak/features/auth/data/demo_auth_repository.dart';
import 'package:ringbak/features/auth/domain/app_user.dart';
import 'package:ringbak/features/auth/domain/auth_repository.dart';
import 'package:ringbak/features/auth/domain/user_role.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('DemoAuthRepository', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('starts signed out when no role is saved', () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = DemoAuthRepository(prefs: prefs);
      addTearDown(repo.dispose);

      expect(repo.currentUser, isNull);
    });

    test('enterAsStudent signs in openly without credentials', () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = DemoAuthRepository(prefs: prefs);
      addTearDown(repo.dispose);

      final emitted = <AppUser?>[];
      final sub = repo.watchAuthState().listen(emitted.add);
      addTearDown(sub.cancel);

      final user = await repo.enterAsStudent();

      expect(user.role, UserRole.student);
      expect(repo.currentUser, user);

      await pumpEventQueue();
      expect(emitted, [user]);
    });

    test('signInDriver validates admin-issued username and password', () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = DemoAuthRepository(
        prefs: prefs,
        driverCredentials: {'driver1': 'Secret123'},
      );
      addTearDown(repo.dispose);

      await expectLater(
        repo.signInDriver(username: 'driver1', password: 'wrong'),
        throwsA(isA<InvalidDriverCredentialsException>()),
      );

      final user = await repo.signInDriver(
        username: 'driver1',
        password: 'Secret123',
      );
      expect(user.role, UserRole.driver);
      expect(user.uid, 'driver1');
    });
  });
}
