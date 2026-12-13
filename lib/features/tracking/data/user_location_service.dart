import 'package:geolocator/geolocator.dart';
import 'package:ringbak/features/map/domain/geo_point.dart';

/// One-shot student GPS fix for walking directions, using the
/// `geolocator` dependency already in the app (native GPS on
/// Android/iOS, browser geolocation on web). The position stays on
/// the device; it is never written to Firebase. Returns null when
/// permission is denied or no fix arrives in time.
class UserLocationService {
  const UserLocationService();

  Future<GeoPoint?> currentPosition() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      const settings = LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 10),
      );
      final position = await Geolocator.getCurrentPosition(
        locationSettings: settings,
      );
      return GeoPoint(lat: position.latitude, lng: position.longitude);
    } catch (_) {
      return null;
    }
  }
}
