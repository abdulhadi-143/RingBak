import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:ringbak/features/tracking/domain/live_fix.dart';

/// Production phone GPS source using `geolocator`.
/// Requests permission automatically and streams live fixes.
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

    unawaited(_startListening(controller, uniId, busId, shiftId));
    return controller.stream;
  }

  Future<void> _startListening(
    StreamController<LiveFix> controller,
    String uniId,
    String busId,
    String shiftId,
  ) async {
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      if (!controller.isClosed) {
        controller.addError(Exception('Location permission denied'));
      }
      return;
    }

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
  }

  @override
  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
    await _controller?.close();
    _controller = null;
  }
}

/// Deterministic mock GPS source for tests.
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
