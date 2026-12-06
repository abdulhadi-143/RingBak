import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ringbak/core/di/providers.dart';
import 'package:ringbak/features/admin/presentation/admin_screen.dart';
import 'package:ringbak/features/auth/domain/app_user.dart';
import 'package:ringbak/features/auth/domain/user_role.dart';
import 'package:ringbak/features/driver/presentation/driver_screen.dart';
import 'package:ringbak/features/home/presentation/student_shell.dart';

/// Canonical route paths.
abstract final class AppRoutes {
  static const String studentHome = '/student/home';
  static const String studentTimetable = '/student/timetable';
  static const String studentProfile = '/student/profile';
  static const String studentSettings = '/student/settings';
  static const String driver = '/driver';
  static const String driverSettings = '/driver/settings';
  static const String admin = '/admin';
}

/// Pure role-based redirect resolver:
/// - Default / unauthenticated users launch directly into the Student interface.
/// - Only authenticated Drivers can access `/driver*`.
/// - Only authenticated Admins can access `/admin*`.
String? resolveRouteRedirect({
  required AppUser? user,
  required String location,
}) {
  if (user == null || user.role == UserRole.student) {
    if (location.startsWith('/student')) {
      return null;
    }
    return AppRoutes.studentHome;
  }

  return switch (user.role) {
    UserRole.student => location.startsWith('/student') ? null : AppRoutes.studentHome,
    UserRole.driver => location.startsWith('/driver') ? null : AppRoutes.driver,
    UserRole.admin => location.startsWith('/admin') ? null : AppRoutes.admin,
  };
}

class _AuthRefreshNotifier extends ChangeNotifier {
  _AuthRefreshNotifier(Ref ref) {
    ref.listen<AsyncValue<AppUser?>>(
      authStateProvider,
      (_, __) => notifyListeners(),
    );
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _AuthRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: AppRoutes.studentHome,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);
      final user =
          authState.valueOrNull ?? ref.read(authRepositoryProvider).currentUser;
      return resolveRouteRedirect(
        user: user,
        location: state.matchedLocation,
      );
    },
    routes: [
      GoRoute(
        path: AppRoutes.studentHome,
        builder: (context, state) => const StudentShell(initialIndex: 0),
      ),
      GoRoute(
        path: AppRoutes.studentTimetable,
        builder: (context, state) => const StudentShell(initialIndex: 1),
      ),
      GoRoute(
        path: AppRoutes.studentProfile,
        builder: (context, state) => const StudentShell(initialIndex: 2),
      ),
      GoRoute(
        path: AppRoutes.studentSettings,
        builder: (context, state) => const StudentShell(initialIndex: 3),
      ),
      GoRoute(
        path: AppRoutes.driver,
        builder: (context, state) => const DriverScreen(),
      ),
      GoRoute(
        path: AppRoutes.driverSettings,
        builder: (context, state) => const DriverSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.admin,
        builder: (context, state) => const AdminScreen(),
      ),
    ],
  );
});
