import 'package:flutter_test/flutter_test.dart';
import 'package:ringbak/features/timetable/domain/timetable.dart';
import 'package:ringbak/features/timetable/domain/timetable_logic.dart';

void main() {
  const blocks = [
    FrequencyBlock(start: '07:45', end: '10:00', everyMinutes: 5),
    FrequencyBlock(start: '16:15', end: '17:00', everyMinutes: 5),
  ];
  const dorms = Timetable(
    id: 'w-dorms',
    routeId: 'mersin',
    dayType: DayType.weekday,
    departureTimes: ['10:30', '10:45', '16:15'],
    direction: 'dorms_to_campus',
    origin: 'Yurtlar Bölgesi',
    frequencyBlocks: blocks,
  );
  const campus = Timetable(
    id: 'w-campus',
    routeId: 'mersin',
    dayType: DayType.weekday,
    departureTimes: ['10:15', '10:30', '16:00'],
    direction: 'campus_to_dorms',
    origin: 'Kampüs Girişi',
    frequencyBlocks: blocks,
  );

  group('TimetableLogic', () {
    test('highlights the next non-cancelled trip as clock advances', () {
      const trips = [
        TripEntry(departureTime: '08:00'),
        TripEntry(departureTime: '08:30', status: TripOverrideStatus.cancelled),
        TripEntry(departureTime: '09:00', status: TripOverrideStatus.delayed, delayMinutes: 10),
        TripEntry(departureTime: '09:30'),
      ];

      expect(
        TimetableLogic.findNextTripIndex(trips, DateTime(2026, 12, 5, 7, 50)),
        0,
      );
      expect(
        TimetableLogic.findNextTripIndex(trips, DateTime(2026, 12, 5, 8, 15)),
        2, // skips 08:30 cancelled
      );
      expect(
        TimetableLogic.findNextTripIndex(trips, DateTime(2026, 12, 5, 9, 05)),
        2, // 09:00 delayed by 10m -> 09:10
      );
      expect(
        TimetableLogic.findNextTripIndex(trips, DateTime(2026, 12, 5, 9, 45)),
        isNull,
      );
    });

    test('tripsForDay is empty for absent or empty weekend data', () {
      const weekdayOnly = [
        Timetable(
          id: 'w',
          routeId: 'mersin',
          dayType: DayType.weekday,
          departureTimes: ['07:30'],
        ),
      ];
      // Parser drops `weekend: []`: no weekend table at all.
      expect(TimetableLogic.tripsForDay(weekdayOnly, DayType.weekend), isEmpty);
      // A weekend table that exists but carries no usable times.
      expect(
        TimetableLogic.tripsForDay(
          const [
            ...weekdayOnly,
            Timetable(
              id: 'we',
              routeId: 'mersin',
              dayType: DayType.weekend,
              departureTimes: ['', '  '],
            ),
          ],
          DayType.weekend,
        ),
        isEmpty,
      );
      expect(TimetableLogic.tripsForDay(const [], DayType.weekend), isEmpty);
    });

    test('tripsForDay returns weekend times once the data has them', () {
      final trips = TimetableLogic.tripsForDay(
        const [
          Timetable(
            id: 'we-empty',
            routeId: 'mersin',
            dayType: DayType.weekend,
            departureTimes: [],
          ),
          Timetable(
            id: 'we',
            routeId: 'mersin',
            dayType: DayType.weekend,
            departureTimes: ['09:00', '11:00'],
          ),
          Timetable(
            id: 'w',
            routeId: 'mersin',
            dayType: DayType.weekday,
            departureTimes: ['07:30'],
          ),
        ],
        DayType.weekend,
      );
      expect(trips.map((t) => t.departureTime), ['09:00', '11:00']);
    });

    test('tripsForDay is direction-aware and never borrows a direction',
        () {
      expect(
        TimetableLogic.tripsForDay(
          const [dorms, campus],
          DayType.weekday,
          direction: 'campus_to_dorms',
        ).map((t) => t.departureTime),
        ['10:15', '10:30', '16:00'],
      );
      expect(
        TimetableLogic.tableForDay(
          const [dorms],
          DayType.weekday,
          direction: 'campus_to_dorms',
        ),
        isNull,
      );
      // An old generic table still serves either direction.
      const generic = Timetable(
        id: 'w',
        routeId: 'mersin',
        dayType: DayType.weekday,
        departureTimes: ['07:30'],
      );
      expect(
        TimetableLogic.tableForDay(
          const [generic],
          DayType.weekday,
          direction: 'campus_to_dorms',
        ),
        generic,
      );
    });

    test('nextService walks blocks and exact departures in order', () {
      NextTimetableService? at(Timetable table, int hour, int minute) {
        return TimetableLogic.nextService(
          table,
          DateTime(2026, 12, 14, hour, minute), // a Monday
        );
      }

      // Before the morning block: the block start, not the 10:15 exact.
      expect(at(campus, 7, 0)?.kind, NextServiceKind.frequencyBlockStart);
      expect(at(campus, 7, 0)?.time, '07:45');
      // Inside it, ends inclusive: every 5 minutes.
      expect(at(campus, 8, 30)?.kind, NextServiceKind.frequencyBlock);
      expect(at(campus, 10, 0)?.kind, NextServiceKind.frequencyBlock);
      // Between the block and the first exact departure, per direction.
      expect(at(campus, 10, 1)?.kind, NextServiceKind.exactDeparture);
      expect(at(campus, 10, 1)?.time, '10:15');
      expect(at(dorms, 10, 1)?.time, '10:30');
      // After the last Kampüs exact, the afternoon block is next.
      expect(at(campus, 16, 5)?.kind, NextServiceKind.frequencyBlockStart);
      expect(at(campus, 16, 5)?.time, '16:15');
      // The 16:15 Yurtlar exact ties the block start and wins the tie.
      expect(at(dorms, 16, 10)?.kind, NextServiceKind.exactDeparture);
      expect(at(dorms, 16, 10)?.time, '16:15');
      expect(at(dorms, 16, 15)?.kind, NextServiceKind.frequencyBlock);
      expect(at(dorms, 17, 0)?.kind, NextServiceKind.frequencyBlock);
      // After service there is nothing: exam service is never promised.
      expect(at(dorms, 17, 1), isNull);
      expect(at(campus, 23, 0), isNull);
    });

    test('resolveTimetables keeps the directional seed over an old '
        'generic live weekday', () {
      const genericLive = Timetable(
        id: 'live-w',
        routeId: 'mersin',
        dayType: DayType.weekday,
        departureTimes: ['07:30', '21:30'],
      );
      const liveWeekend = Timetable(
        id: 'live-we',
        routeId: 'mersin',
        dayType: DayType.weekend,
        departureTimes: ['09:00'],
      );
      const liveDorms = Timetable(
        id: 'live-dorms',
        routeId: 'mersin',
        dayType: DayType.weekday,
        departureTimes: ['11:00'],
        direction: 'dorms_to_campus',
      );

      // Old generic live weekday never overrides the official seed,
      // while a live weekend the seed does not carry still lands.
      expect(
        TimetableLogic.resolveTimetables(
          live: const [genericLive, liveWeekend],
          seed: const [dorms, campus],
        ).map((t) => t.id),
        ['w-dorms', 'w-campus', 'live-we'],
      );
      // Directional live data wins outright.
      expect(
        TimetableLogic.resolveTimetables(
          live: const [liveDorms],
          seed: const [dorms, campus],
        ).map((t) => t.id),
        ['live-dorms'],
      );
      // The generic list is used only when the seed is unavailable.
      expect(
        TimetableLogic.resolveTimetables(
          live: const [genericLive],
          seed: const [],
        ).map((t) => t.id),
        ['live-w'],
      );
    });

    test('resolves weekday vs weekend day types', () {
      expect(
        TimetableLogic.defaultDayTypeForDate(DateTime(2026, 12, 4)), // Friday
        DayType.weekday,
      );
      expect(
        TimetableLogic.defaultDayTypeForDate(DateTime(2026, 12, 5)), // Saturday
        DayType.weekend,
      );
    });
  });
}
