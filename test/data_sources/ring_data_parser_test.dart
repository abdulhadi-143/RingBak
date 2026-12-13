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
      expect(tables.single.direction, isNull);
      expect(tables.single.departureTimes, ['07:30', '07:50']);
      expect(RingDataParser.parseTimetables('x', null), isEmpty);
    });

    test('official directional shape keeps blocks, origins, and exact '
        'times apart, and leaves exam service unmodelled', () {
      final tables = RingDataParser.parseTimetables('mersin_ciftlikkoy', {
        'weekday': {
          'source': {'title': 'MEÜ 2026-2027', 'url': 'https://example.edu'},
          'frequencyBlocks': [
            {'start': '07:45', 'end': '10:00', 'everyMinutes': 5},
            {'start': '16:15', 'end': '17:00', 'everyMinutes': 5},
          ],
          'departures': {
            'campus_to_dorms': {
              'origin': 'Kampüs Girişi',
              'times': ['10:15', '10:30', '16:00'],
            },
            'dorms_to_campus': {
              'origin': 'Yurtlar Bölgesi',
              'times': ['10:30', '10:45', '16:15'],
            },
          },
          'examPeriod': {
            'route': 'KYK Kız Öğrenci Yurdu ↔ Üniversite Kütüphanesi',
            'start': '17:00',
            'end': '24:00',
            'everyMinutes': 30,
          },
          'notes': ['Hafta sonu ring hizmeti yoktur.'],
        },
        'weekend': <Object?>[],
      });

      expect(tables.map((t) => t.direction), [
        'dorms_to_campus',
        'campus_to_dorms',
      ]);
      expect(tables.first.origin, 'Yurtlar Bölgesi');
      expect(tables.first.departureTimes, ['10:30', '10:45', '16:15']);
      expect(tables.last.origin, 'Kampüs Girişi');
      expect(tables.last.departureTimes, ['10:15', '10:30', '16:00']);
      expect(tables.first.frequencyBlocks, const [
        FrequencyBlock(start: '07:45', end: '10:00', everyMinutes: 5),
        FrequencyBlock(start: '16:15', end: '17:00', everyMinutes: 5),
      ]);
      // No departures invented inside a block, and the dateless
      // 17:00-24:00 exam service is nowhere in the normal tables.
      expect(
        tables.expand((t) => t.departureTimes),
        isNot(contains('17:00')),
      );
      expect(tables.every((t) => t.dayType == DayType.weekday), isTrue);
    });

    test('old directional lists and RTDB index-keyed lists still parse', () {
      final directional = RingDataParser.parseTimetables('x', {
        'weekday': {
          'dorms_to_campus': ['10:30'],
          'campus_to_dorms': {'1': '10:30', '0': '10:15'},
        },
      });
      expect(directional.map((t) => t.direction), [
        'dorms_to_campus',
        'campus_to_dorms',
      ]);
      expect(directional.last.departureTimes, ['10:15', '10:30']);
      expect(directional.first.frequencyBlocks, isEmpty);

      final generic = RingDataParser.parseTimetables('x', {
        'weekday': {'0': '07:30', '1': '24:00', '2': '25:00', '3': 'junk'},
      });
      expect(generic.single.direction, isNull);
      expect(generic.single.departureTimes, ['07:30']);
    });

    test('a directional day with blocks only is still service', () {
      final tables = RingDataParser.parseTimetables('x', {
        'weekday': {
          'frequencyBlocks': {
            '0': {'start': '07:45', 'end': '10:00', 'everyMinutes': 5},
          },
          'departures': {
            'dorms_to_campus': {
              'origin': 'Yurtlar Bölgesi',
              'times': <Object?>[],
            },
          },
        },
      });
      expect(tables, hasLength(1));
      expect(tables.single.departureTimes, isEmpty);
      expect(tables.single.hasService, isTrue);
    });
  });
}
