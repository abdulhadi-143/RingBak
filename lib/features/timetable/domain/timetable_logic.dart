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
    final minutes = TimetableTime.minutesOrNull(departureTime) ?? 0;
    return minutes +
        (status == TripOverrideStatus.delayed ? delayMinutes : 0);
  }
}

enum NextServiceKind {
  /// Inside a frequency block right now ("every 5 minutes").
  frequencyBlock,

  /// An exact listed departure is next.
  exactDeparture,

  /// No exact departure comes first; a frequency block starts next.
  frequencyBlockStart,
}

/// The next service a student can actually catch. [block] is set for
/// both frequency kinds, and [time] is the exact departure or the
/// block start.
class NextTimetableService {
  const NextTimetableService({
    required this.kind,
    required this.time,
    this.block,
  });

  final NextServiceKind kind;
  final String time; // HH:mm
  final FrequencyBlock? block;
}

/// Pure Dart timetable evaluation so widget clock changes move
/// highlights cleanly.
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

  /// The table serving [dayType] in [direction], straight from the data.
  ///
  /// Null when no table for that day carries service at all (the parser
  /// drops an empty `weekend: []`), so callers show one honest
  /// no-service state instead of a blank list. Directional data is
  /// never borrowed across directions: a direction it does not list
  /// has no service. An old generic table serves either direction, and
  /// another day's times are never borrowed. With no [direction], the
  /// first table with service that day is returned.
  static Timetable? tableForDay(
    List<Timetable> tables,
    DayType dayType, {
    String? direction,
  }) {
    final forDay = tables
        .where((t) => t.dayType == dayType && t.hasService)
        .toList();
    if (forDay.isEmpty) return null;
    if (direction == null) return forDay.first;
    final directional = forDay.where((t) => t.isDirectional).toList();
    if (directional.isEmpty) return forDay.first;
    return directional.where((t) => t.direction == direction).firstOrNull;
  }

  /// Exact departures listed for [dayType] in [direction].
  ///
  /// Frequency blocks are not expanded into invented departures; read
  /// them from [tableForDay] and [nextService]. Empty can therefore
  /// mean "blocks only", so no-service states key off [tableForDay].
  static List<TripEntry> tripsForDay(
    List<Timetable> tables,
    DayType dayType, {
    String? direction,
  }) {
    final table = tableForDay(tables, dayType, direction: direction);
    if (table == null) return const <TripEntry>[];
    return _sortedTimes(table)
        .map((t) => TripEntry(departureTime: t))
        .toList();
  }

  /// The next service in [table] at [now]: a frequency block the
  /// student is inside (ends inclusive), else the earlier of the next
  /// exact departure and the next block start, exact first on a tie
  /// (the 16:15 Yurtlar departure is also the afternoon block start).
  /// Null after the last service; exam-period service is not modelled,
  /// so it is never a candidate.
  static NextTimetableService? nextService(Timetable table, DateTime now) {
    final nowMinutes = now.hour * 60 + now.minute;
    final blocks = table.frequencyBlocks.toList()
      ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
    for (final block in blocks) {
      if (block.containsMinutes(nowMinutes)) {
        return NextTimetableService(
          kind: NextServiceKind.frequencyBlock,
          time: block.start,
          block: block,
        );
      }
    }
    final exact = _sortedTimes(table)
        .where((t) => (TimetableTime.minutesOrNull(t) ?? 0) >= nowMinutes)
        .firstOrNull;
    final nextBlock =
        blocks.where((b) => b.startMinutes > nowMinutes).firstOrNull;
    if (exact != null &&
        (nextBlock == null ||
            (TimetableTime.minutesOrNull(exact) ?? 0) <=
                nextBlock.startMinutes)) {
      return NextTimetableService(
        kind: NextServiceKind.exactDeparture,
        time: exact,
      );
    }
    if (nextBlock != null) {
      return NextTimetableService(
        kind: NextServiceKind.frequencyBlockStart,
        time: nextBlock.start,
        block: nextBlock,
      );
    }
    return null;
  }

  /// Live-versus-seed precedence, per day: directional live RTDB wins.
  /// An old generic live weekday list never overrides the official
  /// directional seed — it is used only when the seed is unavailable
  /// or unusable. A live weekend (or a generic live weekday over a
  /// generic seed) still wins, and the seed fills days the live node
  /// does not carry. Same rule as the web `mergeTimetableData`.
  static List<Timetable> resolveTimetables({
    required List<Timetable> live,
    required List<Timetable> seed,
  }) {
    final tables = <Timetable>[];
    for (final dayType in DayType.values) {
      List<Timetable> serving(List<Timetable> source) => source
          .where((t) => t.dayType == dayType && t.hasService)
          .toList();
      final liveDay = serving(live);
      final seedDay = serving(seed);
      final liveDirectional =
          liveDay.where((t) => t.isDirectional).toList();
      final seedDirectional =
          seedDay.where((t) => t.isDirectional).toList();
      if (liveDirectional.isNotEmpty) {
        tables.addAll(liveDirectional);
      } else if (dayType == DayType.weekday && seedDirectional.isNotEmpty) {
        tables.addAll(seedDirectional);
      } else if (liveDay.isNotEmpty) {
        tables.addAll(liveDay);
      } else {
        tables.addAll(seedDay);
      }
    }
    return tables;
  }

  static List<String> _sortedTimes(Timetable table) {
    final times = table.departureTimes
        .where(TimetableTime.isDeparture)
        .toSet()
        .toList()
      ..sort(
        (a, b) => (TimetableTime.minutesOrNull(a) ?? 0)
            .compareTo(TimetableTime.minutesOrNull(b) ?? 0),
      );
    return times;
  }

  static DayType defaultDayTypeForDate(DateTime date) {
    if (date.weekday == DateTime.saturday || date.weekday == DateTime.sunday) {
      return DayType.weekend;
    }
    return DayType.weekday;
  }
}
