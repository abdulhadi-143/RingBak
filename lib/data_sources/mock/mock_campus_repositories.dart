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

/// Shared seed-backed Mock implementation for Phase 2 offline/demo mode.
class MockUniversityConfigRepository implements UniversityConfigRepository {
  MockUniversityConfigRepository(this._loader);

  final SeedLoader _loader;
  SeedBundle? _cached;

  Future<SeedBundle> _ensureLoaded() async {
    return _cached ??= await _loader.loadFromAsset();
  }

  @override
  Future<UniversityConfig?> getConfig(String uniId) async {
    final bundle = await _ensureLoaded();
    return bundle.university.id == uniId ? bundle.university : null;
  }

  @override
  Stream<UniversityConfig?> watchConfig(String uniId) async* {
    yield await getConfig(uniId);
  }
}

class MockRouteRepository implements RouteRepository {
  MockRouteRepository(this._loader);

  final SeedLoader _loader;
  SeedBundle? _cached;

  Future<SeedBundle> _ensureLoaded() async {
    return _cached ??= await _loader.loadFromAsset();
  }

  @override
  Future<List<CampusRoute>> getRoutes(String uniId) async {
    final bundle = await _ensureLoaded();
    if (bundle.university.id != uniId) return const <CampusRoute>[];
    return bundle.routes;
  }

  @override
  Stream<List<CampusRoute>> watchRoutes(String uniId) async* {
    yield await getRoutes(uniId);
  }
}

class MockStopRepository implements StopRepository {
  MockStopRepository(this._loader);

  final SeedLoader _loader;
  SeedBundle? _cached;

  Future<SeedBundle> _ensureLoaded() async {
    return _cached ??= await _loader.loadFromAsset();
  }

  @override
  Future<List<CampusStop>> getStops(String uniId) async {
    final bundle = await _ensureLoaded();
    if (bundle.university.id != uniId) return const <CampusStop>[];
    return bundle.stops;
  }

  @override
  Stream<List<CampusStop>> watchStops(String uniId) async* {
    yield await getStops(uniId);
  }
}

class MockTimetableRepository implements TimetableRepository {
  static const List<String> _officialWeekdayDepartures = [
    '10:15', '10:30', '11:00', '11:30', '12:00', '12:10',
    '12:20', '12:30', '12:40', '12:50', '13:00', '13:30',
    '14:00', '14:30', '15:00', '15:20', '15:40', '16:00',
  ];

  @override
  Future<List<Timetable>> getTimetables(String uniId) async {
    return const <Timetable>[
      Timetable(
        id: 'mersin_2026_2027_weekday',
        routeId: 'ciftlikkoy_ring_main',
        dayType: DayType.weekday,
        departureTimes: _officialWeekdayDepartures,
      ),
    ];
  }

  @override
  Stream<List<Timetable>> watchTimetables(String uniId) async* {
    yield await getTimetables(uniId);
  }
}

class MockAnnouncementRepository implements AnnouncementRepository {
  @override
  Stream<List<Announcement>> watchAnnouncements(String uniId) async* {
    yield const <Announcement>[];
  }
}
