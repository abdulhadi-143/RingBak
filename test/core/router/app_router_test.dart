import 'package:flutter_test/flutter_test.dart';
import 'package:ringbak/core/router/app_router.dart';
import 'package:ringbak/features/auth/domain/app_user.dart';
import 'package:ringbak/features/auth/domain/user_role.dart';

void main() {
  const student = AppUser(
    uid: 'demo_student',
    role: UserRole.student,
    uniId: 'mersin_ciftlikkoy',
    isDemo: true,
  );
  const driver = AppUser(
    uid: 'driver1',
    role: UserRole.driver,
    uniId: 'mersin_ciftlikkoy',
  );
  const admin = AppUser(
    uid: 'admin_1',
    role: UserRole.admin,
    uniId: 'mersin_ciftlikkoy',
  );

  group('resolveRouteRedirect', () {
    test('default/unauthenticated users land on /student/home and cannot open driver or admin', () {
      expect(
        resolveRouteRedirect(user: null, location: AppRoutes.studentHome),
        isNull,
      );
      expect(
        resolveRouteRedirect(user: null, location: AppRoutes.driver),
        AppRoutes.studentHome,
      );
      expect(
        resolveRouteRedirect(user: null, location: AppRoutes.admin),
        AppRoutes.studentHome,
      );
    });

    test('student cannot open driver or admin routes', () {
      expect(
        resolveRouteRedirect(user: student, location: AppRoutes.studentSettings),
        isNull,
      );
      expect(
        resolveRouteRedirect(user: student, location: AppRoutes.driver),
        AppRoutes.studentHome,
      );
      expect(
        resolveRouteRedirect(user: student, location: AppRoutes.admin),
        AppRoutes.studentHome,
      );
    });

    test('driver cannot open student or admin routes', () {
      expect(
        resolveRouteRedirect(user: driver, location: AppRoutes.driver),
        isNull,
      );
      expect(
        resolveRouteRedirect(user: driver, location: AppRoutes.studentHome),
        AppRoutes.driver,
      );
    });

    test('admin is isolated to /admin routes', () {
      expect(
        resolveRouteRedirect(user: admin, location: AppRoutes.admin),
        isNull,
      );
      expect(
        resolveRouteRedirect(user: admin, location: AppRoutes.studentHome),
        AppRoutes.admin,
      );
    });
  });
}
