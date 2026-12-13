import 'package:ringbak/features/timetable/domain/timetable.dart';

enum TripOverrideStatus { onTime, delayed, cancelled }

class TripEntry {
  const TripEntry({
    required this.departureTime,
    this.status = TripOverrideStatus.onTime,
    this.delayMinutes = 0,
  });

  final String departureTime; // HH:mm
  final TripOverrideStatus status;
  final int delayMinutes;

  int get minutesFromMidnight {
    final parts = departureTime.split(':');
    if (parts.length != 2) return 0;
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    return h * 60 + m + (status == TripOverrideStatus.delayed ? delayMinutes : 0);
  }
}

/// Pure Dart timetable evaluation so widget clock changes move highlights cleanly.
abstract final class TimetableLogic {
  static int? findNextTripIndex(List<TripEntry> trips, DateTime now) {
    final nowMinutes = now.hour * 60 + now.minute;
    for (var i = 0; i < trips.length; i++) {
      if (trips[i].status == TripOverrideStatus.cancelled) continue;
      if (trips[i].minutesFromMidnight >= nowMinutes) {
        return i;
      }
    }
    return null;
  }

  /// Departures listed for [dayType], straight from the data.
  ///
  /// Empty when no table for that day exists at all (the parser drops
  /// an empty `weekend: []`) and also when a table exists but carries
  /// no times, so callers show one honest no-service state instead of
  /// a blank list. A later table with real times wins over an empty
  /// earlier one, and another day's times are never borrowed.
  static List<TripEntry> tripsForDay(
    List<Timetable> tables,
    DayType dayType,
  ) {
    for (final table in tables) {
      if (table.dayType != dayType) continue;
      final times =
          table.departureTimes.where((t) => t.trim().isNotEmpty).toList();
      if (times.isEmpty) continue;
      return times.map((t) => TripEntry(departureTime: t)).toList();
    }
    return const <TripEntry>[];
  }

  static DayType defaultDayTypeForDate(DateTime date) {
    if (date.weekday == DateTime.saturday || date.weekday == DateTime.sunday) {
      return DayType.weekend;
    }
    return DayType.weekday;
  }
}
