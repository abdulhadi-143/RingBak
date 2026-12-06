import 'package:ringbak/features/timetable/domain/timetable.dart';

/// Repository for campus shuttle timetables.
abstract interface class TimetableRepository {
  Future<List<Timetable>> getTimetables(String uniId);
  Stream<List<Timetable>> watchTimetables(String uniId);
}
