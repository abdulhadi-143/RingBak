import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ringbak/core/constants/app_constants.dart';
import 'package:ringbak/data_sources/firebase/firebase_campus_repositories.dart';
import 'package:ringbak/data_sources/firebase/firebase_live_location_repository.dart';
import 'package:ringbak/data_sources/mock/mock_campus_repositories.dart';
import 'package:ringbak/data_sources/mock/mock_live_location_repository.dart';
import 'package:ringbak/data_sources/mock/seed_loader.dart';
import 'package:ringbak/features/auth/data/demo_auth_repository.dart';
import 'package:ringbak/features/auth/data/firebase_auth_repository.dart';
import 'package:ringbak/features/auth/domain/app_user.dart';
import 'package:ringbak/features/auth/domain/auth_repository.dart';
import 'package:ringbak/features/driver/data/persistent_queue_repository.dart';
import 'package:ringbak/features/driver/data/phone_gps_source.dart';
import 'package:ringbak/features/driver/domain/queue_repository.dart';
import 'package:ringbak/features/driver/domain/shift_state_machine.dart';
import 'package:ringbak/features/home/data/weather_service.dart';
import 'package:ringbak/features/map/data/maplibre_offline_manager.dart';
import 'package:ringbak/features/map/domain/campus_route.dart';
import 'package:ringbak/features/map/domain/campus_stop.dart';
import 'package:ringbak/features/map/domain/offline_map_manager.dart';
import 'package:ringbak/features/map/domain/route_repository.dart';
import 'package:ringbak/features/map/domain/stop_repository.dart';
import 'package:ringbak/features/map/domain/university_config.dart';
import 'package:ringbak/features/map/domain/university_config_repository.dart';
import 'package:ringbak/features/notifications/domain/announcement.dart';
import 'package:ringbak/features/notifications/domain/announcement_repository.dart';
import 'package:ringbak/features/notifications/domain/notification_preferences.dart';
import 'package:ringbak/features/timetable/domain/timetable.dart';
import 'package:ringbak/features/timetable/domain/timetable_repository.dart';
import 'package:ringbak/features/tracking/domain/live_fix.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Overridden in `main.dart` with an initialized [SharedPreferences] instance.
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

/// Single-line DI switch between Demo and Firebase authentication.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (AppConstants.useFirebaseAuth) {
    final repo = FirebaseAuthRepository();
    ref.onDispose(repo.dispose);
    return repo;
  }

  final prefs = ref.watch(sharedPreferencesProvider);
  final repo = DemoAuthRepository(prefs: prefs);
  ref.onDispose(repo.dispose);
  return repo;
});

final authStateProvider = StreamProvider<AppUser?>((ref) async* {
  final repo = ref.watch(authRepositoryProvider);
  yield repo.currentUser;
  yield* repo.watchAuthState();
});

final seedLoaderProvider = Provider<SeedLoader>((ref) => const SeedLoader());

final universityConfigRepositoryProvider =
    Provider<UniversityConfigRepository>((ref) {
  if (AppConstants.useFirebaseBackend) {
    return FirebaseUniversityConfigRepository();
  }
  return MockUniversityConfigRepository(ref.watch(seedLoaderProvider));
});

final routeRepositoryProvider = Provider<RouteRepository>((ref) {
  if (AppConstants.useFirebaseBackend) {
    return FirebaseRouteRepository();
  }
  return MockRouteRepository(ref.watch(seedLoaderProvider));
});

final stopRepositoryProvider = Provider<StopRepository>((ref) {
  if (AppConstants.useFirebaseBackend) {
    return FirebaseStopRepository();
  }
  return MockStopRepository(ref.watch(seedLoaderProvider));
});

final timetableRepositoryProvider = Provider<TimetableRepository>((ref) {
  if (AppConstants.useFirebaseBackend) {
    return FirebaseTimetableRepository();
  }
  return MockTimetableRepository(ref.watch(seedLoaderProvider));
});

final announcementRepositoryProvider = Provider<AnnouncementRepository>((ref) {
  if (AppConstants.useFirebaseBackend) {
    return FirebaseAnnouncementRepository();
  }
  return MockAnnouncementRepository();
});

final liveLocationRepositoryProvider = Provider<LiveLocationRepository>((ref) {
  final LiveLocationRepository repo = AppConstants.useFirebaseBackend
      ? FirebaseLiveLocationRepository()
      : MockLiveLocationRepository();
  ref.onDispose(repo.dispose);
  return repo;
});

final queueRepositoryProvider = Provider<QueueRepository>((ref) {
  final repo = PersistentQueueRepository(
    prefs: ref.watch(sharedPreferencesProvider),
  );
  ref.onDispose(repo.dispose);
  return repo;
});

final locationSourceProvider = Provider<LocationSource>((ref) {
  if (AppConstants.useFirebaseBackend) {
    return PhoneGpsSource();
  }
  final mock = MockLocationSource();
  ref.onDispose(mock.dispose);
  return mock;
});

final shiftControllerProvider =
    StateNotifierProvider<ShiftController, ShiftState>((ref) {
  final uniId = ref.watch(authStateProvider).valueOrNull?.uniId ??
      AppConstants.defaultUniversityId;
  return ShiftController(
    uniId: uniId,
    locationSource: ref.watch(locationSourceProvider),
    liveRepo: ref.watch(liveLocationRepositoryProvider),
    queueRepo: ref.watch(queueRepositoryProvider),
    prefs: ref.watch(sharedPreferencesProvider),
  );
});

final offlineMapManagerProvider = Provider<OfflineMapManager>((ref) {
  final manager = MapLibreOfflineManager(
    prefs: ref.watch(sharedPreferencesProvider),
  );
  ref.onDispose(manager.dispose);
  return manager;
});

final weatherServiceProvider = Provider<WeatherService>((ref) {
  return WeatherService(prefs: ref.watch(sharedPreferencesProvider));
});

final universityConfigProvider =
    StreamProvider.family<UniversityConfig?, String>((ref, uniId) {
  return ref.watch(universityConfigRepositoryProvider).watchConfig(uniId);
});

final campusRoutesProvider =
    StreamProvider.family<List<CampusRoute>, String>((ref, uniId) {
  return ref.watch(routeRepositoryProvider).watchRoutes(uniId);
});

final campusStopsProvider =
    StreamProvider.family<List<CampusStop>, String>((ref, uniId) {
  return ref.watch(stopRepositoryProvider).watchStops(uniId);
});

final timetableListProvider =
    StreamProvider.family<List<Timetable>, String>((ref, uniId) {
  return ref.watch(timetableRepositoryProvider).watchTimetables(uniId);
});

final announcementsProvider =
    StreamProvider.family<List<Announcement>, String>((ref, uniId) {
  return ref.watch(announcementRepositoryProvider).watchAnnouncements(uniId);
});

final activeBusesProvider =
    StreamProvider.family<Map<String, LiveFix>, String>((ref, uniId) {
  return ref.watch(liveLocationRepositoryProvider).watchActiveBuses(uniId);
});

final offlineMapStateProvider =
    StreamProvider.family<OfflineMapState, String>((ref, uniId) {
  return ref.watch(offlineMapManagerProvider).watchState(uniId);
});

/// Favorite stop IDs persisted in SharedPreferences.
final favoriteStopsProvider =
    StateNotifierProvider<FavoriteStopsNotifier, List<String>>((ref) {
  return FavoriteStopsNotifier(ref.watch(sharedPreferencesProvider));
});

class FavoriteStopsNotifier extends StateNotifier<List<String>> {
  FavoriteStopsNotifier(this._prefs)
      : super(_prefs?.getStringList(_key) ?? const <String>[]);

  static const String _key = 'ringbak_favorite_stops';
  final SharedPreferences? _prefs;

  Future<void> toggleFavorite(String stopId) async {
    final next = state.contains(stopId)
        ? state.where((id) => id != stopId).toList()
        : [...state, stopId];
    state = next;
    await _prefs?.setStringList(_key, next);
  }
}

class AccessibilitySettings {
  const AccessibilitySettings({
    this.highContrast = false,
    this.reduceMotion = false,
    this.voiceArrival = false,
    this.oneHandMode = false,
  });

  final bool highContrast;
  final bool reduceMotion;
  final bool voiceArrival;
  final bool oneHandMode;

  AccessibilitySettings copyWith({
    bool? highContrast,
    bool? reduceMotion,
    bool? voiceArrival,
    bool? oneHandMode,
  }) {
    return AccessibilitySettings(
      highContrast: highContrast ?? this.highContrast,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      voiceArrival: voiceArrival ?? this.voiceArrival,
      oneHandMode: oneHandMode ?? this.oneHandMode,
    );
  }
}

final accessibilityProvider =
    StateNotifierProvider<AccessibilityNotifier, AccessibilitySettings>((ref) {
  return AccessibilityNotifier();
});

class AccessibilityNotifier extends StateNotifier<AccessibilitySettings> {
  AccessibilityNotifier() : super(const AccessibilitySettings());

  void setHighContrast(bool v) => state = state.copyWith(highContrast: v);
  void setReduceMotion(bool v) => state = state.copyWith(reduceMotion: v);
  void setVoiceArrival(bool v) => state = state.copyWith(voiceArrival: v);
  void setOneHandMode(bool v) => state = state.copyWith(oneHandMode: v);
}

final notificationPrefsProvider =
    StateNotifierProvider<NotificationPrefsNotifier, NotificationPreferences>(
        (ref) {
  return NotificationPrefsNotifier();
});

class NotificationPrefsNotifier extends StateNotifier<NotificationPreferences> {
  NotificationPrefsNotifier() : super(const NotificationPreferences());

  void setArriving(bool v) => state = state.copyWith(arriving2Min: v);
  void setDelays(bool v) => state = state.copyWith(delays: v);
  void setEmergencies(bool v) => state = state.copyWith(emergencies: v);
}

final localeProvider = StateNotifierProvider<LocaleNotifier, Locale?>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return LocaleNotifier(prefs);
});

class LocaleNotifier extends StateNotifier<Locale?> {
  LocaleNotifier(this._prefs) : super(_loadInitial(_prefs));

  final SharedPreferences? _prefs;

  static Locale? _loadInitial(SharedPreferences? prefs) {
    final code = prefs?.getString(AppConstants.localeStorageKey);
    if (code == null || code.isEmpty) {
      return null;
    }
    return Locale(code);
  }

  Future<void> setLocale(Locale? locale) async {
    state = locale;
    if (locale == null) {
      await _prefs?.remove(AppConstants.localeStorageKey);
    } else {
      await _prefs?.setString(
        AppConstants.localeStorageKey,
        locale.languageCode,
      );
    }
  }
}

final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return ThemeModeNotifier(prefs);
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier(this._prefs) : super(_loadInitial(_prefs));

  final SharedPreferences? _prefs;

  static ThemeMode _loadInitial(SharedPreferences? prefs) {
    final raw = prefs?.getString(AppConstants.themeModeStorageKey);
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    await _prefs?.setString(AppConstants.themeModeStorageKey, mode.name);
  }
}
