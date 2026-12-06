import 'package:ringbak/features/auth/domain/user_role.dart';

/// Authenticated user session model.
class AppUser {
  const AppUser({
    required this.uid,
    required this.role,
    required this.uniId,
    this.displayName,
    this.isDemo = false,
  });

  final String uid;
  final UserRole role;
  final String uniId;
  final String? displayName;
  final bool isDemo;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AppUser &&
            runtimeType == other.runtimeType &&
            uid == other.uid &&
            role == other.role &&
            uniId == other.uniId &&
            displayName == other.displayName &&
            isDemo == other.isDemo;
  }

  @override
  int get hashCode => Object.hash(uid, role, uniId, displayName, isDemo);
}
