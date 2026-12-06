import 'package:ringbak/data_sources/mock/mock_campus_repositories.dart';
import 'package:ringbak/data_sources/mock/seed_loader.dart';
import 'package:ringbak/features/map/domain/campus_route.dart';
import 'package:ringbak/features/map/domain/campus_stop.dart';
import 'package:ringbak/features/map/domain/route_repository.dart';
import 'package:ringbak/features/map/domain/stop_repository.dart';
import 'package:ringbak/features/map/domain/university_config.dart';
import 'package:ringbak/features/map/domain/university_config_repository.dart';
import 'package:ringbak/features/notifications/domain/announcement.dart';
import 'package:ringbak/features/notifications/domain/announcement_repository.dart';
import 'package:ringbak/features/timetable/domain/timetable.dart';
import 'package:ringbak/features/timetable/domain/timetable_repository.dart';

/// Seed-backed fallback repositories used alongside live Firebase RTDB/Auth
/// until Firestore collections are populated via `/admin`.
class FirebaseUniversityConfigRepository implements UniversityConfigRepository {
  FirebaseUniversityConfigRepository()
      : _fallback = MockUniversityConfigRepository(const SeedLoader());

  final MockUniversityConfigRepository _fallback;

  @override
  Future<UniversityConfig?> getConfig(String uniId) =>
      _fallback.getConfig(uniId);

  @override
  Stream<UniversityConfig?> watchConfig(String uniId) =>
      _fallback.watchConfig(uniId);
}

class FirebaseRouteRepository implements RouteRepository {
  FirebaseRouteRepository()
      : _fallback = MockRouteRepository(const SeedLoader());

  final MockRouteRepository _fallback;

  @override
  Future<List<CampusRoute>> getRoutes(String uniId) =>
      _fallback.getRoutes(uniId);

  @override
  Stream<List<CampusRoute>> watchRoutes(String uniId) =>
      _fallback.watchRoutes(uniId);
}

class FirebaseStopRepository implements StopRepository {
  FirebaseStopRepository() : _fallback = MockStopRepository(const SeedLoader());

  final MockStopRepository _fallback;

  @override
  Future<List<CampusStop>> getStops(String uniId) => _fallback.getStops(uniId);

  @override
  Stream<List<CampusStop>> watchStops(String uniId) =>
      _fallback.watchStops(uniId);
}

class FirebaseTimetableRepository implements TimetableRepository {
  FirebaseTimetableRepository() : _fallback = MockTimetableRepository();

  final MockTimetableRepository _fallback;

  @override
  Future<List<Timetable>> getTimetables(String uniId) =>
      _fallback.getTimetables(uniId);

  @override
  Stream<List<Timetable>> watchTimetables(String uniId) =>
      _fallback.watchTimetables(uniId);
}

class FirebaseAnnouncementRepository implements AnnouncementRepository {
  FirebaseAnnouncementRepository() : _fallback = MockAnnouncementRepository();

  final MockAnnouncementRepository _fallback;

  @override
  Stream<List<Announcement>> watchAnnouncements(String uniId) =>
      _fallback.watchAnnouncements(uniId);
}
