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

  /// Timetables in any of the three shapes the data has carried:
  /// the official directional day (`frequencyBlocks` plus
  /// `departures: { <direction>: { origin, times } }`, with
  /// `examPeriod` and `notes` left unmodelled so dateless exam service
  /// can never enter a countdown), old directional lists
  /// (`{ dorms_to_campus: [...], campus_to_dorms: [...] }`), and an
  /// old generic `HH:mm` list. Empty days are dropped.
  static List<Timetable> parseTimetables(String routeId, Object? raw) {
    final data = _mapOrNull(raw);
    if (data == null) return const <Timetable>[];
    final tables = <Timetable>[];
    for (final dayType in DayType.values) {
      tables.addAll(_parseTimetableDay(routeId, dayType, data[dayType.name]));
    }
    return tables;
  }

  static List<Timetable> _parseTimetableDay(
    String routeId,
    DayType dayType,
    Object? raw,
  ) {
    final day = _mapOrNull(raw);
    if (day != null) {
      final departures = _mapOrNull(day['departures']);
      final source = departures ?? day;
      const known = [
        RingDirections.dormsToCampus,
        RingDirections.campusToDorms,
      ];
      final directions = departures != null
          ? _orderedDirections(departures.keys)
          : known.where(day.containsKey).toList();
      if (directions.isNotEmpty) {
        final blocks = _frequencyBlocks(day['frequencyBlocks']);
        final tables = <Timetable>[];
        for (final direction in directions) {
          final value = source[direction];
          final entry = _mapOrNull(value);
          final times = _departureTimes(
            entry != null && entry.containsKey('times')
                ? entry['times']
                : value,
          );
          if (times.isEmpty && blocks.isEmpty) continue;
          tables.add(
            Timetable(
              id: '${routeId}_${dayType.name}_$direction',
              routeId: routeId,
              dayType: dayType,
              departureTimes: times,
              direction: direction,
              origin: entry != null && entry.containsKey('times')
                  ? SurveyParsing.parseStringOrNull(entry['origin'])
                  : null,
              frequencyBlocks: blocks,
            ),
          );
        }
        return tables;
      }
    }
    final times = _departureTimes(raw);
    if (times.isEmpty) return const <Timetable>[];
    return [
      Timetable(
        id: '${routeId}_${dayType.name}',
        routeId: routeId,
        dayType: dayType,
        departureTimes: times,
      ),
    ];
  }

  static List<String> _departureTimes(Object? raw) {
    return _listOrIndexMap(raw)
        .map(SurveyParsing.parseStringOrNull)
        .whereType<String>()
        .where(TimetableTime.isDeparture)
        .toSet()
        .toList()
      ..sort(
        (a, b) => (TimetableTime.minutesOrNull(a) ?? 0)
            .compareTo(TimetableTime.minutesOrNull(b) ?? 0),
      );
  }

  static List<FrequencyBlock> _frequencyBlocks(Object? raw) {
    final blocks = <FrequencyBlock>{};
    for (final item in _listOrIndexMap(raw)) {
      final data = _mapOrNull(item);
      final start = SurveyParsing.parseStringOrNull(data?['start']);
      final end = SurveyParsing.parseStringOrNull(data?['end']);
      final every = SurveyParsing.parseIntOrNull(data?['everyMinutes']);
      if (start == null || end == null || every == null || every <= 0) {
        continue;
      }
      final startMinutes = TimetableTime.minutesOrNull(start);
      final endMinutes = TimetableTime.minutesOrNull(
        end,
        allowEndOfDay: true,
      );
      if (startMinutes == null ||
          endMinutes == null ||
          endMinutes <= startMinutes) {
        continue;
      }
      blocks.add(
        FrequencyBlock(start: start, end: end, everyMinutes: every),
      );
    }
    return blocks.toList()
      ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
  }

  /// A list, or the index-keyed map RTDB turns a list into. Other maps
  /// are not lists, so a directional day can never read as generic.
  static List<Object?> _listOrIndexMap(Object? raw) {
    if (raw is List) return raw;
    final map = _mapOrNull(raw);
    if (map == null || map.isEmpty) return const <Object?>[];
    if (map.keys.any((k) => int.tryParse(k) == null)) {
      return const <Object?>[];
    }
    final keys = map.keys.toList()
      ..sort((a, b) => int.parse(a).compareTo(int.parse(b)));
    return [for (final key in keys) map[key]];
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
