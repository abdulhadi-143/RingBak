import 'package:flutter_test/flutter_test.dart';
import 'package:ringbak/features/map/data/maplibre_offline_manager.dart';
import 'package:ringbak/features/map/domain/geo_point.dart';
import 'package:ringbak/features/map/domain/offline_map_manager.dart';
import 'package:ringbak/features/map/domain/university_config.dart';

void main() {
  group('MockOfflineMapManager', () {
    test('reports unavailablePendingSurvey when bounds are TODO(survey)',
        () async {
      final manager = MockOfflineMapManager();
      addTearDown(manager.dispose);

      const config = UniversityConfig(
        id: 'mersin_ciftlikkoy',
        names: {'tr': 'Mersin Üniversitesi'},
        languages: ['tr', 'en'],
        timezone: 'Europe/Istanbul',
      );

      final state = await manager.checkStatus(config);
      expect(state.status, OfflineMapStatus.unavailablePendingSurvey);
    });

    test('transitions through downloading to ready when bounds exist',
        () async {
      final manager = MockOfflineMapManager();
      addTearDown(manager.dispose);

      const config = UniversityConfig(
        id: 'mersin_ciftlikkoy',
        names: {'tr': 'Mersin Üniversitesi'},
        languages: ['tr', 'en'],
        timezone: 'Europe/Istanbul',
        defaultCenter: GeoPoint(lat: 36.79, lng: 33.99),
        campusBounds: CampusBounds(
          north: 36.80,
          south: 36.78,
          east: 34.00,
          west: 33.98,
        ),
      );

      final states = <OfflineMapStatus>[];
      final sub = manager.watchState(config.id).listen((s) {
        states.add(s.status);
      });
      addTearDown(sub.cancel);

      await pumpEventQueue();
      await manager.downloadRegion(config, isDark: false);
      await pumpEventQueue();

      expect(states, contains(OfflineMapStatus.downloading));
      expect(states.last, OfflineMapStatus.ready);
    });
  });
}
