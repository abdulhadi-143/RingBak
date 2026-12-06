import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:ringbak/features/map/domain/geo_point.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WeatherSnapshot {
  const WeatherSnapshot({
    required this.temperatureC,
    required this.fetchedAt,
  });

  final double temperatureC;
  final DateTime fetchedAt;
}

/// Fetches current weather from Open-Meteo (no API key required) and caches for 30 minutes.
class WeatherService {
  WeatherService({http.Client? client, SharedPreferences? prefs})
      : _client = client ?? http.Client(),
        _prefs = prefs;

  static const String _cacheKey = 'ringbak_weather_cache_v1';
  static const Duration cacheDuration = Duration(minutes: 30);

  final http.Client _client;
  final SharedPreferences? _prefs;

  Future<WeatherSnapshot?> fetchCurrent(GeoPoint point) async {
    final cached = _readCache();
    if (cached != null &&
        DateTime.now().toUtc().difference(cached.fetchedAt) < cacheDuration) {
      return cached;
    }

    try {
      final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': point.lat.toStringAsFixed(4),
        'longitude': point.lng.toStringAsFixed(4),
        'current': 'temperature_2m',
        'timezone': 'auto',
      });
      final res = await _client.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return cached;
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final current = body['current'] as Map<String, dynamic>?;
      final temp = (current?['temperature_2m'] as num?)?.toDouble();
      if (temp == null) return cached;

      final snapshot = WeatherSnapshot(
        temperatureC: temp,
        fetchedAt: DateTime.now().toUtc(),
      );
      await _writeCache(snapshot);
      return snapshot;
    } catch (_) {
      return cached;
    }
  }

  WeatherSnapshot? _readCache() {
    final raw = _prefs?.getString(_cacheKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return WeatherSnapshot(
        temperatureC: (map['temp'] as num).toDouble(),
        fetchedAt: DateTime.fromMillisecondsSinceEpoch(
          (map['ts'] as num).toInt(),
          isUtc: true,
        ),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeCache(WeatherSnapshot snapshot) async {
    await _prefs?.setString(
      _cacheKey,
      jsonEncode({
        'temp': snapshot.temperatureC,
        'ts': snapshot.fetchedAt.millisecondsSinceEpoch,
      }),
    );
  }
}
