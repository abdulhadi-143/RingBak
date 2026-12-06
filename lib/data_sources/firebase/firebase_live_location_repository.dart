import 'package:ringbak/features/tracking/domain/live_fix.dart';

/// Firebase RTDB + Firestore history skeleton behind `AppConstants.useFirebaseBackend`.
class FirebaseLiveLocationRepository implements LiveLocationRepository {
  @override
  Stream<LiveFix?> watchBus(String uniId, String busId) =>
      const Stream<LiveFix?>.empty();

  @override
  Stream<Map<String, LiveFix>> watchActiveBuses(String uniId) =>
      const Stream<Map<String, LiveFix>>.empty();

  @override
  Future<void> sendFix(LiveFix fix) {
    throw UnimplementedError(
      'FirebaseLiveLocationRepository requires Firebase initialization.',
    );
  }

  @override
  Future<void> uploadHistoryBatch(String uniId, List<LiveFix> fixes) {
    throw UnimplementedError(
      'FirebaseLiveLocationRepository requires Firebase initialization.',
    );
  }

  @override
  void dispose() {}
}
