import 'package:ringbak/features/map/domain/geo_point.dart';

/// Dynamic per-university configuration loaded from Firestore or seed JSON.
class UniversityConfig {
  const UniversityConfig({
    required this.id,
    required this.names,
    required this.languages,
    required this.timezone,
    this.defaultCenter,
    this.campusBounds,
    this.mapStyleLightUrl,
    this.mapStyleDarkUrl,
    this.featureFlags = const <String, bool>{},
  });

  final String id;
  final Map<String, String> names;
  final List<String> languages;
  final String timezone;
  final GeoPoint? defaultCenter;
  final CampusBounds? campusBounds;
  final String? mapStyleLightUrl;
  final String? mapStyleDarkUrl;
  final Map<String, bool> featureFlags;

  String localizedName(String languageCode) {
    return names[languageCode] ?? names['tr'] ?? names.values.firstOrNull ?? id;
  }

  bool isFeatureEnabled(String key) => featureFlags[key] ?? false;

  bool get hasSurveyedBounds => defaultCenter != null && campusBounds != null;
}
