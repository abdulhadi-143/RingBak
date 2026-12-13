import 'package:ringbak/features/map/domain/geo_point.dart';
import 'package:ringbak/features/tracking/domain/live_fix.dart';
import 'package:ringbak/features/tracking/domain/ring_telemetry.dart';

class SimulatedFrame {
  const SimulatedFrame({
    required this.point,
    required this.heading,
    required this.speedKmh,
  });

  final GeoPoint point;
  final double heading;
  final double speedKmh;
}

/// Driver "Simulate Run": interpolates through every stop of the
/// selected direction and writes each fix through the normal
/// [LiveLocationRepository], i.e. `/live/{uniId}/bus_pilot_01` with
/// lat, lng, direction, heading, speed (km/h), accuracy, and ts in
/// epoch milliseconds. Code only until a driver taps the button.
class RingSimulator {
  RingSimulator(
    this._repo, {
    DateTime Function()? clock,
    Future<void> Function(Duration)? delay,
  })  : _clock = clock ?? DateTime.now,
        _delay = delay ?? ((d) => Future<void>.delayed(d));

  static const String pilotBusId = 'bus_pilot_01';
  static const double cruiseSpeedKmh = RingTelemetry.fallbackSpeedKmh;

  final LiveLocationRepository _repo;
  final DateTime Function() _clock;
  final Future<void> Function(Duration) _delay;
  bool _cancelled = false;

  void cancel() => _cancelled = true;

  /// Evenly spaced points along each stop-to-stop segment, including
  /// the first stop and the final stop (stopped, speed 0).
  static List<SimulatedFrame> frames(
    List<GeoPoint> stops, {
    int stepsPerSegment = 6,
  }) {
    if (stops.length < 2 || stepsPerSegment < 1) {
      return const <SimulatedFrame>[];
    }
    final result = <SimulatedFrame>[];
    for (var i = 0; i < stops.length - 1; i++) {
      final heading = RingTelemetry.bearingDegrees(stops[i], stops[i + 1]);
      for (var step = 0; step < stepsPerSegment; step++) {
        result.add(
          SimulatedFrame(
            point: RingTelemetry.interpolate(
              stops[i],
              stops[i + 1],
              step / stepsPerSegment,
            ),
            heading: heading,
            speedKmh: cruiseSpeedKmh,
          ),
        );
      }
    }
    result.add(
      SimulatedFrame(
        point: stops.last,
        heading: RingTelemetry.bearingDegrees(
          stops[stops.length - 2],
          stops.last,
        ),
        speedKmh: 0,
      ),
    );
    return result;
  }

  Future<int> run({
    required String uniId,
    required String direction,
    required List<GeoPoint> stops,
    String busId = pilotBusId,
    Duration interval = const Duration(milliseconds: 500),
    int stepsPerSegment = 6,
  }) async {
    final planned = frames(stops, stepsPerSegment: stepsPerSegment);
    final shiftId = 'simulation_${_clock().millisecondsSinceEpoch}';
    var sent = 0;
    for (final frame in planned) {
      if (_cancelled) break;
      await _repo.sendFix(
        LiveFix(
          uniId: uniId,
          busId: busId,
          shiftId: shiftId,
          lat: frame.point.lat,
          lng: frame.point.lng,
          speedMps: frame.speedKmh / 3.6,
          heading: frame.heading,
          accuracyMeters: 5,
          timestamp: _clock().toUtc(),
          source: FixSource.mock,
          direction: direction,
        ),
      );
      sent++;
      if (sent < planned.length && interval > Duration.zero) {
        await _delay(interval);
      }
    }
    return sent;
  }
}
