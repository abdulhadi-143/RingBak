import 'dart:math' as math;

import 'package:ringbak/features/map/domain/geo_point.dart';
import 'package:ringbak/features/tracking/domain/live_fix.dart';

enum GpsQuality { good, weak, stale }

class RouteProgressResult {
  const RouteProgressResult({
    required this.progressMeters,
    required this.totalLengthMeters,
    required this.distanceFromRouteMeters,
  });

  final double progressMeters;
  final double totalLengthMeters;
  final double distanceFromRouteMeters;
}

class EtaResult {
  const EtaResult({
    required this.etaSeconds,
    required this.etaMinutes,
    required this.smoothedSpeedMps,
    required this.gpsQuality,
    required this.fixAge,
    required this.isStale,
  });

  final int etaSeconds;
  final int etaMinutes;
  final double smoothedSpeedMps;
  final GpsQuality gpsQuality;
  final Duration fixAge;
  final bool isStale;
}

/// Pure Dart ETA and route-snapping engine (Section 9).
abstract final class EtaEngine {
  static const double earthRadiusMeters = 6371000.0;
  static const double minSpeedFloorMps = 8.0 / 3.6; // 8 km/h floor
  static const int defaultDwellSecondsPerStop = 20;
  static const Duration staleThreshold = Duration(seconds: 30);

  /// Haversine distance between two coordinates in meters.
  static double distanceMeters(GeoPoint a, GeoPoint b) {
    final dLat = _degToRad(b.lat - a.lat);
    final dLng = _degToRad(b.lng - a.lng);
    final lat1 = _degToRad(a.lat);
    final lat2 = _degToRad(b.lat);

    final h = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) *
            math.cos(lat2) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return 2 * earthRadiusMeters * math.atan2(math.sqrt(h), math.sqrt(1 - h));
  }

  /// Snaps [point] onto [polyline] and returns progress along the route in meters.
  static RouteProgressResult snapToRoute(
    GeoPoint point,
    List<GeoPoint> polyline,
  ) {
    if (polyline.length < 2) {
      return const RouteProgressResult(
        progressMeters: 0,
        totalLengthMeters: 0,
        distanceFromRouteMeters: 0,
      );
    }

    var totalLength = 0.0;
    var bestDist = double.infinity;
    var bestProgress = 0.0;

    for (var i = 0; i < polyline.length - 1; i++) {
      final a = polyline[i];
      final b = polyline[i + 1];
      final segLen = distanceMeters(a, b);
      final proj = _projectFraction(point, a, b);
      final snapped = GeoPoint(
        lat: a.lat + (b.lat - a.lat) * proj,
        lng: a.lng + (b.lng - a.lng) * proj,
      );
      final dist = distanceMeters(point, snapped);
      if (dist < bestDist) {
        bestDist = dist;
        bestProgress = totalLength + segLen * proj;
      }
      totalLength += segLen;
    }

    return RouteProgressResult(
      progressMeters: bestProgress,
      totalLengthMeters: totalLength,
      distanceFromRouteMeters: bestDist,
    );
  }

  /// Exponential moving average for speed with an 8 km/h minimum floor.
  static double smoothSpeedMps({
    required double previousSmoothedMps,
    required double latestRawMps,
    double alpha = 0.35,
  }) {
    final clampedRaw = latestRawMps < 0 ? 0.0 : latestRawMps;
    final ema = alpha * clampedRaw + (1 - alpha) * previousSmoothedMps;
    return math.max(ema, minSpeedFloorMps);
  }

  /// Computes ETA to a target stop, handling loop wrap-around and dwell time.
  static EtaResult computeEta({
    required LiveFix fix,
    required DateTime nowUtc,
    required double busProgressMeters,
    required double targetStopProgressMeters,
    required double totalRouteMeters,
    required double previousSmoothedSpeedMps,
    int intermediateStops = 0,
    int dwellSecondsPerStop = defaultDwellSecondsPerStop,
    Duration staleAfter = staleThreshold,
  }) {
    final age = nowUtc.difference(fix.timestamp);
    final isStale = age > staleAfter;
    final gpsQuality = isStale
        ? GpsQuality.stale
        : (fix.accuracyMeters <= 20 ? GpsQuality.good : GpsQuality.weak);

    final speed = smoothSpeedMps(
      previousSmoothedMps: previousSmoothedSpeedMps,
      latestRawMps: fix.speedMps,
    );

    var remainingMeters = targetStopProgressMeters - busProgressMeters;
    if (remainingMeters < 0 && totalRouteMeters > 0) {
      remainingMeters += totalRouteMeters;
    }
    if (remainingMeters < 0) remainingMeters = 0;

    final travelSeconds = remainingMeters / speed;
    final dwellSeconds =
        math.max(0, intermediateStops) * math.max(0, dwellSecondsPerStop);
    final totalSeconds = (travelSeconds + dwellSeconds).round();
    final minutes = totalSeconds == 0 ? 0 : (totalSeconds / 60).ceil();

    return EtaResult(
      etaSeconds: totalSeconds,
      etaMinutes: minutes,
      smoothedSpeedMps: speed,
      gpsQuality: gpsQuality,
      fixAge: age,
      isStale: isStale,
    );
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);

  static double _projectFraction(GeoPoint p, GeoPoint a, GeoPoint b) {
    final dx = b.lng - a.lng;
    final dy = b.lat - a.lat;
    final lenSq = dx * dx + dy * dy;
    if (lenSq == 0) return 0;
    final t = ((p.lng - a.lng) * dx + (p.lat - a.lat) * dy) / lenSq;
    return t.clamp(0.0, 1.0);
  }
}
