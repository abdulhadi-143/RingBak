enum DayType { weekday, weekend, holiday }

class Timetable {
  const Timetable({
    required this.id,
    required this.routeId,
    required this.dayType,
    required this.departureTimes,
  });

  final String id;
  final String routeId;
  final DayType dayType;
  final List<String> departureTimes;
}
