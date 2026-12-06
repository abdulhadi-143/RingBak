import 'package:flutter_test/flutter_test.dart';
import 'package:ringbak/data_sources/mock/mock_live_location_repository.dart';
import 'package:ringbak/features/driver/data/persistent_queue_repository.dart';
import 'package:ringbak/features/driver/data/phone_gps_source.dart';
import 'package:ringbak/features/driver/domain/shift_state_machine.dart';
import 'package:ringbak/features/tracking/domain/live_fix.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('ShiftController', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('queues fixes while offline and flushes without duplicates when online',
        () async {
      final prefs = await SharedPreferences.getInstance();
      final source = MockLocationSource();
      final liveRepo = MockLiveLocationRepository();
      final queueRepo = PersistentQueueRepository(prefs: prefs);

      final controller = ShiftController(
        uniId: 'mersin_ciftlikkoy',
        locationSource: source,
        liveRepo: liveRepo,
        queueRepo: queueRepo,
        prefs: prefs,
      );
      addTearDown(() {
        controller.dispose();
        source.dispose();
        liveRepo.dispose();
        queueRepo.dispose();
      });

      await controller.startShift();
      await controller.setConnectivity(false);
      controller.setRecordRouteEnabled(true);

      final fix1 = LiveFix(
        uniId: 'mersin_ciftlikkoy',
        busId: 'bus_pilot_01',
        shiftId: controller.state.shiftId!,
        lat: 36.7901,
        lng: 33.9901,
        speedMps: 5.5,
        heading: 45,
        accuracyMeters: 6,
        timestamp: DateTime.utc(2026, 12, 5, 10, 0, 0),
        source: FixSource.mock,
      );
      final fix2 = LiveFix(
        uniId: 'mersin_ciftlikkoy',
        busId: 'bus_pilot_01',
        shiftId: controller.state.shiftId!,
        lat: 36.7905,
        lng: 33.9905,
        speedMps: 6.0,
        heading: 45,
        accuracyMeters: 6,
        timestamp: DateTime.utc(2026, 12, 5, 10, 0, 4),
        source: FixSource.mock,
      );

      await controller.handleIncomingFix(fix1);
      await controller.handleIncomingFix(fix2);

      expect(controller.state.queuedCount, 2);
      expect(controller.state.recordedPoints, hasLength(2));
      expect(liveRepo.uploadedHistory, isEmpty);

      await controller.setConnectivity(true);

      expect(controller.state.queuedCount, 0);
      expect(liveRepo.uploadedHistory, hasLength(2));
    });

    test('supports start -> pause -> resume -> finish transitions', () async {
      final prefs = await SharedPreferences.getInstance();
      final source = MockLocationSource();
      final liveRepo = MockLiveLocationRepository();
      final queueRepo = PersistentQueueRepository(prefs: prefs);

      final controller = ShiftController(
        uniId: 'mersin_ciftlikkoy',
        locationSource: source,
        liveRepo: liveRepo,
        queueRepo: queueRepo,
        prefs: prefs,
      );
      addTearDown(() {
        controller.dispose();
        source.dispose();
        liveRepo.dispose();
        queueRepo.dispose();
      });

      expect(controller.state.status, ShiftStatus.idle);
      await controller.startShift();
      expect(controller.state.status, ShiftStatus.active);
      await controller.pauseShift();
      expect(controller.state.status, ShiftStatus.paused);
      await controller.resumeShift();
      expect(controller.state.status, ShiftStatus.active);
      await controller.finishShift();
      expect(controller.state.status, ShiftStatus.finished);
    });
  });
}
