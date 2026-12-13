import 'package:flutter_test/flutter_test.dart';
import 'package:ringbak/data_sources/ring_data_parser.dart';
import 'package:ringbak/features/timetable/domain/timetable.dart';

void main() {
  group('RingDataParser', () {
    test('parses loosely typed RTDB maps and index-keyed stop lists', () {
      final parsed = RingDataParser.parseRoute('mersin_ciftlikkoy', {
        'name': 'Çiftlikköy Kampüs Ring Hattı',
        'staleThresholdSeconds': 180,
        'directions': {
          'campus_to_dorms': {
            'label': 'Kampüsten → Yurda',
            'stops': [
              {
                'id': 'b',
                'order': 1,
                'name': 'Üniversite Kapısı',
                'lat': 36.7812207,
                'lng': 34.5315521,
                'etaOffsetMin': 0,
              },
            ],
          },
          'dorms_to_campus': {
            'label': 'Yurttan → Kampüse',
            'stops': {
              '1': {
                'id': 'a2',
                'order': 2,
                'name': 'İkinci',
                'lat': 36.79,
                'lng': 34.53,
              },
              '0': {
                'id': 'a1',
                'order': 1,
                'name': 'Birinci',
                'lat': 36.7894771,
                'lng': 34.538258,
                'etaOffsetMin': 0,
              },
              '2': {'id': 'broken', 'name': 'Koordinatsız'},
            },
          },
        },
      });

      expect(parsed, isNotNull);
      expect(parsed!.routes.map((r) => r.direction), [
        'dorms_to_campus',
        'campus_to_dorms',
      ]);
      expect(parsed.routes.first.staleThresholdSeconds, 180);
      expect(parsed.stops.map((s) => s.id), ['a1', 'a2', 'b']);
      expect(parsed.config.hasSurveyedBounds, isTrue);
    });

    test('unusable route data reads as null so seed can take over', () {
      expect(RingDataParser.parseRoute('x', null), isNull);
      expect(
        RingDataParser.parseRoute('x', <String, Object?>{
          'directions': <String, Object?>{},
        }),
        isNull,
      );
      expect(
        RingDataParser.parseRoute('x', {
          'directions': {
            'dorms_to_campus': {'stops': <Object?>[]},
          },
        }),
        isNull,
      );
    });

    test('timetables skip empty days', () {
      final tables = RingDataParser.parseTimetables('mersin_ciftlikkoy', {
        'weekday': ['07:30', '07:50'],
        'weekend': <Object?>[],
      });
      expect(tables, hasLength(1));
      expect(tables.single.dayType, DayType.weekday);
      expect(tables.single.departureTimes, ['07:30', '07:50']);
      expect(RingDataParser.parseTimetables('x', null), isEmpty);
    });
  });
}
