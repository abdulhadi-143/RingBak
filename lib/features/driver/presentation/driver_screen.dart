import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ringbak/core/constants/app_constants.dart';
import 'package:ringbak/core/di/providers.dart';
import 'package:ringbak/core/router/app_router.dart';
import 'package:ringbak/core/theme/app_theme.dart';
import 'package:ringbak/features/driver/domain/ring_simulator.dart';
import 'package:ringbak/features/driver/domain/shift_state_machine.dart';
import 'package:ringbak/features/map/domain/campus_route.dart';
import 'package:ringbak/features/map/domain/campus_stop.dart';
import 'package:ringbak/features/map/domain/geo_point.dart';
import 'package:ringbak/features/tracking/domain/ring_telemetry.dart';
import 'package:ringbak/l10n/app_localizations.dart';

/// Single-screen Driver console with large shift controls, status
/// metrics, direction, Simulate Run, and Record Route mode.
class DriverScreen extends ConsumerStatefulWidget {
  const DriverScreen({super.key});

  @override
  ConsumerState<DriverScreen> createState() => _DriverScreenState();
}

class _DriverScreenState extends ConsumerState<DriverScreen> {
  RingSimulator? _simulator;
  bool _simulating = false;

  @override
  void dispose() {
    _simulator?.cancel();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  Future<void> _simulate(
    String uniId,
    String direction,
    List<GeoPoint> stops,
  ) async {
    final simulator = RingSimulator(ref.read(liveLocationRepositoryProvider));
    _simulator = simulator;
    setState(() => _simulating = true);
    var message = AppLocalizations.of(context).simulationFinished;
    try {
      await simulator.run(uniId: uniId, direction: direction, stops: stops);
    } catch (_) {
      if (mounted) message = AppLocalizations.of(context).simulationFailed;
    }
    if (!mounted) return;
    setState(() => _simulating = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final shift = ref.watch(shiftControllerProvider);
    final controller = ref.read(shiftControllerProvider.notifier);
    final uniId = ref.watch(authStateProvider).valueOrNull?.uniId ??
        AppConstants.defaultUniversityId;
    final routes = ref.watch(campusRoutesProvider(uniId)).valueOrNull ??
        const <CampusRoute>[];
    final allStops = ref.watch(campusStopsProvider(uniId)).valueOrNull ??
        const <CampusStop>[];
    final route = RingTelemetry.routeForDirection(routes, shift.direction);
    final direction = route?.direction ?? shift.direction;
    final stopPoints = [
      for (final stop in RingTelemetry.stopsForRoute(allStops, route))
        if (stop.location != null) stop.location!,
    ];
    final language = Localizations.localeOf(context).languageCode;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.driverScreenTitle),
        actions: [
          IconButton(
            tooltip: l10n.navSettings,
            icon: const Icon(Icons.settings_rounded),
            onPressed: () => context.go(AppRoutes.driverSettings),
          ),
          IconButton(
            tooltip: l10n.signOut,
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (shift.hasRecoverableShift)
              Card(
                color: AppTheme.foreground(context).withValues(alpha: 0.14),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.shiftResumePrompt,
                        style: theme.textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          FilledButton(
                            onPressed: controller.resumeRecoveredShift,
                            child: Text(l10n.shiftResume),
                          ),
                          const SizedBox(width: 12),
                          TextButton(
                            onPressed: controller.discardRecoveredShift,
                            child: Text(l10n.cancel),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(
                      l10n.shiftTimerLabel,
                      style: theme.textTheme.labelSmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatDuration(shift.elapsed),
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: shift.canStart
                                ? () => controller.startShift()
                                : null,
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: Text(l10n.shiftStart),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed:
                                shift.canPause ? controller.pauseShift : null,
                            icon: const Icon(Icons.pause_rounded),
                            label: Text(l10n.shiftPause),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed:
                                shift.canResume ? controller.resumeShift : null,
                            icon: const Icon(Icons.play_circle_outline_rounded),
                            label: Text(l10n.shiftResume),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.foreground(context),
                              foregroundColor: Theme.of(context).colorScheme.surface,
                            ),
                            onPressed:
                                shift.canFinish ? controller.finishShift : null,
                            icon: const Icon(Icons.stop_rounded),
                            label: Text(l10n.shiftFinish),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _StatusRow(
                      label: l10n.gpsStatusLabel,
                      value: '${shift.sentCount} fix',
                      icon: Icons.gps_fixed_rounded,
                      color: shift.status == ShiftStatus.active
                          ? AppTheme.foreground(context)
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                    const Divider(),
                    _StatusRow(
                      label: l10n.networkStatusOnline,
                      value: shift.isOnline
                          ? l10n.networkStatusOnline
                          : l10n.networkStatusOffline,
                      icon: shift.isOnline
                          ? Icons.wifi_rounded
                          : Icons.wifi_off_rounded,
                      color: shift.isOnline
                          ? AppTheme.foreground(context)
                          : AppTheme.foreground(context),
                    ),
                    const Divider(),
                    _StatusRow(
                      label: l10n.offlineQueueLabel,
                      value: '${shift.queuedCount}',
                      icon: Icons.cloud_upload_rounded,
                      color: shift.queuedCount > 0
                          ? AppTheme.foreground(context)
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.recordRouteMode),
                      subtitle: Text(
                        l10n.recordRoutePoints(shift.recordedPoints.length),
                      ),
                      value: shift.recordRouteEnabled,
                      onChanged: controller.setRecordRouteEnabled,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l10n.ringDirection, style: theme.textTheme.bodyLarge),
                    const SizedBox(height: 10),
                    if (routes.length > 1)
                      SegmentedButton<String>(
                        showSelectedIcon: false,
                        segments: [
                          for (final item in routes)
                            ButtonSegment(
                              value: item.direction,
                              label: Text(item.localizedName(language)),
                            ),
                        ],
                        selected: {direction},
                        onSelectionChanged: _simulating
                            ? null
                            : (selection) =>
                                controller.setDirection(selection.first),
                      ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _simulating ||
                              !shift.canStart ||
                              stopPoints.length < 2
                          ? null
                          : () => unawaited(
                                _simulate(uniId, direction, stopPoints),
                              ),
                      icon: const Icon(Icons.play_circle_rounded),
                      label: Text(
                        _simulating ? l10n.simulationRunning : l10n.simulateRun,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(label)),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}

class DriverSettingsScreen extends ConsumerWidget {
  const DriverSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.go(AppRoutes.driver),
        ),
        title: Text(l10n.navSettings),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: FilledButton.icon(
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
            icon: const Icon(Icons.logout_rounded),
            label: Text(l10n.switchRole),
          ),
        ),
      ),
    );
  }
}
