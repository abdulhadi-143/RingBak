import 'package:ringbak/features/map/domain/campus_route.dart';
import 'package:ringbak/features/map/domain/campus_stop.dart';
import 'package:ringbak/features/map/domain/geo_point.dart';
import 'package:ringbak/features/map/domain/university_config.dart';
import 'package:ringbak/features/timetable/domain/timetable.dart';

class ParsedRingRoute {
  const ParsedRingRoute({
    required this.config,
    required this.routes,
    required this.stops,
  });

  final UniversityConfig config;
  final List<CampusRoute> routes;
  final List<CampusStop> stops;
}

/// One parser for the RTDB-shaped route data, used for both the live
/// `/routes/{id}` and `/timetables/{id}` nodes and the bundled
/// `seed/mersin.json` fallback, so the two can never drift apart.
///
/// RTDB values arrive as loosely typed maps, and a list with gaps can
/// arrive as a map keyed by index; both shapes are accepted. Anything
/// unusable returns null / an empty list so callers fall back to seed.
abstract final class RingDataParser {
  static ParsedRingRoute? parseRoute(String routeId, Object? raw) {
    final route = _mapOrNull(raw);
    final directions = _mapOrNull(route?['directions']);
    if (route == null || directions == null || directions.isEmpty) {
      return null;
    }
    final stale = SurveyParsing.parseIntOrNull(
      route['staleThresholdSeconds'],
    );
    final routes = <CampusRoute>[];
    final stops = <CampusStop>[];

    for (final direction in _orderedDirections(directions.keys)) {
      final data = _mapOrNull(directions[direction]);
      if (data == null) continue;
      final id = '${routeId}_$direction';
      final directionStops = <CampusStop>[];
      for (final item in _listOrEmpty(data['stops'])) {
        final stop = _mapOrNull(item);
        final stopId = SurveyParsing.parseStringOrNull(stop?['id']);
        final name = SurveyParsing.parseStringOrNull(stop?['name']);
        final lat = SurveyParsing.parseDoubleOrNull(stop?['lat']);
        final lng = SurveyParsing.parseDoubleOrNull(stop?['lng']);
        if (stop == null ||
            stopId == null ||
            name == null ||
            lat == null ||
            lng == null) {
          continue;
        }
        directionStops.add(
          CampusStop(
            id: stopId,
            names: {'tr': name},
            routeIds: [id],
            type: StopType.stop,
            location: GeoPoint(lat: lat, lng: lng),
            order: SurveyParsing.parseIntOrNull(stop['order']),
            etaOffsetMin: SurveyParsing.parseIntOrNull(stop['etaOffsetMin']),
          ),
        );
      }
      if (directionStops.isEmpty) continue;
      directionStops.sort((a, b) => (a.order ?? 0).compareTo(b.order ?? 0));
      routes.add(
        CampusRoute(
          id: id,
          names: {
            'tr': SurveyParsing.parseStringOrNull(data['label']) ?? direction,
          },
          direction: direction,
          active: true,
          staleThresholdSeconds: (stale == null || stale <= 0) ? 180 : stale,
        ),
      );
      stops.addAll(directionStops);
    }
    if (routes.isEmpty || stops.isEmpty) return null;

    double average(double Function(GeoPoint) pick) {
      final values = stops.map((s) => pick(s.location!));
      return values.reduce((a, b) => a + b) / stops.length;
    }

    double extreme(double Function(GeoPoint) pick, bool largest) {
      return stops
          .map((s) => pick(s.location!))
          .reduce((a, b) => largest ? (a > b ? a : b) : (a < b ? a : b));
    }

    return ParsedRingRoute(
      config: UniversityConfig(
        id: routeId,
        names: {
          'tr': SurveyParsing.parseStringOrNull(route['name']) ?? routeId,
        },
        languages: const ['tr', 'en'],
        timezone: 'Europe/Istanbul',
        defaultCenter: GeoPoint(
          lat: average((p) => p.lat),
          lng: average((p) => p.lng),
        ),
        campusBounds: CampusBounds(
          north: extreme((p) => p.lat, true),
          south: extreme((p) => p.lat, false),
          east: extreme((p) => p.lng, true),
          west: extreme((p) => p.lng, false),
        ),
      ),
      routes: routes,
      stops: stops,
    );
  }

  static List<Timetable> parseTimetables(String routeId, Object? raw) {
    final data = _mapOrNull(raw);
    if (data == null) return const <Timetable>[];
    final tables = <Timetable>[];
    for (final dayType in DayType.values) {
      final times = _listOrEmpty(data[dayType.name])
          .map(SurveyParsing.parseStringOrNull)
          .whereType<String>()
          .toList();
      if (times.isEmpty) continue;
      tables.add(
        Timetable(
          id: '${routeId}_${dayType.name}',
          routeId: routeId,
          dayType: dayType,
          departureTimes: times,
        ),
      );
    }
    return tables;
  }

  static List<String> _orderedDirections(Iterable<String> keys) {
    const known = [
      RingDirections.dormsToCampus,
      RingDirections.campusToDorms,
    ];
    final rest = keys.where((k) => !known.contains(k)).toList()..sort();
    return [...known.where(keys.contains), ...rest];
  }

  static Map<String, dynamic>? _mapOrNull(Object? raw) {
    if (raw is! Map) return null;
    return {
      for (final entry in raw.entries) entry.key.toString(): entry.value,
    };
  }

  static List<Object?> _listOrEmpty(Object? raw) {
    if (raw is List) return raw;
    final map = _mapOrNull(raw);
    if (map == null) return const <Object?>[];
    final keys = map.keys.toList()
      ..sort(
        (a, b) => (int.tryParse(a) ?? 0).compareTo(int.tryParse(b) ?? 0),
      );
    return [for (final key in keys) map[key]];
  }
}
