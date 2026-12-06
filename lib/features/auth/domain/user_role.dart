/// Supported application roles for route guards and authorization.
enum UserRole {
  student,
  driver,
  admin;

  static UserRole? fromStorage(String? value) {
    return switch (value) {
      'student' => UserRole.student,
      'driver' => UserRole.driver,
      'admin' => UserRole.admin,
      _ => null,
    };
  }
}
