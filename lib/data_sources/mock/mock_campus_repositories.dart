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
  MockTimetableRepository(this._loader);

  final SeedLoader _loader;
  SeedBundle? _cached;

  @override
  Future<List<Timetable>> getTimetables(String uniId) async {
    final bundle = _cached ??= await _loader.loadFromAsset();
    if (bundle.university.id != uniId) return const <Timetable>[];
    return bundle.timetables;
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
