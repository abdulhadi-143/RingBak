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

/// Firebase Firestore repository skeletons behind `AppConstants.useFirebaseBackend`.
/// Wired to `cloud_firestore` once Firebase project credentials are supplied.
class FirebaseUniversityConfigRepository implements UniversityConfigRepository {
  @override
  Future<UniversityConfig?> getConfig(String uniId) {
    throw UnimplementedError(
      'FirebaseUniversityConfigRepository requires Firebase initialization.',
    );
  }

  @override
  Stream<UniversityConfig?> watchConfig(String uniId) {
    return const Stream<UniversityConfig?>.empty();
  }
}

class FirebaseRouteRepository implements RouteRepository {
  @override
  Future<List<CampusRoute>> getRoutes(String uniId) {
    throw UnimplementedError(
      'FirebaseRouteRepository requires Firebase initialization.',
    );
  }

  @override
  Stream<List<CampusRoute>> watchRoutes(String uniId) {
    return const Stream<List<CampusRoute>>.empty();
  }
}

class FirebaseStopRepository implements StopRepository {
  @override
  Future<List<CampusStop>> getStops(String uniId) {
    throw UnimplementedError(
      'FirebaseStopRepository requires Firebase initialization.',
    );
  }

  @override
  Stream<List<CampusStop>> watchStops(String uniId) {
    return const Stream<List<CampusStop>>.empty();
  }
}

class FirebaseTimetableRepository implements TimetableRepository {
  @override
  Future<List<Timetable>> getTimetables(String uniId) {
    throw UnimplementedError(
      'FirebaseTimetableRepository requires Firebase initialization.',
    );
  }

  @override
  Stream<List<Timetable>> watchTimetables(String uniId) {
    return const Stream<List<Timetable>>.empty();
  }
}

class FirebaseAnnouncementRepository implements AnnouncementRepository {
  @override
  Stream<List<Announcement>> watchAnnouncements(String uniId) {
    return const Stream<List<Announcement>>.empty();
  }
}
