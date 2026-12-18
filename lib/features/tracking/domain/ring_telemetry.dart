import 'dart:math' as math;

import 'package:ringbak/features/map/domain/campus_route.dart';
import 'package:ringbak/features/map/domain/campus_stop.dart';
import 'package:ringbak/features/map/domain/geo_point.dart';
import 'package:ringbak/features/tracking/domain/eta_engine.dart';
import 'package:ringbak/features/tracking/domain/live_fix.dart';

class WalkToStopInfo {
  const WalkToStopInfo({
    required this.meters,
    required this.walkMinutes,
    required this.googleMapsUrl,
    required this.appleMapsUrl,
  });

  final int meters;
  final int walkMinutes;
  final String googleMapsUrl;
  final String appleMapsUrl;
}

enum ApproachingRingState { idle, arrived, approaching, enRoute, stale }

class ApproachingRingStatus {
  const ApproachingRingStatus({
    required this.state,
    required this.label,
    required this.meters,
    required this.etaMinutes,
    required this.ringRadiusMeters,
    required this.isStale,
    required this.ageSeconds,
  });

  final ApproachingRingState state;
  final String label;
  final int? meters;
  final int? etaMinutes;
  final int ringRadiusMeters;
  final bool isStale;
  final int ageSeconds;
}

/// Dart port of `src/lib/ringTelemetry.ts`: walking links, the
/// approaching-ring status, and small pure helpers shared by the
/// student map and the driver simulator.
abstract final class RingTelemetry {
  static const double fallbackSpeedKmh = 24;
  static const int defaultStaleThresholdSeconds = 180;

  static double distanceMeters(GeoPoint a, GeoPoint b) {
    return EtaEngine.distanceMeters(a, b);
  }

  /// 24 km/h when the reported speed is missing, zero, or implausibly
  /// low, matching `getApproachingRingStatus` in the TypeScript helper.
  static double effectiveSpeedKmh(LiveFix? shuttle) {
    final speed = shuttle?.speedKmh ?? 0;
    return speed > 4 ? speed : fallbackSpeedKmh;
  }

  static WalkToStopInfo walkToStop({
    required GeoPoint user,
    required GeoPoint stop,
  }) {
    final meters = distanceMeters(user, stop).round();
    return WalkToStopInfo(
      meters: meters,
      walkMinutes: math.max(1, (meters / (1.35 * 60)).round()),
      googleMapsUrl: 'https://www.google.com/maps/dir/?api=1'
          '&origin=${user.lat},${user.lng}'
          '&destination=${stop.lat},${stop.lng}&travelmode=walking',
      appleMapsUrl: 'https://maps.apple.com/?saddr=${user.lat},${user.lng}'
          '&daddr=${stop.lat},${stop.lng}&dirflg=w',
    );
  }

  static ApproachingRingStatus approachingStatus({
    required LiveFix? shuttle,
    required GeoPoint stop,
    int staleThresholdSeconds = defaultStaleThresholdSeconds,
    int? nowMs,
  }) {
    if (shuttle == null) {
      return const ApproachingRingStatus(
        state: ApproachingRingState.idle,
        label: 'Sonraki sefer',
        meters: null,
        etaMinutes: null,
        ringRadiusMeters: 60,
        isStale: false,
        ageSeconds: 0,
      );
    }

    final now = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    final ageMs = now - shuttle.timestamp.millisecondsSinceEpoch;
    final ageSeconds = math.max(0, ageMs ~/ 1000);
    final isStale = ageMs > staleThresholdSeconds * 1000;
    final meters = distanceMeters(
      GeoPoint(lat: shuttle.lat, lng: shuttle.lng),
      stop,
    ).round();
    final speedMps = effectiveSpeedKmh(shuttle) * 1000 / 3600;
    final etaMinutes = math.max(1, (meters / speedMps / 60).round());
    final staleSuffix = 'Son veri $ageSeconds sn önce';

    if (meters <= 35) {
      return ApproachingRingStatus(
        state: isStale
            ? ApproachingRingState.stale
            : ApproachingRingState.arrived,
        label: isStale ? 'Durakta ($staleSuffix)' : 'Durakta',
        meters: meters,
        etaMinutes: 0,
        ringRadiusMeters: 35,
        isStale: isStale,
        ageSeconds: ageSeconds,
      );
    }

    final ringRadius = math.max(35, math.min(350, meters));
    if (meters <= 400 || etaMinutes <= 2) {
      return ApproachingRingStatus(
        state: isStale
            ? ApproachingRingState.stale
            : ApproachingRingState.approaching,
        label: isStale
            ? 'Yaklaşıyor · ~$etaMinutes dk ($staleSuffix)'
            : 'Yaklaşıyor · ~$etaMinutes dk ($meters m)',
        meters: meters,
        etaMinutes: etaMinutes,
        ringRadiusMeters: ringRadius,
        isStale: isStale,
        ageSeconds: ageSeconds,
      );
    }

    return ApproachingRingStatus(
      state:
          isStale ? ApproachingRingState.stale : ApproachingRingState.enRoute,
      label: isStale
          ? '~$etaMinutes dk ($staleSuffix)'
          : '~$etaMinutes dk ($meters m)',
      meters: meters,
      etaMinutes: etaMinutes,
      ringRadiusMeters: ringRadius,
      isStale: isStale,
      ageSeconds: ageSeconds,
    );
  }

  static CampusRoute? routeForDirection(
    List<CampusRoute> routes,
    String direction,
  ) {
    for (final route in routes) {
      if (route.direction == direction) return route;
    }
    return routes.firstOrNull;
  }

  static List<CampusStop> stopsForRoute(
    List<CampusStop> stops,
    CampusRoute? route,
  ) {
    if (route == null) return const <CampusStop>[];
    final selected =
        stops.where((s) => s.routeIds.contains(route.id)).toList();
    selected.sort((a, b) => (a.order ?? 0).compareTo(b.order ?? 0));
    return selected;
  }

  /// Nearest shuttle travelling in [direction] to [stop]. Shuttles with
  /// no direction yet are only used when none matches; an opposite-
  /// direction shuttle is never presented as approaching this stop.
  static LiveFix? shuttleForDirection(
    Iterable<LiveFix> fixes,
    String direction, {
    GeoPoint? stop,
  }) {
    var candidates = fixes.where((f) => f.direction == direction).toList();
    if (candidates.isEmpty) {
      candidates = fixes.where((f) => f.direction == null).toList();
    }
    if (candidates.isEmpty) return null;
    if (stop != null) {
      candidates.sort(
        (a, b) => distanceMeters(GeoPoint(lat: a.lat, lng: a.lng), stop)
            .compareTo(distanceMeters(GeoPoint(lat: b.lat, lng: b.lng), stop)),
      );
    } else {
      candidates.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    }
    return candidates.first;
  }

  static GeoPoint interpolate(GeoPoint a, GeoPoint b, double t) {
    final clamped = t.clamp(0.0, 1.0);
    return GeoPoint(
      lat: a.lat + (b.lat - a.lat) * clamped,
      lng: a.lng + (b.lng - a.lng) * clamped,
    );
  }

  static double bearingDegrees(GeoPoint a, GeoPoint b) {
    final lat1 = a.lat * math.pi / 180;
    final lat2 = b.lat * math.pi / 180;
    final dLng = (b.lng - a.lng) * math.pi / 180;
    final y = math.sin(dLng) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLng);
    final degrees = math.atan2(y, x) * 180 / math.pi;
    return (degrees + 360) % 360;
  }
}
