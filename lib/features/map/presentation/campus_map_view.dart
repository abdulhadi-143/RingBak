import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:ringbak/core/constants/app_constants.dart';
import 'package:ringbak/core/di/providers.dart';
import 'package:ringbak/core/theme/app_theme.dart';
import 'package:ringbak/features/map/domain/campus_route.dart';
import 'package:ringbak/features/map/domain/campus_stop.dart';
import 'package:ringbak/features/map/domain/geo_point.dart';
import 'package:ringbak/features/map/domain/offline_map_manager.dart';
import 'package:ringbak/features/map/domain/university_config.dart';
import 'package:ringbak/features/tracking/domain/live_fix.dart';
import 'package:ringbak/features/tracking/domain/ring_telemetry.dart';
import 'package:ringbak/l10n/app_localizations.dart';

/// Encapsulated MapLibre wrapper. No other feature imports `maplibre_gl`.
///
/// Draws no route polyline: only the selected direction's individual
/// numbered tappable stops, every live shuttle, the user, a dashed
/// walking line to the clicked stop, and a pulsing ring
/// around the selected stop. Annotations are redrawn only when their
/// inputs change, and redraws are queued so live updates cannot race.
class CampusMapView extends ConsumerStatefulWidget {
  const CampusMapView({
    super.key,
    required this.config,
    required this.routes,
    required this.stops,
    this.liveFixes = const <LiveFix>[],
    this.selectedStop,
    this.userLocation,
    this.onStopTap,
  });

  final UniversityConfig config;
  final List<CampusRoute> routes;
  final List<CampusStop> stops;
  final List<LiveFix> liveFixes;
  final CampusStop? selectedStop;
  final GeoPoint? userLocation;
  final void Function(CampusStop stop)? onStopTap;

  @override
  ConsumerState<CampusMapView> createState() => _CampusMapViewState();
}

class _CampusMapViewState extends ConsumerState<CampusMapView> {
  MapLibreMapController? _controller;
  bool _styleLoaded = false;
  String _signature = '';
  Future<void> _drawQueue = Future<void>.value();
  final Map<String, CampusStop> _stopByCircleId = {};
  final Map<String, CampusStop> _stopBySymbolId = {};
  Circle? _pulseCircle;
  Timer? _pulseTimer;
  bool _pulseLarge = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(offlineMapManagerProvider).checkStatus(widget.config),
    );
  }

  @override
  void didUpdateWidget(CampusMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_styleLoaded && _currentSignature() != _signature) {
      _scheduleDraw();
    }
  }

  @override
  void dispose() {
    _pulseTimer?.cancel();
    super.dispose();
  }

  bool get _isDark => Theme.of(context).brightness == Brightness.dark;
  String get _inkHex => _isDark ? '#EEF2F5' : '#0F1419';
  String get _paperHex => _isDark ? '#0B0E12' : '#FFFFFF';
  String get _brandHex => _isDark ? '#2E7BC4' : '#0F4C81';
  String get _signalHex => _isDark ? '#FF6B35' : '#FF5A1F';

  String _currentSignature() {
    final buffer = StringBuffer(_isDark ? 'dark;' : 'light;');
    for (final route in widget.routes) {
      buffer.write('${route.id};');
    }
    for (final stop in widget.stops) {
      final loc = stop.location;
      buffer.write('${stop.id}:${stop.order}:${loc?.lat},${loc?.lng};');
    }
    for (final fix in widget.liveFixes) {
      buffer.write(
        '${fix.busId}:${fix.lat},${fix.lng}:${fix.direction}:'
        '${fix.timestamp.millisecondsSinceEpoch};',
      );
    }
    final user = widget.userLocation;
    buffer.write('${widget.selectedStop?.id}:${user?.lat},${user?.lng}');
    return buffer.toString();
  }

  void _onMapCreated(MapLibreMapController controller) {
    _controller = controller;
    controller.onCircleTapped.add((circle) {
      final stop = _stopByCircleId[circle.id];
      if (stop != null) widget.onStopTap?.call(stop);
    });
    controller.onSymbolTapped.add((symbol) {
      final stop = _stopBySymbolId[symbol.id];
      if (stop != null) widget.onStopTap?.call(stop);
    });
  }

  void _onStyleLoaded() {
    _styleLoaded = true;
    _scheduleDraw();
  }

  void _scheduleDraw() {
    _signature = _currentSignature();
    _drawQueue = _drawQueue.then((_) => _draw());
    unawaited(_drawQueue);
  }

  Future<void> _draw() async {
    final controller = _controller;
    if (controller == null || !_styleLoaded) return;
    try {
      await controller.clearLines();
      await controller.clearCircles();
      await controller.clearSymbols();
      _stopByCircleId.clear();
      _stopBySymbolId.clear();
      _pulseCircle = null;

      final selected = widget.selectedStop?.location;
      final user = widget.userLocation;
      if (user != null && selected != null) {
        await _drawDashedWalk(controller, user, selected);
      }
      if (selected != null) {
        // Circle radius is in screen pixels in MapLibre, so this is a
        // visual pulse, not the telemetry ring radius in metres.
        _pulseCircle = await controller.addCircle(
          CircleOptions(
            geometry: LatLng(selected.lat, selected.lng),
            circleRadius: 20,
            circleColor: _signalHex,
            circleOpacity: 0.16,
            circleStrokeWidth: 3,
            circleStrokeColor: _signalHex,
          ),
        );
      }

      for (final stop in widget.stops) {
        final loc = stop.location;
        if (loc == null) continue;
        final circle = await controller.addCircle(
          CircleOptions(
            geometry: LatLng(loc.lat, loc.lng),
            circleRadius: 11,
            circleColor: widget.selectedStop?.id == stop.id
                ? _signalHex
                : _brandHex,
            circleStrokeWidth: 2,
            circleStrokeColor: _paperHex,
          ),
        );
        _stopByCircleId[circle.id] = stop;
        if (stop.order != null) {
          final symbol = await controller.addSymbol(
            SymbolOptions(
              geometry: LatLng(loc.lat, loc.lng),
              textField: '${stop.order}',
              textSize: 11,
              textColor: _paperHex,
            ),
          );
          _stopBySymbolId[symbol.id] = stop;
        }
      }

      if (user != null) {
        await controller.addCircle(
          CircleOptions(
            geometry: LatLng(user.lat, user.lng),
            circleRadius: 8,
            circleColor: _paperHex,
            circleStrokeWidth: 3,
            circleStrokeColor: _inkHex,
          ),
        );
      }

      for (final fix in widget.liveFixes) {
        await controller.addCircle(
          CircleOptions(
            geometry: LatLng(fix.lat, fix.lng),
            circleRadius: 12,
            circleColor: _inkHex,
            circleStrokeWidth: 2,
            circleStrokeColor: _paperHex,
          ),
        );
        await controller.addSymbol(
          SymbolOptions(
            geometry: LatLng(fix.lat, fix.lng),
            textField: 'R1',
            textSize: 10,
            textColor: _paperHex,
          ),
        );
        // Live dot: signal only while telemetry is fresh.
        final ageSeconds = DateTime.now()
                .difference(fix.timestamp)
                .inSeconds;
        if (ageSeconds >= 0 && ageSeconds <= 180) {
          await controller.addCircle(
            CircleOptions(
              geometry: LatLng(fix.lat, fix.lng),
              circleRadius: 4,
              circleColor: _signalHex,
              circleStrokeWidth: 1.5,
              circleStrokeColor: _paperHex,
            ),
          );
        }
      }
      _syncPulseTimer();
    } catch (_) {
      // A style reload can invalidate annotations mid-draw; the next
      // style-loaded or data change redraws everything.
    }
  }

  /// `LineOptions` has no dash pattern, so the walking line is drawn
  /// as short segments, capped so a far-away user stays cheap.
  Future<void> _drawDashedWalk(
    MapLibreMapController controller,
    GeoPoint user,
    GeoPoint stop,
  ) async {
    final distance = RingTelemetry.distanceMeters(user, stop);
    final steps = math.min(60, math.max(1, (distance / 30).ceil()));
    for (var i = 0; i < steps; i++) {
      final from = RingTelemetry.interpolate(user, stop, i / steps);
      final to = RingTelemetry.interpolate(user, stop, (i + 0.6) / steps);
      await controller.addLine(
        LineOptions(
          geometry: [LatLng(from.lat, from.lng), LatLng(to.lat, to.lng)],
          lineColor: _brandHex,
          lineWidth: 3.5,
          lineOpacity: 0.9,
        ),
      );
    }
  }

  void _syncPulseTimer() {
    if (_pulseCircle == null) {
      _pulseTimer?.cancel();
      _pulseTimer = null;
      return;
    }
    _pulseTimer ??= Timer.periodic(const Duration(milliseconds: 700), (_) {
      final controller = _controller;
      final circle = _pulseCircle;
      if (controller == null || circle == null) return;
      _pulseLarge = !_pulseLarge;
      unawaited(
        controller
            .updateCircle(
              circle,
              CircleOptions(circleRadius: _pulseLarge ? 28 : 18),
            )
            .catchError((Object _) {}),
      );
    });
  }

  Future<void> _recenter() async {
    final center = widget.config.defaultCenter;
    if (_controller == null || center == null) return;
    await _controller!.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(center.lat, center.lng), 15.2),
    );
  }

  Future<void> _zoomBy(double delta) async {
    if (_controller == null) return;
    await _controller!.animateCamera(
      delta > 0 ? CameraUpdate.zoomIn() : CameraUpdate.zoomOut(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final offlineAsync =
        ref.watch(offlineMapStateProvider(widget.config.id));
    final offlineState = offlineAsync.valueOrNull;

    return Stack(
      children: [
        if (widget.config.hasSurveyedBounds)
          MapLibreMap(
            styleString: isDark
                ? (widget.config.mapStyleDarkUrl ??
                    AppConstants.mapStyleDarkUrl)
                : (widget.config.mapStyleLightUrl ??
                    AppConstants.mapStyleLightUrl),
            initialCameraPosition: CameraPosition(
              target: LatLng(
                widget.config.defaultCenter!.lat,
                widget.config.defaultCenter!.lng,
              ),
              zoom: 15.0,
            ),
            compassEnabled: true,
            myLocationEnabled: false,
            attributionButtonMargins: const math.Point(0, -100),
            onMapCreated: _onMapCreated,
            onStyleLoadedCallback: _onStyleLoaded,
          )
        else
          _SurveyPendingPlaceholder(
            stopCount: widget.stops.length,
            universityName: widget.config.localizedName(
              Localizations.localeOf(context).languageCode,
            ),
          ),

        // Top Offline Map Status Banner
        if (offlineState != null &&
            offlineState.status != OfflineMapStatus.unavailablePendingSurvey)
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: _OfflineBanner(
              state: offlineState,
              onDownload: () => ref
                  .read(offlineMapManagerProvider)
                  .downloadRegion(widget.config, isDark: isDark),
            ),
          ),

        // Map Controls (Zoom & Recenter)
        if (widget.config.hasSurveyedBounds)
          Positioned(
            right: 12,
            bottom: 44,
            child: Column(
              children: [
                _MapControlButton(
                  tooltip: l10n.mapZoomIn,
                  icon: Icons.add_rounded,
                  onPressed: () => _zoomBy(1),
                ),
                const SizedBox(height: 8),
                _MapControlButton(
                  tooltip: l10n.mapZoomOut,
                  icon: Icons.remove_rounded,
                  onPressed: () => _zoomBy(-1),
                ),
                const SizedBox(height: 8),
                _MapControlButton(
                  tooltip: l10n.mapRecenter,
                  icon: Icons.my_location_rounded,
                  onPressed: _recenter,
                ),
              ],
            ),
          ),

        // Mandatory OpenStreetMap Attribution
        Positioned(
          left: 12,
          bottom: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
              ),
            ),
            child: Text(
              l10n.osmAttribution,
              style: theme.textTheme.labelSmall,
            ),
          ),
        ),
      ],
    );
  }
}

class _SurveyPendingPlaceholder extends StatelessWidget {
  const _SurveyPendingPlaceholder({
    required this.stopCount,
    required this.universityName,
  });

  final int stopCount;
  final String universityName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.all(24),
      color: theme.colorScheme.surface,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Card(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.map_outlined,
                    size: 40,
                    color: AppTheme.foreground(context),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    universityName,
                    style: theme.textTheme.displaySmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.mapSurveyPendingTitle,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: AppTheme.foreground(context),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.mapSurveyPendingBody,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Chip(
                    label: Text(l10n.stopsLoadedCount(stopCount)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.state, required this.onDownload});

  final OfflineMapState state;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    final (label, color) = switch (state.status) {
      OfflineMapStatus.ready => (l10n.offlineMapReady, AppTheme.foreground(context)),
      OfflineMapStatus.downloading => (
          l10n.offlineMapDownloading,
          AppTheme.foreground(context),
        ),
      OfflineMapStatus.error => (l10n.offlineMapError, AppTheme.foreground(context)),
      OfflineMapStatus.notDownloaded => (
          l10n.offlineMapNeedsDownload,
          AppTheme.foreground(context),
        ),
      OfflineMapStatus.unavailablePendingSurvey => (
          l10n.mapSurveyPendingTitle,
          AppTheme.foreground(context),
        ),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Icon(Icons.offline_pin_rounded, color: color, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: theme.textTheme.bodyMedium),
                  if (state.status == OfflineMapStatus.downloading)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: LinearProgressIndicator(value: state.progress),
                    ),
                ],
              ),
            ),
            if (state.status == OfflineMapStatus.notDownloaded ||
                state.status == OfflineMapStatus.error)
              TextButton(
                onPressed: onDownload,
                child: Text(l10n.offlineMapDownloadButton),
              ),
          ],
        ),
      ),
    );
  }
}

class _MapControlButton extends StatelessWidget {
  const _MapControlButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      shape: CircleBorder(
        side: BorderSide(color: theme.colorScheme.outline),
      ),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
      ),
    );
  }
}
