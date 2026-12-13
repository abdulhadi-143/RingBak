import 'package:firebase_database/firebase_database.dart';
import 'package:ringbak/data_sources/mock/mock_campus_repositories.dart';
import 'package:ringbak/data_sources/mock/seed_loader.dart';
import 'package:ringbak/data_sources/ring_data_parser.dart';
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

/// Read-only access to the RTDB route nodes. The database URL comes
/// from `firebase_options.dart` (europe-west1), so no URL is repeated
/// here. A missing node, a permission error, a timeout, or unusable
/// data all read as null / empty, which callers turn into seed data.
class _RingNodes {
  _RingNodes(FirebaseDatabase? database)
      : _db = database ?? FirebaseDatabase.instance;

  final FirebaseDatabase _db;

  Future<ParsedRingRoute?> routeOnce(String uniId) async {
    try {
      final event = await _db
          .ref('routes/$uniId')
          .onValue
          .first
          .timeout(const Duration(seconds: 5));
      return RingDataParser.parseRoute(uniId, event.snapshot.value);
    } catch (_) {
      return null;
    }
  }

  Stream<ParsedRingRoute?> routeStream(String uniId) async* {
    try {
      await for (final event in _db.ref('routes/$uniId').onValue) {
        yield RingDataParser.parseRoute(uniId, event.snapshot.value);
      }
    } catch (_) {
      yield null;
    }
  }

  Future<List<Timetable>> timetablesOnce(String uniId) async {
    try {
      final event = await _db
          .ref('timetables/$uniId')
          .onValue
          .first
          .timeout(const Duration(seconds: 5));
      return RingDataParser.parseTimetables(uniId, event.snapshot.value);
    } catch (_) {
      return const <Timetable>[];
    }
  }

  Stream<List<Timetable>> timetableStream(String uniId) async* {
    try {
      await for (final event in _db.ref('timetables/$uniId').onValue) {
        yield RingDataParser.parseTimetables(uniId, event.snapshot.value);
      }
    } catch (_) {
      yield const <Timetable>[];
    }
  }
}

/// `/routes/{uniId}` from RTDB, with `seed/mersin.json` shown first
/// and kept whenever the live node is missing or unusable.
class FirebaseUniversityConfigRepository implements UniversityConfigRepository {
  FirebaseUniversityConfigRepository({FirebaseDatabase? database})
      : _nodes = _RingNodes(database),
        _fallback = MockUniversityConfigRepository(const SeedLoader());

  final _RingNodes _nodes;
  final MockUniversityConfigRepository _fallback;

  @override
  Future<UniversityConfig?> getConfig(String uniId) async {
    final parsed = await _nodes.routeOnce(uniId);
    return parsed?.config ?? await _fallback.getConfig(uniId);
  }

  @override
  Stream<UniversityConfig?> watchConfig(String uniId) async* {
    final seed = await _fallback.getConfig(uniId);
    yield seed;
    await for (final parsed in _nodes.routeStream(uniId)) {
      yield parsed?.config ?? seed;
    }
  }
}

class FirebaseRouteRepository implements RouteRepository {
  FirebaseRouteRepository({FirebaseDatabase? database})
      : _nodes = _RingNodes(database),
        _fallback = MockRouteRepository(const SeedLoader());

  final _RingNodes _nodes;
  final MockRouteRepository _fallback;

  @override
  Future<List<CampusRoute>> getRoutes(String uniId) async {
    final parsed = await _nodes.routeOnce(uniId);
    return parsed?.routes ?? await _fallback.getRoutes(uniId);
  }

  @override
  Stream<List<CampusRoute>> watchRoutes(String uniId) async* {
    final seed = await _fallback.getRoutes(uniId);
    yield seed;
    await for (final parsed in _nodes.routeStream(uniId)) {
      yield parsed?.routes ?? seed;
    }
  }
}

class FirebaseStopRepository implements StopRepository {
  FirebaseStopRepository({FirebaseDatabase? database})
      : _nodes = _RingNodes(database),
        _fallback = MockStopRepository(const SeedLoader());

  final _RingNodes _nodes;
  final MockStopRepository _fallback;

  @override
  Future<List<CampusStop>> getStops(String uniId) async {
    final parsed = await _nodes.routeOnce(uniId);
    return parsed?.stops ?? await _fallback.getStops(uniId);
  }

  @override
  Stream<List<CampusStop>> watchStops(String uniId) async* {
    final seed = await _fallback.getStops(uniId);
    yield seed;
    await for (final parsed in _nodes.routeStream(uniId)) {
      yield parsed?.stops ?? seed;
    }
  }
}

class FirebaseTimetableRepository implements TimetableRepository {
  FirebaseTimetableRepository({FirebaseDatabase? database})
      : _nodes = _RingNodes(database),
        _fallback = MockTimetableRepository(const SeedLoader());

  final _RingNodes _nodes;
  final MockTimetableRepository _fallback;

  @override
  Future<List<Timetable>> getTimetables(String uniId) async {
    final live = await _nodes.timetablesOnce(uniId);
    return live.isNotEmpty ? live : await _fallback.getTimetables(uniId);
  }

  @override
  Stream<List<Timetable>> watchTimetables(String uniId) async* {
    final seed = await _fallback.getTimetables(uniId);
    yield seed;
    await for (final live in _nodes.timetableStream(uniId)) {
      yield live.isNotEmpty ? live : seed;
    }
  }
}

class FirebaseAnnouncementRepository implements AnnouncementRepository {
  FirebaseAnnouncementRepository() : _fallback = MockAnnouncementRepository();

  final MockAnnouncementRepository _fallback;

  @override
  Stream<List<Announcement>> watchAnnouncements(String uniId) =>
      _fallback.watchAnnouncements(uniId);
}
