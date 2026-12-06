/// Geographic coordinate pair.
class GeoPoint {
  const GeoPoint({required this.lat, required this.lng});

  final double lat;
  final double lng;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is GeoPoint && lat == other.lat && lng == other.lng;
  }

  @override
  int get hashCode => Object.hash(lat, lng);
}

/// Bounding box for a university campus region.
class CampusBounds {
  const CampusBounds({
    required this.north,
    required this.south,
    required this.east,
    required this.west,
  });

  final double north;
  final double south;
  final double east;
  final double west;
}

/// Safe parsing helpers that respect `TODO(survey)` markers without guessing.
abstract final class SurveyParsing {
  static double? parseDoubleOrNull(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) {
      if (value.trim().startsWith('TODO')) return null;
      return double.tryParse(value);
    }
    return null;
  }

  static int? parseIntOrNull(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) {
      if (value.trim().startsWith('TODO')) return null;
      return int.tryParse(value);
    }
    return null;
  }

  static String? parseStringOrNull(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    if (trimmed.isEmpty || trimmed.startsWith('TODO')) return null;
    return trimmed;
  }

  static GeoPoint? parseGeoPointOrNull(Map<String, dynamic>? raw) {
    if (raw == null) return null;
    final lat = parseDoubleOrNull(raw['lat']);
    final lng = parseDoubleOrNull(raw['lng']);
    if (lat == null || lng == null) return null;
    return GeoPoint(lat: lat, lng: lng);
  }

  static CampusBounds? parseBoundsOrNull(Map<String, dynamic>? raw) {
    if (raw == null) return null;
    final north = parseDoubleOrNull(raw['north']);
    final south = parseDoubleOrNull(raw['south']);
    final east = parseDoubleOrNull(raw['east']);
    final west = parseDoubleOrNull(raw['west']);
    if (north == null || south == null || east == null || west == null) {
      return null;
    }
    return CampusBounds(north: north, south: south, east: east, west: west);
  }
}
