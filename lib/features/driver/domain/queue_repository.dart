import 'package:ringbak/features/tracking/domain/live_fix.dart';

/// Offline queue contract for buffering driver GPS fixes during network loss.
abstract interface class QueueRepository {
  Future<void> enqueue(LiveFix fix);
  Future<List<LiveFix>> peekOldest({int limit = 50});
  Future<void> removeBatch(List<LiveFix> uploaded);
  Future<int> count();
  Stream<int> watchCount();
  void dispose();
}
