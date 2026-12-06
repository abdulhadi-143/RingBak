import 'dart:math' show Point;
import 'package:flutter/material.dart';
import 'package:ringbak/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:ringbak/core/constants/app_constants.dart';
import 'package:ringbak/core/di/providers.dart';
import 'package:ringbak/core/theme/app_theme.dart';
import 'package:ringbak/features/map/domain/campus_route.dart';
import 'package:ringbak/features/map/domain/campus_stop.dart';
import 'package:ringbak/features/map/domain/offline_map_manager.dart';
import 'package:ringbak/features/map/domain/university_config.dart';
import 'package:ringbak/features/map/presentation/polyline_decoder.dart';

/// Encapsulated MapLibre wrapper. No other feature imports `maplibre_gl`.
class CampusMapView extends ConsumerStatefulWidget {
  const CampusMapView({
    super.key,
    required this.config,
    required this.routes,
    required this.stops,
  });

  final UniversityConfig config;
  final List<CampusRoute> routes;
  final List<CampusStop> stops;

  @override
  ConsumerState<CampusMapView> createState() => _CampusMapViewState();
}

class _CampusMapViewState extends ConsumerState<CampusMapView> {
  MapLibreMapController? _controller;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(offlineMapManagerProvider).checkStatus(widget.config),
    );
  }

  Future<void> _onMapCreated(MapLibreMapController controller) async {
    _controller = controller;
  }

  Future<void> _onStyleLoaded() async {
    final controller = _controller;
    if (controller == null) return;

    for (final route in widget.routes) {
      final encoded = route.encodedPolyline;
      if (encoded == null || encoded.isEmpty) continue;
      final points = PolylineDecoder.decode(encoded);
      if (points.length < 2) continue;

      await controller.addLine(
        LineOptions(
          geometry: points.map((p) => LatLng(p.lat, p.lng)).toList(),
          lineColor: '#182958',
          lineWidth: 4.5,
          lineOpacity: 0.85,
        ),
      );
    }

    for (final stop in widget.stops) {
      final loc = stop.location;
      if (loc == null) continue;
      await controller.addCircle(
        CircleOptions(
          geometry: LatLng(loc.lat, loc.lng),
          circleRadius: 7,
          circleColor: '#F47920',
          circleStrokeWidth: 2,
          circleStrokeColor: '#FFFFFF',
        ),
      );
    }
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
                ? (widget.config.mapStyleDarkUrl ?? AppConstants.mapStyleDarkUrl)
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
            attributionButtonMargins: const Point(0, -100),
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
                  const Icon(
                    Icons.map_outlined,
                    size: 40,
                    color: AppTheme.universityOrange,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    universityName,
                    style: theme.textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.mapSurveyPendingTitle,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: AppTheme.universityOrange,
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
      OfflineMapStatus.ready => (l10n.offlineMapReady, AppTheme.successGreen),
      OfflineMapStatus.downloading => (
          l10n.offlineMapDownloading,
          AppTheme.universityNavy,
        ),
      OfflineMapStatus.error => (l10n.offlineMapError, AppTheme.dangerRed),
      OfflineMapStatus.notDownloaded => (
          l10n.offlineMapNeedsDownload,
          AppTheme.universityOrange,
        ),
      OfflineMapStatus.unavailablePendingSurvey => (
          l10n.mapSurveyPendingTitle,
          AppTheme.warningAmber,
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
    return FloatingActionButton.small(
      heroTag: null,
      tooltip: tooltip,
      onPressed: onPressed,
      child: Icon(icon),
    );
  }
}
