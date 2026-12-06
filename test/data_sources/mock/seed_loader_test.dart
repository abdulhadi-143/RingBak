import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ringbak/data_sources/mock/seed_loader.dart';
import 'package:ringbak/features/map/presentation/polyline_decoder.dart';

void main() {
  group('SeedLoader', () {
    test('parses seed/mersin.json and keeps TODO(survey) coordinates null', () {
      final raw = File('seed/mersin.json').readAsStringSync();
      const loader = SeedLoader();
      final bundle = loader.parseJsonString(raw);

      expect(bundle.university.id, 'mersin_ciftlikkoy');
      expect(bundle.university.hasSurveyedBounds, isFalse);
      expect(bundle.routes, hasLength(1));
      expect(bundle.routes.first.encodedPolyline, isNull);
      expect(bundle.stops, hasLength(7));
      expect(bundle.stops.every((s) => !s.isPlaced), isTrue);
      expect(bundle.stops.every((s) => s.order == null), isTrue);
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
