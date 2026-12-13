import 'package:flutter_test/flutter_test.dart';
import 'package:ringbak/features/driver/domain/ring_simulator.dart';
import 'package:ringbak/features/map/domain/campus_route.dart';
import 'package:ringbak/features/map/domain/geo_point.dart';
import 'package:ringbak/features/tracking/domain/live_fix.dart';

class _RecordingRepo implements LiveLocationRepository {
  final List<LiveFix> sent = [];

  @override
  Stream<LiveFix?> watchBus(String uniId, String busId) =>
      const Stream<LiveFix?>.empty();

  @override
  Stream<Map<String, LiveFix>> watchActiveBuses(String uniId) =>
      const Stream<Map<String, LiveFix>>.empty();

  @override
  Future<void> sendFix(LiveFix fix) async => sent.add(fix);

  @override
  Future<void> uploadHistoryBatch(String uniId, List<LiveFix> fixes) async {}

  @override
  void dispose() {}
}

void main() {
  final stops = [
    for (var i = 0; i < 11; i++) GeoPoint(lat: 36.78 + i * 0.001, lng: 34.53),
  ];

  test('frames visit all 11 stops and stop at the end', () {
    final frames = RingSimulator.frames(stops, stepsPerSegment: 2);
    expect(frames, hasLength(21));
    expect(frames.first.point, stops.first);
    expect(frames.last.point, stops.last);
    expect(frames.last.speedKmh, 0);
    expect(frames.first.heading, closeTo(0, 0.001));
    expect(RingSimulator.frames([stops.first]), isEmpty);
  });

  test('run writes every live field for bus_pilot_01', () async {
    final repo = _RecordingRepo();
    var tick = 0;
    final simulator = RingSimulator(
      repo,
      clock: () => DateTime.fromMillisecondsSinceEpoch(
        1765620000000 + tick++ * 500,
        isUtc: true,
      ),
      delay: (_) async {},
    );

    final sent = await simulator.run(
      uniId: 'mersin_ciftlikkoy',
      direction: RingDirections.campusToDorms,
      stops: stops,
      stepsPerSegment: 2,
    );

    expect(sent, 21);
    expect(repo.sent, hasLength(21));
    final first = repo.sent.first.toJson();
    expect(first['busId'], 'bus_pilot_01');
    expect(first['direction'], RingDirections.campusToDorms);
    expect(first['lat'], stops.first.lat);
    expect(first['lng'], stops.first.lng);
    expect(first['speed'], closeTo(24, 0.001));
    expect(first['accuracy'], 5);
    expect(first['ts'], isA<int>());
    expect(repo.sent.last.lat, stops.last.lat);
  });
}
