import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:ringbak/core/constants/app_constants.dart';
import 'package:ringbak/features/map/domain/campus_route.dart';
import 'package:ringbak/features/map/domain/campus_stop.dart';
import 'package:ringbak/features/map/domain/geo_point.dart';
import 'package:ringbak/features/map/domain/university_config.dart';

/// Parsed bundle loaded from a campus seed JSON file (e.g. `seed/mersin.json`).
class SeedBundle {
  const SeedBundle({
    required this.university,
    required this.routes,
    required this.stops,
  });

  final UniversityConfig university;
  final List<CampusRoute> routes;
  final List<CampusStop> stops;
}

/// Loads and validates campus seed JSON without inventing missing coordinates.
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
        routeIds: (s['routeIds'] as List<dynamic>? ?? <dynamic>[]).cast<String>(),
        type: StopType.fromRaw(s['type'] as String?),
        location: (lat != null && lng != null) ? GeoPoint(lat: lat, lng: lng) : null,
        order: SurveyParsing.parseIntOrNull(s['order']),
        accessibilityNotes: SurveyParsing.parseStringOrNull(
          s['accessibilityNotes'],
        ),
      );
    }).toList();

    return SeedBundle(university: university, routes: routes, stops: stops);
  }

  /// Parses the finalized RTDB-shaped seed: routes keyed by id, each with
  /// bidirectional 11-stop directions and surveyed coordinates.
  SeedBundle _parseRtdbSeed(Map<String, dynamic> decoded) {
    final routesRaw = decoded['routes'] as Map<String, dynamic>;
    final entry = routesRaw.entries.first;
    final route = entry.value as Map<String, dynamic>;
    final directions =
        route['directions'] as Map<String, dynamic>? ?? <String, dynamic>{};
    final routes = <CampusRoute>[];
    final stops = <CampusStop>[];
    for (final dir in directions.entries) {
      final data = dir.value as Map<String, dynamic>;
      final routeId = '${entry.key}_${dir.key}';
      routes.add(
        CampusRoute(
          id: routeId,
          names: {'tr': (data['label'] as String?) ?? dir.key},
          direction: dir.key,
          active: true,
        ),
      );
      for (final raw in (data['stops'] as List<dynamic>? ?? <dynamic>[])
          .cast<Map<String, dynamic>>()) {
        final lat = SurveyParsing.parseDoubleOrNull(raw['lat']);
        final lng = SurveyParsing.parseDoubleOrNull(raw['lng']);
        stops.add(
          CampusStop(
            id: raw['id'] as String,
            names: {'tr': raw['name'] as String},
            routeIds: [routeId],
            type: StopType.stop,
            location:
                (lat != null && lng != null)
                    ? GeoPoint(lat: lat, lng: lng)
                    : null,
            order: SurveyParsing.parseIntOrNull(raw['order']),
          ),
        );
      }
    }
    final placed = stops.where((s) => s.location != null).toList();
    double avg(double Function(CampusStop) f) =>
        placed.map(f).reduce((a, b) => a + b) / placed.length;
    double extreme(double Function(CampusStop) f, bool max) => placed
        .map(f)
        .reduce((a, b) => max ? (a > b ? a : b) : (a < b ? a : b));
    return SeedBundle(
      university: UniversityConfig(
        id: entry.key,
        names: {'tr': (route['name'] as String?) ?? entry.key},
        languages: const ['tr', 'en'],
        timezone: 'Europe/Istanbul',
        defaultCenter: placed.isEmpty
            ? null
            : GeoPoint(
                lat: avg((s) => s.location!.lat),
                lng: avg((s) => s.location!.lng),
              ),
        campusBounds: placed.isEmpty
            ? null
            : CampusBounds(
                north: extreme((s) => s.location!.lat, true),
                south: extreme((s) => s.location!.lat, false),
                east: extreme((s) => s.location!.lng, true),
                west: extreme((s) => s.location!.lng, false),
              ),
      ),
      routes: routes,
      stops: stops,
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
