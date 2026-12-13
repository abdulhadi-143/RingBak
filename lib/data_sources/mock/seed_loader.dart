import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:ringbak/core/constants/app_constants.dart';
import 'package:ringbak/data_sources/ring_data_parser.dart';
import 'package:ringbak/features/map/domain/campus_route.dart';
import 'package:ringbak/features/map/domain/campus_stop.dart';
import 'package:ringbak/features/map/domain/geo_point.dart';
import 'package:ringbak/features/map/domain/university_config.dart';
import 'package:ringbak/features/timetable/domain/timetable.dart';

/// Parsed bundle from a campus seed JSON file (e.g. `seed/mersin.json`).
class SeedBundle {
  const SeedBundle({
    required this.university,
    required this.routes,
    required this.stops,
    this.timetables = const <Timetable>[],
  });

  final UniversityConfig university;
  final List<CampusRoute> routes;
  final List<CampusStop> stops;
  final List<Timetable> timetables;
}

/// Loads campus seed JSON without inventing missing coordinates.
class SeedLoader {
  const SeedLoader({AssetBundle? bundle}) : _bundle = bundle;

  final AssetBundle? _bundle;

  Future<SeedBundle> loadFromAsset([
    String assetPath = AppConstants.defaultSeedAssetPath,
  ]) async {
    final activeBundle = _bundle ?? rootBundle;
    final raw = await activeBundle.loadString(assetPath);
    return parseJsonString(raw);
  }

  SeedBundle parseJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    if (decoded['routes'] is Map<String, dynamic>) {
      return _parseRtdbSeed(decoded);
    }
    final uniRaw = decoded['university'] as Map<String, dynamic>;
    final routesRaw = (decoded['routes'] as List<dynamic>? ?? <dynamic>[])
        .cast<Map<String, dynamic>>();
    final stopsRaw = (decoded['stops'] as List<dynamic>? ?? <dynamic>[])
        .cast<Map<String, dynamic>>();

    final university = UniversityConfig(
      id: uniRaw['id'] as String,
      names: _parseStringMap(uniRaw['name']),
      languages: (uniRaw['languages'] as List<dynamic>? ?? <dynamic>['tr'])
          .cast<String>(),
      timezone: uniRaw['timezone'] as String? ?? 'Europe/Istanbul',
      defaultCenter: SurveyParsing.parseGeoPointOrNull(
        uniRaw['defaultCenter'] as Map<String, dynamic>?,
      ),
      campusBounds: SurveyParsing.parseBoundsOrNull(
        uniRaw['campusBounds'] as Map<String, dynamic>?,
      ),
      featureFlags: _parseBoolMap(uniRaw['featureFlags']),
    );

    final routes = routesRaw.map((r) {
      return CampusRoute(
        id: r['id'] as String,
        names: _parseStringMap(r['name']),
        direction: r['direction'] as String? ?? 'loop',
        active: r['active'] as bool? ?? true,
        encodedPolyline: SurveyParsing.parseStringOrNull(r['polyline']),
      );
    }).toList();

    final stops = stopsRaw.map((s) {
      final lat = SurveyParsing.parseDoubleOrNull(s['lat']);
      final lng = SurveyParsing.parseDoubleOrNull(s['lng']);
      return CampusStop(
        id: s['id'] as String,
        names: _parseStringMap(s['names']),
        routeIds:
            (s['routeIds'] as List<dynamic>? ?? <dynamic>[]).cast<String>(),
        type: StopType.fromRaw(s['type'] as String?),
        location:
            (lat != null && lng != null) ? GeoPoint(lat: lat, lng: lng) : null,
        order: SurveyParsing.parseIntOrNull(s['order']),
        accessibilityNotes: SurveyParsing.parseStringOrNull(
          s['accessibilityNotes'],
        ),
      );
    }).toList();

    return SeedBundle(university: university, routes: routes, stops: stops);
  }

  /// Parses the RTDB-shaped seed through [RingDataParser], the same
  /// code that reads the live `/routes` and `/timetables` nodes.
  SeedBundle _parseRtdbSeed(Map<String, dynamic> decoded) {
    final routesRaw = decoded['routes'] as Map<String, dynamic>;
    final entry = routesRaw.entries.first;
    final parsed = RingDataParser.parseRoute(entry.key, entry.value);
    if (parsed == null) {
      throw FormatException('Seed route ${entry.key} has no usable stops');
    }
    final timetablesRaw = decoded['timetables'];
    return SeedBundle(
      university: parsed.config,
      routes: parsed.routes,
      stops: parsed.stops,
      timetables: RingDataParser.parseTimetables(
        entry.key,
        timetablesRaw is Map<String, dynamic>
            ? timetablesRaw[entry.key]
            : null,
      ),
    );
  }

  static Map<String, String> _parseStringMap(Object? raw) {
    if (raw is! Map<String, dynamic>) return const <String, String>{};
    return raw.map((key, value) => MapEntry(key, value.toString()));
  }

  static Map<String, bool> _parseBoolMap(Object? raw) {
    if (raw is! Map<String, dynamic>) return const <String, bool>{};
    return raw.map((key, value) => MapEntry(key, value == true));
  }
}
