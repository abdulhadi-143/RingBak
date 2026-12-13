import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ringbak/app.dart';
import 'package:ringbak/core/di/providers.dart';
import 'package:ringbak/features/auth/data/demo_auth_repository.dart';
import 'package:ringbak/features/map/data/maplibre_offline_manager.dart';
import 'package:ringbak/features/map/domain/campus_route.dart';
import 'package:ringbak/features/map/domain/campus_stop.dart';
import 'package:ringbak/features/map/domain/university_config.dart';
import 'package:ringbak/features/timetable/domain/timetable.dart';
import 'package:ringbak/features/tracking/domain/live_fix.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'ringbak_locale_code': 'tr'});
  });

  List<Override> buildOverrides(
    SharedPreferences prefs,
    MockOfflineMapManager mockOffline,
    DemoAuthRepository mockAuth,
  ) {
    const config = UniversityConfig(
      id: 'mersin_ciftlikkoy',
      names: {'tr': 'Mersin Üniversitesi', 'en': 'Mersin University'},
      languages: ['tr', 'en'],
      timezone: 'Europe/Istanbul',
    );
    return [
      sharedPreferencesProvider.overrideWithValue(prefs),
      authRepositoryProvider.overrideWithValue(mockAuth),
      offlineMapManagerProvider.overrideWithValue(mockOffline),
      universityConfigProvider.overrideWith((ref, id) => Stream.value(config)),
      campusRoutesProvider
          .overrideWith((ref, id) => Stream.value(const <CampusRoute>[])),
      campusStopsProvider
          .overrideWith((ref, id) => Stream.value(const <CampusStop>[])),
      activeBusesProvider
          .overrideWith((ref, id) => Stream.value(const <String, LiveFix>{})),
      // Home reads today's timetable for its no-service line; keep the
      // test off Firebase (useFirebaseBackend defaults to true).
      timetableListProvider
          .overrideWith((ref, id) => Stream.value(const <Timetable>[])),
    ];
  }

  testWidgets('App launches directly into Student Home without a login wall',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final mockOffline = MockOfflineMapManager();
    final mockAuth = DemoAuthRepository(prefs: prefs);
    addTearDown(() {
      mockOffline.dispose();
      mockAuth.dispose();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: buildOverrides(prefs, mockOffline, mockAuth),
        child: const RingBakApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ana Sayfa'), findsWidgets);
    expect(find.text('Saatler'), findsWidgets);
    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('Ayarlar'), findsOneWidget);
  });

  testWidgets('Driver Sign In is discreetly inside Settings', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final mockOffline = MockOfflineMapManager();
    final mockAuth = DemoAuthRepository(prefs: prefs);
    addTearDown(() {
      mockOffline.dispose();
      mockAuth.dispose();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: buildOverrides(prefs, mockOffline, mockAuth),
        child: const RingBakApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ayarlar'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('settings_driver_portal_tile')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('driver_username_field')), findsOneWidget);
    expect(find.byKey(const ValueKey('driver_password_field')), findsOneWidget);
  });
}
