import 'package:ringbak/features/map/domain/geo_point.dart';

/// Campus stop or point of interest.
enum StopType {
  stop,
  faculty,
  library,
  hospital,
  dorm,
  parking;

  static StopType fromRaw(String? value) {
    return switch (value) {
      'faculty' => StopType.faculty,
      'library' => StopType.library,
      'hospital' => StopType.hospital,
      'dorm' => StopType.dorm,
      'parking' => StopType.parking,
      _ => StopType.stop,
    };
  }
}

class CampusStop {
  const CampusStop({
    required this.id,
    required this.names,
    required this.routeIds,
    required this.type,
    this.location,
    this.order,
    this.etaOffsetMin,
    this.accessibilityNotes,
  });

  final String id;
  final Map<String, String> names;
  final List<String> routeIds;
  final StopType type;
  final GeoPoint? location;
  final int? order;
  final int? etaOffsetMin;
  final String? accessibilityNotes;

  bool get isPlaced => location != null;

  String localizedName(String languageCode) {
    return names[languageCode] ??
        names['tr'] ??
        names.values.firstOrNull ??
        id;
  }
}
