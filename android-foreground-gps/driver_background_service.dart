import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:geolocator/geolocator.dart';

/// RingBak Driver Background GPS Stream (Android Foreground Service + Screen-Off Support).
/// Keeps streaming telemetry even when the driver locks their phone or pockets it.
/// Strict Dart lint compliant (`require_trailing_commas`).
class RingBakDriverLocationService {
  RingBakDriverLocationService({
    required this.busId,
    required this.direction,
    required this.finalStopLat,
    required this.finalStopLng,
    required this.onDestinationReached,
  });

  final String busId;
  String direction;
  double finalStopLat;
  double finalStopLng;
  final VoidCallback onDestinationReached;

  StreamSubscription<Position>? _sub;
  bool _arrivalNotified = false;

  Future<void> startBroadcast() async {
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      await Geolocator.requestPermission();
    }

    final settings = AndroidSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 8,
      intervalDuration: const Duration(seconds: 3),
      foregroundNotificationConfig: const ForegroundNotificationConfig(
        notificationTitle: '🟢 RingBak Canlı Yayın Aktif',
        notificationText: 'Konumunuz Çiftlikköy öğrencileriyle paylaşılıyor.',
        enableWakeLock: true,
        setOngoing: true,
      ),
    );

    final ref = FirebaseDatabase.instance.ref(
      'live/mersin_ciftlikkoy/$busId',
    );

    unawaited(_sub?.cancel() ?? Future<void>.value());
    _sub = Geolocator.getPositionStream(locationSettings: settings).listen(
      (Position pos) async {
        final speedKmh = pos.speed > 0 ? pos.speed * 3.6 : 0.0;

        await ref.set({
          'active': true,
          'direction': direction,
          'lat': pos.latitude,
          'lng': pos.longitude,
          'heading': pos.heading,
          'speed': speedKmh,
          'accuracy': pos.accuracy,
          'ts': ServerValue.timestamp,
        });

        final distToFinal = Geolocator.distanceBetween(
          pos.latitude,
          pos.longitude,
          finalStopLat,
          finalStopLng,
        );

        if (distToFinal <= 60 && !_arrivalNotified) {
          _arrivalNotified = true;
          onDestinationReached();
        }
      },
    );
  }

  void updateDirection({
    required String newDirection,
    required double newFinalLat,
    required double newFinalLng,
  }) {
    direction = newDirection;
    finalStopLat = newFinalLat;
    finalStopLng = newFinalLng;
    _arrivalNotified = false;
  }

  Future<void> stopBroadcast() async {
    await _sub?.cancel();
    _sub = null;
    await FirebaseDatabase.instance
        .ref('live/mersin_ciftlikkoy/$busId/active')
        .set(false);
  }
}

typedef VoidCallback = void Function();
