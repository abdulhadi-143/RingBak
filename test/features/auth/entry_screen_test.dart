import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ringbak/app.dart';
import 'package:ringbak/core/di/providers.dart';
import 'package:ringbak/features/map/data/maplibre_offline_manager.dart';
import 'package:ringbak/features/map/domain/university_config.dart';
import 'package:ringbak/features/map/domain/university_config_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestConfigRepo implements UniversityConfigRepository {
  @override
  Future<UniversityConfig?> getConfig(String uniId) async =>
      const UniversityConfig(
        id: 'mersin_ciftlikkoy',
        names: {'tr': 'Mersin Üniversitesi', 'en': 'Mersin University'},
        languages: ['tr', 'en'],
        timezone: 'Europe/Istanbul',
      );

  @override
  Stream<UniversityConfig?> watchConfig(String uniId) async* {
    yield await getConfig(uniId);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'ringbak_locale_code': 'tr'});
  });

  testWidgets('App launches directly into Student Home without a login wall',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final mockOffline = MockOfflineMapManager();
    addTearDown(mockOffline.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          offlineMapManagerProvider.overrideWithValue(mockOffline),
          universityConfigRepositoryProvider.overrideWithValue(_TestConfigRepo()),
        ],
        child: const RingBakApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ana Sayfa'), findsWidgets);
    expect(find.text('Saatler'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('Ayarlar'), findsOneWidget);
  });

  testWidgets('Driver Sign In is discreetly inside Settings', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final mockOffline = MockOfflineMapManager();
    addTearDown(mockOffline.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          offlineMapManagerProvider.overrideWithValue(mockOffline),
          universityConfigRepositoryProvider.overrideWithValue(_TestConfigRepo()),
        ],
        child: const RingBakApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ayarlar'));
    await tester.pumpAndSettle();

    final tile = find.byKey(const ValueKey('settings_driver_portal_tile'));
    await tester.scrollUntilVisible(tile, 200);
    await tester.tap(tile);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('driver_username_field')), findsOneWidget);
    expect(find.byKey(const ValueKey('driver_password_field')), findsOneWidget);
  });
}
