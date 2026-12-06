import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ringbak/core/di/providers.dart';
import 'package:ringbak/features/map/data/maplibre_offline_manager.dart';
import 'package:ringbak/features/map/domain/campus_stop.dart';
import 'package:ringbak/features/map/domain/university_config.dart';
import 'package:ringbak/features/map/presentation/campus_map_view.dart';

void main() {
  testWidgets(
      'CampusMapView shows survey-pending state, stop count, and OSM attribution',
      (tester) async {
    final mockOffline = MockOfflineMapManager();

    const config = UniversityConfig(
      id: 'mersin_ciftlikkoy',
      names: {'tr': 'Mersin Üniversitesi', 'en': 'Mersin University'},
      languages: ['tr', 'en'],
      timezone: 'Europe/Istanbul',
    );

    const stops = [
      CampusStop(
        id: 'stop_rektorluk',
        names: {'tr': 'Rektörlük', 'en': 'Rectorate'},
        routeIds: ['ciftlikkoy_ring_main'],
        type: StopType.faculty,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          offlineMapManagerProvider.overrideWithValue(mockOffline),
        ],
        child: const MaterialApp(
          locale: Locale('tr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: CampusMapView(
              config: config,
              routes: [],
              stops: stops,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('© OpenStreetMap katkıda bulunanlar'), findsOneWidget);
    expect(find.text('Saha ölçümü bekleniyor (TODO(survey))'), findsOneWidget);
    expect(find.text('1 durak adayı yüklendi'), findsOneWidget);
  });
}
