/// Direction keys used by the RTDB route, live nodes, and seed JSON.
abstract final class RingDirections {
  static const String dormsToCampus = 'dorms_to_campus';
  static const String campusToDorms = 'campus_to_dorms';
}

/// Shuttle route definition for a university campus.
class CampusRoute {
  const CampusRoute({
    required this.id,
    required this.names,
    required this.direction,
    required this.active,
    this.encodedPolyline,
    this.staleThresholdSeconds = 180,
  });

  final String id;
  final Map<String, String> names;
  final String direction;
  final bool active;
  final String? encodedPolyline;
  final int staleThresholdSeconds;

  String localizedName(String languageCode) {
    return names[languageCode] ??
        names['tr'] ??
        names.values.firstOrNull ??
        id;
  }
}
