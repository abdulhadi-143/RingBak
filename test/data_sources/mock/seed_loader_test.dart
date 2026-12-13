import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ringbak/data_sources/mock/seed_loader.dart';
import 'package:ringbak/features/map/domain/campus_route.dart';
import 'package:ringbak/features/map/presentation/polyline_decoder.dart';
import 'package:ringbak/features/tracking/domain/ring_telemetry.dart';

void main() {
  group('SeedLoader', () {
    test('parses the 11-stop bidirectional seed/mersin.json', () {
      final raw = File('seed/mersin.json').readAsStringSync();
      const loader = SeedLoader();
      final bundle = loader.parseJsonString(raw);

      expect(bundle.university.id, 'mersin_ciftlikkoy');
      expect(bundle.university.hasSurveyedBounds, isTrue);
      expect(bundle.routes, hasLength(2));
      expect(bundle.routes.first.encodedPolyline, isNull);
      expect(bundle.stops, hasLength(22));
      expect(bundle.stops.every((s) => s.isPlaced), isTrue);
      expect(bundle.stops.every((s) => s.order != null), isTrue);
      expect(bundle.routes.map((r) => r.direction), [
        RingDirections.dormsToCampus,
        RingDirections.campusToDorms,
      ]);
      for (final route in bundle.routes) {
        final stops = RingTelemetry.stopsForRoute(bundle.stops, route);
        expect(stops, hasLength(11));
        expect(stops.map((s) => s.order), [
          for (var i = 1; i <= 11; i++) i,
        ]);
      }
      final outbound = RingTelemetry.stopsForRoute(
        bundle.stops,
        bundle.routes.first,
      );
      expect(outbound.first.localizedName('tr'), 'KYK Kız Yurdu');
      expect(outbound.last.localizedName('tr'), 'Üniversite Kapısı');
      expect(bundle.timetables, hasLength(1));
      expect(bundle.timetables.single.departureTimes.first, '07:30');
    });
  });

  group('PolylineDecoder', () {
    test('decodes standard encoded polyline coordinates', () {
      final points = PolylineDecoder.decode('_p~iF~ps|U_ulLnnqC_mqNvxq`@');
      expect(points, hasLength(3));
      expect(points[0].lat, closeTo(38.5, 0.001));
      expect(points[0].lng, closeTo(-120.2, 0.001));
      expect(points[1].lat, closeTo(40.7, 0.001));
      expect(points[1].lng, closeTo(-120.95, 0.001));
    });
  });
}
