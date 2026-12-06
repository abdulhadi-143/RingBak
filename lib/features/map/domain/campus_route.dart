/// Shuttle route definition for a university campus.
class CampusRoute {
  const CampusRoute({
    required this.id,
    required this.names,
    required this.direction,
    required this.active,
    this.encodedPolyline,
  });

  final String id;
  final Map<String, String> names;
  final String direction;
  final bool active;
  final String? encodedPolyline;

  String localizedName(String languageCode) {
    return names[languageCode] ?? names['tr'] ?? names.values.firstOrNull ?? id;
  }
}
