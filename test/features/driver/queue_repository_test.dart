import 'package:flutter_test/flutter_test.dart';
import 'package:ringbak/features/driver/data/persistent_queue_repository.dart';
import 'package:ringbak/features/tracking/domain/live_fix.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('PersistentQueueRepository', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    LiveFix buildFix(int tsMs) => LiveFix(
          uniId: 'mersin_ciftlikkoy',
          busId: 'bus_pilot_01',
          shiftId: 'shift_1',
          lat: 36.79,
          lng: 33.99,
          speedMps: 6.0,
          heading: 90,
          accuracyMeters: 5,
          timestamp: DateTime.fromMillisecondsSinceEpoch(tsMs, isUtc: true),
          source: FixSource.phoneGps,
        );

    test('deduplicates fixes and returns oldest first', () async {
      final prefs = await SharedPreferences.getInstance();
      final repo = PersistentQueueRepository(prefs: prefs);
      addTearDown(repo.dispose);

      await repo.enqueue(buildFix(2000));
      await repo.enqueue(buildFix(1000));
      await repo.enqueue(buildFix(1000)); // duplicate

      expect(await repo.count(), 2);
      final oldest = await repo.peekOldest(limit: 10);
      expect(oldest.map((e) => e.timestamp.millisecondsSinceEpoch), [1000, 2000]);

      await repo.removeBatch([oldest.first]);
      expect(await repo.count(), 1);
    });
  });
}
