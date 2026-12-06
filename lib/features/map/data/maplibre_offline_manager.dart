import 'dart:async';

import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:ringbak/core/constants/app_constants.dart';
import 'package:ringbak/features/map/domain/offline_map_manager.dart';
import 'package:ringbak/features/map/domain/university_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// MapLibre-backed offline region manager with safe fallback when bounds are `TODO(survey)`.
class MapLibreOfflineManager implements OfflineMapManager {
  MapLibreOfflineManager({SharedPreferences? prefs}) : _prefs = prefs;

  final SharedPreferences? _prefs;
  final StreamController<OfflineMapState> _controller =
      StreamController<OfflineMapState>.broadcast();

  OfflineMapState _current = const OfflineMapState(
    status: OfflineMapStatus.notDownloaded,
  );

  @override
  Stream<OfflineMapState> watchState(String uniId) async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  Future<OfflineMapState> checkStatus(UniversityConfig config) async {
    if (!config.hasSurveyedBounds) {
      _emit(
        const OfflineMapState(
          status: OfflineMapStatus.unavailablePendingSurvey,
        ),
      );
      return _current;
    }

    final isReady =
        _prefs?.getBool('${AppConstants.offlineMapReadyPrefix}${config.id}') ??
            false;
    _emit(
      OfflineMapState(
        status: isReady
            ? OfflineMapStatus.ready
            : OfflineMapStatus.notDownloaded,
        progress: isReady ? 1.0 : 0.0,
      ),
    );
    return _current;
  }

  @override
  Future<void> downloadRegion(
    UniversityConfig config, {
    required bool isDark,
  }) async {
    final bounds = config.campusBounds;
    if (bounds == null) {
      _emit(
        const OfflineMapState(
          status: OfflineMapStatus.unavailablePendingSurvey,
        ),
      );
      return;
    }

    _emit(
      const OfflineMapState(
        status: OfflineMapStatus.downloading,
        progress: 0.05,
      ),
    );

    try {
      final styleUrl = isDark
          ? (config.mapStyleDarkUrl ?? AppConstants.mapStyleDarkAsset)
          : (config.mapStyleLightUrl ?? AppConstants.mapStyleLightAsset);

      await downloadOfflineRegion(
        OfflineRegionDefinition(
          bounds: LatLngBounds(
            southwest: LatLng(bounds.south, bounds.west),
            northeast: LatLng(bounds.north, bounds.east),
          ),
          mapStyleUrl: styleUrl,
          minZoom: 13,
          maxZoom: 17,
        ),
        metadata: {'uniId': config.id},
        onEvent: (event) {
          if (event is InProgress) {
            _emit(
              OfflineMapState(
                status: OfflineMapStatus.downloading,
                progress: event.progress / 100.0,
              ),
            );
          } else if (event is Success) {
            unawaited(
              _prefs?.setBool(
                '${AppConstants.offlineMapReadyPrefix}${config.id}',
                true,
              ),
            );
            _emit(
              const OfflineMapState(
                status: OfflineMapStatus.ready,
                progress: 1.0,
              ),
            );
          } else if (event is Error) {
            _emit(
              OfflineMapState(
                status: OfflineMapStatus.error,
                errorMessage: event.cause.toString(),
              ),
            );
          }
        },
      );
    } catch (error) {
      _emit(
        OfflineMapState(
          status: OfflineMapStatus.error,
          errorMessage: error.toString(),
        ),
      );
    }
  }

  void _emit(OfflineMapState next) {
    _current = next;
    if (!_controller.isClosed) {
      _controller.add(next);
    }
  }

  @override
  void dispose() {
    unawaited(_controller.close());
  }
}

/// Deterministic in-memory offline manager for widget/unit tests.
class MockOfflineMapManager implements OfflineMapManager {
  final StreamController<OfflineMapState> _controller =
      StreamController<OfflineMapState>.broadcast();

  OfflineMapState _current = const OfflineMapState(
    status: OfflineMapStatus.notDownloaded,
  );

  @override
  Stream<OfflineMapState> watchState(String uniId) async* {
    yield _current;
    yield* _controller.stream;
  }

  @override
  Future<OfflineMapState> checkStatus(UniversityConfig config) async {
    if (!config.hasSurveyedBounds) {
      _current = const OfflineMapState(
        status: OfflineMapStatus.unavailablePendingSurvey,
      );
    }
    _controller.add(_current);
    return _current;
  }

  @override
  Future<void> downloadRegion(
    UniversityConfig config, {
    required bool isDark,
  }) async {
    if (!config.hasSurveyedBounds) {
      _current = const OfflineMapState(
        status: OfflineMapStatus.unavailablePendingSurvey,
      );
      _controller.add(_current);
      return;
    }

    _current = const OfflineMapState(
      status: OfflineMapStatus.downloading,
      progress: 0.5,
      estimatedSizeMb: 4.2,
    );
    _controller.add(_current);

    _current = const OfflineMapState(
      status: OfflineMapStatus.ready,
      progress: 1.0,
      estimatedSizeMb: 4.2,
    );
    _controller.add(_current);
  }

  @override
  void dispose() {
    unawaited(_controller.close());
  }
}
