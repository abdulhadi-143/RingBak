import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:ringbak/features/tracking/domain/live_fix.dart';

/// Live RTDB + Firestore batched history repository. `watchActiveBuses`
/// subscribes to every shuttle node under `/live/{uniId}`; a node
/// without numeric lat/lng/ts is skipped, never fatal.
class FirebaseLiveLocationRepository implements LiveLocationRepository {
  FirebaseLiveLocationRepository({
    FirebaseDatabase? database,
    FirebaseFirestore? firestore,
  })  : _db = database ?? FirebaseDatabase.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseDatabase _db;
  final FirebaseFirestore _firestore;

  @override
  Stream<LiveFix?> watchBus(String uniId, String busId) {
    return _db.ref('live/$uniId/$busId').onValue.map((event) {
      final raw = event.snapshot.value;
      if (raw is! Map) return null;
      return LiveFix.tryFromJson(
        Map<String, dynamic>.from(raw)..['uniId'] = uniId..['busId'] = busId,
      );
    });
  }

  @override
  Stream<Map<String, LiveFix>> watchActiveBuses(String uniId) {
    return _db.ref('live/$uniId').onValue.map((event) {
      final raw = event.snapshot.value;
      if (raw is! Map) return const <String, LiveFix>{};
      final result = <String, LiveFix>{};
      raw.forEach((key, value) {
        if (value is! Map) return;
        final busId = key.toString();
        final fix = LiveFix.tryFromJson(
          Map<String, dynamic>.from(value)
            ..['uniId'] = uniId
            ..['busId'] = busId,
        );
        if (fix != null) result[busId] = fix;
      });
      return result;
    });
  }

  @override
  Future<void> sendFix(LiveFix fix) {
    return _db.ref('live/${fix.uniId}/${fix.busId}').set(fix.toJson());
  }

  @override
  Future<void> uploadHistoryBatch(String uniId, List<LiveFix> fixes) async {
    if (fixes.isEmpty) return;
    final batch = _firestore.batch();
    final col = _firestore.collection('universities/$uniId/positionHistory');
    for (final fix in fixes) {
      batch.set(col.doc(fix.dedupKey), fix.toJson());
    }
    await batch.commit();
  }

  @override
  void dispose() {}
}
