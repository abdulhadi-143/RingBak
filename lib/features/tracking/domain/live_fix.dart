/// Unified GPS fix model shared across PhoneGpsSource and trackers.
enum FixSource { phoneGps, dedicatedTracker, mock }

class LiveFix {
  const LiveFix({
    required this.uniId,
    required this.busId,
    required this.shiftId,
    required this.lat,
    required this.lng,
    required this.speedMps,
    required this.heading,
    required this.accuracyMeters,
    required this.timestamp,
    required this.source,
    this.direction,
    this.status = 'active',
  });

  final String uniId;
  final String busId;
  final String shiftId;
  final double lat;
  final double lng;

  /// Internal speed. The RTDB / seed `speed` field is km/h; conversion
  /// happens only in [toJson] and [LiveFix.fromJson].
  final double speedMps;
  final double heading;
  final double accuracyMeters;
  final DateTime timestamp;
  final FixSource source;
  final String? direction;
  final String status;

  double get speedKmh => speedMps * 3.6;

  String get dedupKey => '${shiftId}_${timestamp.millisecondsSinceEpoch}';

  LiveFix copyWith({double? speedMps, String? direction}) {
    return LiveFix(
      uniId: uniId,
      busId: busId,
      shiftId: shiftId,
      lat: lat,
      lng: lng,
      speedMps: speedMps ?? this.speedMps,
      heading: heading,
      accuracyMeters: accuracyMeters,
      timestamp: timestamp,
      source: source,
      direction: direction ?? this.direction,
      status: status,
    );
  }

  Map<String, dynamic> toJson() => {
        'uniId': uniId,
        'busId': busId,
        'shiftId': shiftId,
        'lat': lat,
        'lng': lng,
        if (direction != null) 'direction': direction,
        'speed': speedKmh,
        'heading': heading,
        'accuracy': accuracyMeters,
        'ts': timestamp.millisecondsSinceEpoch,
        'source': source.name,
        'status': status,
      };

  /// Parses one RTDB live node, or returns null when a required field
  /// (`lat`, `lng`, `ts`) is missing or not numeric, so one malformed
  /// shuttle node never breaks the whole `/live` subscription.
  static LiveFix? tryFromJson(Map<String, dynamic> json) {
    final lat = _doubleOrNull(json['lat']);
    final lng = _doubleOrNull(json['lng']);
    final ts = _doubleOrNull(json['ts']);
    if (lat == null || lng == null || ts == null) return null;
    return LiveFix(
      uniId: _stringOrNull(json['uniId']) ?? '',
      busId: _stringOrNull(json['busId']) ?? '',
      shiftId: _stringOrNull(json['shiftId']) ?? '',
      lat: lat,
      lng: lng,
      speedMps: (_doubleOrNull(json['speed']) ?? 0) / 3.6,
      heading: _doubleOrNull(json['heading']) ?? 0,
      accuracyMeters: _doubleOrNull(json['accuracy']) ?? 99,
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        ts.toInt(),
        isUtc: true,
      ),
      source: FixSource.values.firstWhere(
        (e) => e.name == json['source'],
        orElse: () => FixSource.phoneGps,
      ),
      direction: _stringOrNull(json['direction']),
      status: _stringOrNull(json['status']) ?? 'active',
    );
  }

  factory LiveFix.fromJson(Map<String, dynamic> json) {
    final fix = tryFromJson(json);
    if (fix == null) {
      throw FormatException('LiveFix requires numeric lat, lng, ts', json);
    }
    return fix;
  }

  static double? _doubleOrNull(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static String? _stringOrNull(Object? value) {
    if (value is! String || value.isEmpty) return null;
    return value;
  }
}

/// Repository for live bus positions (RTDB `/live/{uniId}/{busId}`)
/// and batched history.
abstract interface class LiveLocationRepository {
  Stream<LiveFix?> watchBus(String uniId, String busId);
  Stream<Map<String, LiveFix>> watchActiveBuses(String uniId);
  Future<void> sendFix(LiveFix fix);
  Future<void> uploadHistoryBatch(String uniId, List<LiveFix> fixes);
  void dispose();
}

/// Abstraction for location hardware (`PhoneGpsSource` now,
/// `TrackerSource` later).
abstract interface class LocationSource {
  Stream<LiveFix> positionStream({
    required String uniId,
    required String busId,
    required String shiftId,
  });
  Future<void> stop();
}
