enum DayType { weekday, weekend, holiday }

/// `HH:mm` timetable times. `24:00` is accepted only as an end of
/// service (the exam-period note ends there), never as a departure.
abstract final class TimetableTime {
  static final RegExp _pattern = RegExp(r'^(\d{1,2}):(\d{2})$');

  static int? minutesOrNull(String value, {bool allowEndOfDay = false}) {
    final match = _pattern.firstMatch(value);
    if (match == null) return null;
    final hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    if (minute > 59) return null;
    if (hour > 23 && !(allowEndOfDay && hour == 24 && minute == 0)) {
      return null;
    }
    return hour * 60 + minute;
  }

  static bool isDeparture(String value) => minutesOrNull(value) != null;
}

/// A peak window the official timetable states only as a frequency
/// ("07:45–10:00, every 5 minutes"). No exact departures are invented
/// inside it; the ends are departures, not cut-offs, so a student at
/// 10:00 or 17:00 is still inside the block.
class FrequencyBlock {
  const FrequencyBlock({
    required this.start,
    required this.end,
    required this.everyMinutes,
  });

  final String start; // HH:mm
  final String end; // HH:mm, may be 24:00
  final int everyMinutes;

  int get startMinutes => TimetableTime.minutesOrNull(start) ?? 0;

  int get endMinutes =>
      TimetableTime.minutesOrNull(end, allowEndOfDay: true) ?? 0;

  bool containsMinutes(int minutes) =>
      startMinutes <= minutes && minutes <= endMinutes;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is FrequencyBlock &&
            start == other.start &&
            end == other.end &&
            everyMinutes == other.everyMinutes;
  }

  @override
  int get hashCode => Object.hash(start, end, everyMinutes);
}

/// One day's service in one direction, or — when [direction] is null —
/// an old generic table shared by both directions.
///
/// Exam-period service is deliberately not modelled here: the official
/// PDF gives no calendar dates for it, so it stays labelled data in the
/// seed and can never enter the normal countdown.
class Timetable {
  const Timetable({
    required this.id,
    required this.routeId,
    required this.dayType,
    required this.departureTimes,
    this.direction,
    this.origin,
    this.frequencyBlocks = const <FrequencyBlock>[],
  });

  final String id;
  final String routeId;
  final DayType dayType;

  /// Exact `HH:mm` departures only; frequency blocks are separate.
  final List<String> departureTimes;

  /// Direction key (e.g. `dorms_to_campus`), null for a generic table.
  final String? direction;

  /// Where [departureTimes] leave from, when the data names it
  /// (e.g. `Yurtlar Bölgesi`).
  final String? origin;

  final List<FrequencyBlock> frequencyBlocks;

  bool get isDirectional => direction != null;

  bool get hasService =>
      frequencyBlocks.isNotEmpty ||
      departureTimes.any(TimetableTime.isDeparture);
}
