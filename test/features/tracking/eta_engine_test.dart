import 'package:flutter_test/flutter_test.dart';
import 'package:ringbak/features/map/domain/geo_point.dart';
import 'package:ringbak/features/tracking/domain/eta_engine.dart';
import 'package:ringbak/features/tracking/domain/live_fix.dart';

void main() {
  group('EtaEngine', () {
    final now = DateTime.utc(2026, 12, 5, 10, 0, 30);

    LiveFix buildFix({
      required DateTime timestamp,
      double speedMps = 5.0,
      double accuracy = 8.0,
    }) {
      return LiveFix(
        uniId: 'mersin_ciftlikkoy',
        busId: 'bus_pilot_01',
        shiftId: 'shift_1',
        lat: 36.79,
        lng: 33.99,
        speedMps: speedMps,
        heading: 90,
        accuracyMeters: accuracy,
        timestamp: timestamp,
        source: FixSource.phoneGps,
      );
    }

    test('applies 8 km/h speed floor for stationary bus', () {
      final smoothed = EtaEngine.smoothSpeedMps(
        previousSmoothedMps: 0.0,
        latestRawMps: 0.0,
      );
      expect(smoothed, closeTo(8.0 / 3.6, 0.001));
    });

    test('wraps around loop when bus progress is ahead of target stop', () {
      final fix = buildFix(
        timestamp: now.subtract(const Duration(seconds: 4)),
        speedMps: 6.0,
      );
      final eta = EtaEngine.computeEta(
        fix: fix,
        nowUtc: now,
        busProgressMeters: 900,
        targetStopProgressMeters: 200,
        totalRouteMeters: 1000,
        previousSmoothedSpeedMps: 6.0,
        intermediateStops: 1,
      );

      // Remaining = 300m at 6 m/s (50s) + 20s dwell = 70s -> 2 min
      expect(eta.etaSeconds, 70);
      expect(eta.etaMinutes, 2);
      expect(eta.isStale, isFalse);
      expect(eta.gpsQuality, GpsQuality.good);
    });

    test('marks fix older than 30s as stale', () {
      final fix = buildFix(
        timestamp: now.subtract(const Duration(seconds: 45)),
      );
      final eta = EtaEngine.computeEta(
        fix: fix,
        nowUtc: now,
        busProgressMeters: 100,
        targetStopProgressMeters: 400,
        totalRouteMeters: 1000,
        previousSmoothedSpeedMps: 5.0,
      );

      expect(eta.isStale, isTrue);
      expect(eta.gpsQuality, GpsQuality.stale);
    });

    test('snaps point onto polyline segment', () {
      const polyline = [
        GeoPoint(lat: 36.790, lng: 33.990),
        GeoPoint(lat: 36.790, lng: 34.000),
      ];
      final snapped = EtaEngine.snapToRoute(
        const GeoPoint(lat: 36.790, lng: 33.995),
        polyline,
      );
      expect(snapped.progressMeters, closeTo(snapped.totalLengthMeters / 2, 5));
      expect(snapped.distanceFromRouteMeters, lessThan(2));
    });
  });
}
