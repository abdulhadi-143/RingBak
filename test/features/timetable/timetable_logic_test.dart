import 'package:flutter_test/flutter_test.dart';
import 'package:ringbak/features/timetable/domain/timetable.dart';
import 'package:ringbak/features/timetable/domain/timetable_logic.dart';

void main() {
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
