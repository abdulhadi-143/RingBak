/// Unified GPS fix model shared across PhoneGpsSource and future TrackerSource.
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
    this.status = 'active',
  });

  final String uniId;
  final String busId;
  final String shiftId;
  final double lat;
  final double lng;
  final double speedMps;
  final double heading;
  final double accuracyMeters;
  final DateTime timestamp;
  final FixSource source;
  final String status;

  String get dedupKey => '${shiftId}_${timestamp.millisecondsSinceEpoch}';

  Map<String, dynamic> toJson() => {
        'uniId': uniId,
        'busId': busId,
        'shiftId': shiftId,
        'lat': lat,
        'lng': lng,
        'speed': speedMps,
        'heading': heading,
        'accuracy': accuracyMeters,
        'ts': timestamp.millisecondsSinceEpoch,
        'source': source.name,
        'status': status,
      };

  factory LiveFix.fromJson(Map<String, dynamic> json) {
    return LiveFix(
      uniId: json['uniId'] as String? ?? '',
      busId: json['busId'] as String? ?? '',
      shiftId: json['shiftId'] as String? ?? '',
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      speedMps: (json['speed'] as num?)?.toDouble() ?? 0,
      heading: (json['heading'] as num?)?.toDouble() ?? 0,
      accuracyMeters: (json['accuracy'] as num?)?.toDouble() ?? 99,
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        (json['ts'] as num).toInt(),
        isUtc: true,
      ),
      source: FixSource.values.firstWhere(
        (e) => e.name == json['source'],
        orElse: () => FixSource.phoneGps,
      ),
      status: json['status'] as String? ?? 'active',
    );
  }
}

/// Repository for live bus positions (RTDB `/live/{uniId}/{busId}`) and batched history.
abstract interface class LiveLocationRepository {
  Stream<LiveFix?> watchBus(String uniId, String busId);
  Stream<Map<String, LiveFix>> watchActiveBuses(String uniId);
  Future<void> sendFix(LiveFix fix);
  Future<void> uploadHistoryBatch(String uniId, List<LiveFix> fixes);
  void dispose();
}

/// Abstraction for location hardware (`PhoneGpsSource` now, `TrackerSource` later).
abstract interface class LocationSource {
  Stream<LiveFix> positionStream({
    required String uniId,
    required String busId,
    required String shiftId,
  });
  Future<void> stop();
}
