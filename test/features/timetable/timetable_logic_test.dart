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
