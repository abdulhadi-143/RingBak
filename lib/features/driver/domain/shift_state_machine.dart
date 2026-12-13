import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ringbak/features/driver/domain/queue_repository.dart';
import 'package:ringbak/features/map/domain/campus_route.dart';
import 'package:ringbak/features/map/domain/geo_point.dart';
import 'package:ringbak/features/tracking/domain/live_fix.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ShiftStatus { idle, active, paused, finished }

class ShiftState {
  const ShiftState({
    this.status = ShiftStatus.idle,
    this.shiftId,
    this.busId = 'bus_pilot_01',
    this.startedAt,
    this.elapsed = Duration.zero,
    this.isOnline = true,
    this.queuedCount = 0,
    this.sentCount = 0,
    this.lastFix,
    this.recordRouteEnabled = false,
    this.recordedPoints = const <GeoPoint>[],
    this.hasRecoverableShift = false,
    this.direction = RingDirections.dormsToCampus,
  });

  final ShiftStatus status;
  final String? shiftId;
  final String busId;
  final DateTime? startedAt;
  final Duration elapsed;
  final bool isOnline;
  final int queuedCount;
  final int sentCount;
  final LiveFix? lastFix;
  final bool recordRouteEnabled;
  final List<GeoPoint> recordedPoints;
  final bool hasRecoverableShift;
  final String direction;

  bool get canStart =>
      status == ShiftStatus.idle || status == ShiftStatus.finished;
  bool get canPause => status == ShiftStatus.active;
  bool get canResume => status == ShiftStatus.paused;
  bool get canFinish =>
      status == ShiftStatus.active || status == ShiftStatus.paused;

  ShiftState copyWith({
    ShiftStatus? status,
    String? shiftId,
    String? busId,
    DateTime? startedAt,
    Duration? elapsed,
    bool? isOnline,
    int? queuedCount,
    int? sentCount,
    LiveFix? lastFix,
    bool? recordRouteEnabled,
    List<GeoPoint>? recordedPoints,
    bool? hasRecoverableShift,
    String? direction,
  }) {
    return ShiftState(
      status: status ?? this.status,
      shiftId: shiftId ?? this.shiftId,
      busId: busId ?? this.busId,
      startedAt: startedAt ?? this.startedAt,
      elapsed: elapsed ?? this.elapsed,
      isOnline: isOnline ?? this.isOnline,
      queuedCount: queuedCount ?? this.queuedCount,
      sentCount: sentCount ?? this.sentCount,
      lastFix: lastFix ?? this.lastFix,
      recordRouteEnabled: recordRouteEnabled ?? this.recordRouteEnabled,
      recordedPoints: recordedPoints ?? this.recordedPoints,
      hasRecoverableShift: hasRecoverableShift ?? this.hasRecoverableShift,
      direction: direction ?? this.direction,
    );
  }
}

/// Manages driver shift lifecycle, GPS streaming, offline queue sync, and Record Route mode.
class ShiftController extends StateNotifier<ShiftState> {
  ShiftController({
    required String uniId,
    required LocationSource locationSource,
    required LiveLocationRepository liveRepo,
    required QueueRepository queueRepo,
    SharedPreferences? prefs,
  })  : _uniId = uniId,
        _locationSource = locationSource,
        _liveRepo = liveRepo,
        _queueRepo = queueRepo,
        _prefs = prefs,
        super(const ShiftState()) {
    _checkRecoverableShift();
  }

  static const String _activeShiftKey = 'ringbak_active_shift_snapshot';

  final String _uniId;
  final LocationSource _locationSource;
  final LiveLocationRepository _liveRepo;
  final QueueRepository _queueRepo;
  final SharedPreferences? _prefs;

  StreamSubscription<LiveFix>? _gpsSub;
  Timer? _timer;

  void _checkRecoverableShift() {
    final raw = _prefs?.getString(_activeShiftKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final shiftId = decoded['shiftId'] as String?;
      final busId = decoded['busId'] as String?;
      final startedAtMs = decoded['startedAtMs'] as int?;
      if (shiftId != null && busId != null && startedAtMs != null) {
        state = state.copyWith(
          shiftId: shiftId,
          busId: busId,
          startedAt: DateTime.fromMillisecondsSinceEpoch(
            startedAtMs,
            isUtc: true,
          ),
          hasRecoverableShift: true,
        );
      }
    } catch (_) {
      // Ignore malformed snapshot.
    }
  }

  Future<void> resumeRecoveredShift() async {
    if (!state.hasRecoverableShift || state.shiftId == null) return;
    state = state.copyWith(
      status: ShiftStatus.active,
      hasRecoverableShift: false,
    );
    _startTimer();
    _startGpsStream(state.shiftId!);
  }

  Future<void> discardRecoveredShift() async {
    await _prefs?.remove(_activeShiftKey);
    state = state.copyWith(hasRecoverableShift: false);
  }

  Future<void> startShift({String? busId}) async {
    if (!state.canStart) return;
    final now = DateTime.now().toUtc();
    final shiftId = 'shift_${now.millisecondsSinceEpoch}';
    final activeBusId = busId ?? state.busId;

    await _prefs?.setString(
      _activeShiftKey,
      jsonEncode({
        'shiftId': shiftId,
        'busId': activeBusId,
        'startedAtMs': now.millisecondsSinceEpoch,
      }),
    );

    state = state.copyWith(
      status: ShiftStatus.active,
      shiftId: shiftId,
      busId: activeBusId,
      startedAt: now,
      elapsed: Duration.zero,
      sentCount: 0,
      hasRecoverableShift: false,
      recordedPoints: const <GeoPoint>[],
    );

    _startTimer();
    _startGpsStream(shiftId);
  }

  Future<void> pauseShift() async {
    if (!state.canPause) return;
    await _gpsSub?.cancel();
    _gpsSub = null;
    _timer?.cancel();
    state = state.copyWith(status: ShiftStatus.paused);
  }

  Future<void> resumeShift() async {
    if (!state.canResume || state.shiftId == null) return;
    state = state.copyWith(status: ShiftStatus.active);
    _startTimer();
    _startGpsStream(state.shiftId!);
  }

  Future<void> finishShift() async {
    if (!state.canFinish) return;
    await _gpsSub?.cancel();
    _gpsSub = null;
    await _locationSource.stop();
    _timer?.cancel();
    await _prefs?.remove(_activeShiftKey);
    state = state.copyWith(
      status: ShiftStatus.finished,
      hasRecoverableShift: false,
    );
  }

  void setDirection(String direction) {
    state = state.copyWith(direction: direction);
  }

  void setRecordRouteEnabled(bool enabled) {
    state = state.copyWith(recordRouteEnabled: enabled);
  }

  Future<void> setConnectivity(bool online) async {
    state = state.copyWith(isOnline: online);
    if (online) {
      await flushOfflineQueue();
    }
  }

  Future<void> handleIncomingFix(LiveFix incoming) async {
    final fix = incoming.direction == null
        ? incoming.copyWith(direction: state.direction)
        : incoming;
    final nextPoints = state.recordRouteEnabled
        ? [...state.recordedPoints, GeoPoint(lat: fix.lat, lng: fix.lng)]
        : state.recordedPoints;

    if (state.isOnline) {
      try {
        await _liveRepo.sendFix(fix);
        state = state.copyWith(
          lastFix: fix,
          sentCount: state.sentCount + 1,
          recordedPoints: nextPoints,
        );
        return;
      } catch (_) {
        // Fall through to offline queue on write failure.
      }
    }

    await _queueRepo.enqueue(fix);
    final qCount = await _queueRepo.count();
    state = state.copyWith(
      lastFix: fix,
      queuedCount: qCount,
      recordedPoints: nextPoints,
    );
  }

  Future<void> flushOfflineQueue() async {
    while (state.isOnline) {
      final batch = await _queueRepo.peekOldest(limit: 50);
      if (batch.isEmpty) break;
      await _liveRepo.uploadHistoryBatch(_uniId, batch);
      await _queueRepo.removeBatch(batch);
      final remaining = await _queueRepo.count();
      state = state.copyWith(
        queuedCount: remaining,
        sentCount: state.sentCount + batch.length,
      );
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state.status == ShiftStatus.active) {
        state = state.copyWith(
          elapsed: state.elapsed + const Duration(seconds: 1),
        );
      }
    });
  }

  void _startGpsStream(String shiftId) {
    _gpsSub?.cancel();
    _gpsSub = _locationSource
        .positionStream(uniId: _uniId, busId: state.busId, shiftId: shiftId)
        .listen(handleIncomingFix);
  }

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_gpsSub?.cancel());
    super.dispose();
  }
}
