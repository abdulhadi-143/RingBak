import 'package:flutter_test/flutter_test.dart';
import 'package:ringbak/features/map/domain/campus_route.dart';
import 'package:ringbak/features/map/domain/geo_point.dart';
import 'package:ringbak/features/tracking/domain/live_fix.dart';
import 'package:ringbak/features/tracking/domain/ring_telemetry.dart';

void main() {
  const stop = GeoPoint(lat: 36.79, lng: 34.53);
  const nowMs = 1765620000000;

  LiveFix shuttle({
    double lat = 36.79,
    double speedKmh = 0,
    int ageMs = 0,
    String? direction = RingDirections.dormsToCampus,
    String busId = 'bus_pilot_01',
  }) {
    return LiveFix(
      uniId: 'mersin_ciftlikkoy',
      busId: busId,
      shiftId: 'shift_1',
      lat: lat,
      lng: 34.53,
      speedMps: speedKmh / 3.6,
      heading: 0,
      accuracyMeters: 5,
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        nowMs - ageMs,
        isUtc: true,
      ),
      source: FixSource.mock,
      direction: direction,
    );
  }

  group('RingTelemetry.approachingStatus', () {
    test('idle without a shuttle', () {
      final status = RingTelemetry.approachingStatus(
        shuttle: null,
        stop: stop,
        nowMs: nowMs,
      );
      expect(status.state, ApproachingRingState.idle);
      expect(status.label, 'Sonraki sefer');
      expect(status.ringRadiusMeters, 60);
    });

    test('arrived within 35 metres', () {
      final status = RingTelemetry.approachingStatus(
        shuttle: shuttle(lat: 36.7902),
        stop: stop,
        nowMs: nowMs,
      );
      expect(status.state, ApproachingRingState.arrived);
      expect(status.label, 'Durakta');
      expect(status.meters, 22);
      expect(status.etaMinutes, 0);
    });

    test('approaching with the 24 km/h fallback speed', () {
      final status = RingTelemetry.approachingStatus(
        shuttle: shuttle(lat: 36.793),
        stop: stop,
        nowMs: nowMs,
      );
      expect(status.state, ApproachingRingState.approaching);
      expect(status.label, 'Yaklaşıyor · ~1 dk (334 m)');
      expect(status.ringRadiusMeters, 334);
    });

    test('en route caps the ring and uses a real speed when present', () {
      final fallback = RingTelemetry.approachingStatus(
        shuttle: shuttle(lat: 36.81),
        stop: stop,
        nowMs: nowMs,
      );
      expect(fallback.state, ApproachingRingState.enRoute);
      expect(fallback.label, '~6 dk (2224 m)');
      expect(fallback.ringRadiusMeters, 350);

      final fast = RingTelemetry.approachingStatus(
        shuttle: shuttle(lat: 36.81, speedKmh: 48),
        stop: stop,
        nowMs: nowMs,
      );
      expect(fast.etaMinutes, 3);
    });

    test('stale only after 180000 ms, with the last-data label', () {
      final fresh = RingTelemetry.approachingStatus(
        shuttle: shuttle(lat: 36.81, ageMs: 180000),
        stop: stop,
        nowMs: nowMs,
      );
      expect(fresh.isStale, isFalse);

      final stale = RingTelemetry.approachingStatus(
        shuttle: shuttle(lat: 36.81, ageMs: 181000),
        stop: stop,
        nowMs: nowMs,
      );
      expect(stale.state, ApproachingRingState.stale);
      expect(stale.label, '~6 dk (Son veri 181 sn önce)');
    });
  });

  test('walk info gives metres, minutes, and walking links', () {
    final walk = RingTelemetry.walkToStop(
      user: const GeoPoint(lat: 36.80, lng: 34.53),
      stop: stop,
    );
    expect(walk.meters, 1112);
    expect(walk.walkMinutes, 14);
    expect(walk.googleMapsUrl, contains('travelmode=walking'));
    expect(walk.googleMapsUrl, contains('destination=36.79,34.53'));
    expect(walk.appleMapsUrl, contains('dirflg=w'));
  });

  test('opposite-direction shuttle is never selected', () {
    final opposite = shuttle(
      lat: 36.7902,
      direction: RingDirections.campusToDorms,
    );
    expect(
      RingTelemetry.shuttleForDirection(
        [opposite],
        RingDirections.dormsToCampus,
        stop: stop,
      ),
      isNull,
    );

    final undirected = shuttle(lat: 36.81, direction: null, busId: 'bus_2');
    expect(
      RingTelemetry.shuttleForDirection(
        [opposite, undirected],
        RingDirections.dormsToCampus,
        stop: stop,
      )?.busId,
      'bus_2',
    );
  });

  test('live JSON keeps speed in km/h and rejects malformed nodes', () {
    final json = shuttle(speedKmh: 24).toJson();
    expect(json['speed'], closeTo(24, 0.001));
    expect(json['direction'], RingDirections.dormsToCampus);
    expect(json['ts'], nowMs);
    expect(LiveFix.tryFromJson(json)?.speedKmh, closeTo(24, 0.001));
    expect(LiveFix.tryFromJson({'lat': 36.79}), isNull);
    expect(
      LiveFix.tryFromJson({'lat': 'x', 'lng': 34.53, 'ts': nowMs}),
      isNull,
    );
  });
}
