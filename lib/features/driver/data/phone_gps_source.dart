import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:ringbak/features/tracking/domain/live_fix.dart';

/// Production phone GPS source using `geolocator`.
/// Uses a distance filter to reduce battery drain when stationary.
class PhoneGpsSource implements LocationSource {
  StreamSubscription<Position>? _sub;
  StreamController<LiveFix>? _controller;

  @override
  Stream<LiveFix> positionStream({
    required String uniId,
    required String busId,
    required String shiftId,
  }) {
    _controller?.close();
    // ignore: close_sinks
    final controller = StreamController<LiveFix>.broadcast();
    _controller = controller;

    const settings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5,
    );

    _sub = Geolocator.getPositionStream(locationSettings: settings).listen(
      (pos) {
        if (controller.isClosed) return;
        controller.add(
          LiveFix(
            uniId: uniId,
            busId: busId,
            shiftId: shiftId,
            lat: pos.latitude,
            lng: pos.longitude,
            speedMps: pos.speed < 0 ? 0 : pos.speed,
            heading: pos.heading < 0 ? 0 : pos.heading,
            accuracyMeters: pos.accuracy,
            timestamp: pos.timestamp.toUtc(),
            source: FixSource.phoneGps,
          ),
        );
      },
      onError: controller.addError,
    );

    return controller.stream;
  }

  @override
  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
    await _controller?.close();
    _controller = null;
  }
}

/// Deterministic mock GPS source for Demo Mode and tests.
class MockLocationSource implements LocationSource {
  final StreamController<LiveFix> _controller =
      StreamController<LiveFix>.broadcast();

  void emitFix(LiveFix fix) {
    if (!_controller.isClosed) {
      _controller.add(fix);
    }
  }

  @override
  Stream<LiveFix> positionStream({
    required String uniId,
    required String busId,
    required String shiftId,
  }) =>
      _controller.stream;

  @override
  Future<void> stop() async {}

  void dispose() {
    unawaited(_controller.close());
  }
}
