import 'dart:async';

import 'package:ringbak/features/tracking/domain/live_fix.dart';

/// In-memory live location repository for Demo Mode and tests.
class MockLiveLocationRepository implements LiveLocationRepository {
  final Map<String, Map<String, LiveFix>> _byUni = {};
  final StreamController<Map<String, LiveFix>> _controller =
      StreamController<Map<String, LiveFix>>.broadcast();
  final List<LiveFix> uploadedHistory = [];

  @override
  Stream<LiveFix?> watchBus(String uniId, String busId) async* {
    yield _byUni[uniId]?[busId];
    yield* _controller.stream.map((all) => all[busId]);
  }

  @override
  Stream<Map<String, LiveFix>> watchActiveBuses(String uniId) async* {
    yield Map.unmodifiable(_byUni[uniId] ?? const <String, LiveFix>{});
    yield* _controller.stream.map(
      (_) => Map.unmodifiable(_byUni[uniId] ?? const <String, LiveFix>{}),
    );
  }

  @override
  Future<void> sendFix(LiveFix fix) async {
    final map = _byUni.putIfAbsent(fix.uniId, () => {});
    map[fix.busId] = fix;
    if (!_controller.isClosed) {
      _controller.add(Map.unmodifiable(map));
    }
  }

  @override
  Future<void> uploadHistoryBatch(String uniId, List<LiveFix> fixes) async {
    uploadedHistory.addAll(fixes);
  }

  @override
  void dispose() {
    unawaited(_controller.close());
  }
}
