import 'package:ringbak/features/map/domain/university_config.dart';

/// Loads `universities/{uniId}` configuration so no campus name or bounds
/// is hardcoded in UI or business logic.
abstract interface class UniversityConfigRepository {
  Future<UniversityConfig?> getConfig(String uniId);
  Stream<UniversityConfig?> watchConfig(String uniId);
}
