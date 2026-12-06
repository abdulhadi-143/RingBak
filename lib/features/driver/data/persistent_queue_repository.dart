import 'dart:async';
import 'dart:convert';

import 'package:ringbak/features/driver/domain/queue_repository.dart';
import 'package:ringbak/features/tracking/domain/live_fix.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persistent FIFO offline queue with deduplication by `LiveFix.dedupKey`.
class PersistentQueueRepository implements QueueRepository {
  PersistentQueueRepository({SharedPreferences? prefs}) : _prefs = prefs {
    _loadFromPrefs();
  }

  static const String _storageKey = 'ringbak_driver_offline_queue';

  final SharedPreferences? _prefs;
  final List<LiveFix> _queue = [];
  final Set<String> _seenKeys = {};
  final StreamController<int> _countController =
      StreamController<int>.broadcast();

  void _loadFromPrefs() {
    final raw = _prefs?.getString(_storageKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final list = (jsonDecode(raw) as List<dynamic>).cast<Map<String, dynamic>>();
      for (final item in list) {
        final fix = LiveFix.fromJson(item);
        if (_seenKeys.add(fix.dedupKey)) {
          _queue.add(fix);
        }
      }
      _queue.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    } catch (_) {
      // Ignore corrupted cache entries safely.
    }
  }

  Future<void> _persist() async {
    final encoded = jsonEncode(_queue.map((e) => e.toJson()).toList());
    await _prefs?.setString(_storageKey, encoded);
    if (!_countController.isClosed) {
      _countController.add(_queue.length);
    }
  }

  @override
  Future<void> enqueue(LiveFix fix) async {
    if (!_seenKeys.add(fix.dedupKey)) {
      return; // Deduplicated
    }
    _queue.add(fix);
    _queue.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    await _persist();
  }

  @override
  Future<List<LiveFix>> peekOldest({int limit = 50}) async {
    if (_queue.isEmpty) return const <LiveFix>[];
    final end = limit < _queue.length ? limit : _queue.length;
    return List<LiveFix>.unmodifiable(_queue.sublist(0, end));
  }

  @override
  Future<void> removeBatch(List<LiveFix> uploaded) async {
    final keysToRemove = uploaded.map((e) => e.dedupKey).toSet();
    _queue.removeWhere((e) => keysToRemove.contains(e.dedupKey));
    _seenKeys.removeAll(keysToRemove);
    await _persist();
  }

  @override
  Future<int> count() async => _queue.length;

  @override
  Stream<int> watchCount() async* {
    yield _queue.length;
    yield* _countController.stream;
  }

  @override
  void dispose() {
    unawaited(_countController.close());
  }
}
