/// Application-wide non-UI constants and feature flags.
abstract final class AppConstants {
  /// Default university identifier for the initial pilot.
  /// Loaded dynamically via UniversityConfigRepository.
  static const String defaultUniversityId = 'mersin_ciftlikkoy';

  /// Compile-time switch for Firebase Auth vs Demo Auth.
  /// Switching to Firebase Auth later is a one-line DI change or `--dart-define`.
  static const bool useFirebaseAuth = bool.fromEnvironment(
    'USE_FIREBASE_AUTH',
    defaultValue: false,
  );

  /// Compile-time switch for Firebase repositories vs Mock/Seed repositories.
  static const bool useFirebaseBackend = bool.fromEnvironment(
    'USE_FIREBASE_BACKEND',
    defaultValue: false,
  );

  /// Asset path for initial campus seed data.
  static const String defaultSeedAssetPath = 'seed/mersin.json';

  /// Free, zero-API-key OpenFreeMap vector styles for MapLibre.
  static const String mapStyleLightUrl =
      'https://tiles.openfreemap.org/styles/liberty';
  static const String mapStyleDarkUrl =
      'https://tiles.openfreemap.org/styles/dark';

  /// Local fallback MapLibre style asset paths.
  static const String mapStyleLightAsset = 'assets/map/style_light.json';
  static const String mapStyleDarkAsset = 'assets/map/style_dark.json';

  /// SharedPreferences key for storing demo role.
  static const String demoRoleStorageKey = 'ringbak_demo_role';

  /// SharedPreferences key for storing selected locale code ('tr', 'en', or '').
  static const String localeStorageKey = 'ringbak_locale_code';

  /// SharedPreferences key for storing theme mode ('system', 'light', 'dark').
  static const String themeModeStorageKey = 'ringbak_theme_mode';

  /// SharedPreferences key for offline map region completion status.
  static const String offlineMapReadyPrefix = 'ringbak_offline_map_ready_';
}
