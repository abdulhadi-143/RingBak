import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ringbak/core/constants/app_constants.dart';
import 'package:ringbak/core/di/providers.dart';
import 'package:ringbak/core/router/app_router.dart';
import 'package:ringbak/core/theme/ringbak_theme.dart';
import 'package:ringbak/features/auth/presentation/entry_screen.dart';
import 'package:ringbak/features/deals/presentation/deals_tab.dart';
import 'package:ringbak/features/map/domain/campus_route.dart';
import 'package:ringbak/features/map/domain/campus_stop.dart';
import 'package:ringbak/features/map/domain/geo_point.dart';
import 'package:ringbak/features/map/presentation/campus_map_view.dart';
import 'package:ringbak/features/profile/presentation/profile_screen.dart';
import 'package:ringbak/features/settings/presentation/settings_screen.dart';
import 'package:ringbak/features/timetable/domain/timetable.dart';
import 'package:ringbak/features/timetable/domain/timetable_logic.dart';
import 'package:ringbak/features/timetable/presentation/timetable_screen.dart';
import 'package:ringbak/features/tracking/data/user_location_service.dart';
import 'package:ringbak/features/tracking/domain/eta_engine.dart';
import 'package:ringbak/features/tracking/domain/live_fix.dart';
import 'package:ringbak/features/tracking/domain/ring_telemetry.dart';
import 'package:ringbak/features/tracking/presentation/bus_sheet.dart';
import 'package:ringbak/features/tracking/presentation/stop_sheet.dart';
import 'package:ringbak/l10n/app_localizations.dart';

/// Student shell v3: editorial top bar (logo, TR/EN pill, light/dark
/// toggle), persistent floating pill dock (Ring / Fırsatlar), 1.6s
/// launch splash fading into the shell. Timetable/profile/settings
/// routes keep working underneath the same chrome.
class StudentShell extends ConsumerStatefulWidget {
  const StudentShell({super.key, required this.initialIndex});

  final int initialIndex;

  @override
  ConsumerState<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends ConsumerState<StudentShell> {
  int _dockIndex = 0;
  bool _splashVisible = true;

  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _splashVisible = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localeCode = ref.watch(localeProvider)?.languageCode ??
        Localizations.localeOf(context).languageCode;

    final body = switch (widget.initialIndex) {
      1 => const TimetableScreen(),
      2 => const ProfileScreen(),
      3 => const SettingsScreen(),
      _ => _dockIndex == 1
          ? DealsTab(onShowCode: () {})
          : const _StudentHomeBody(),
    };

    return Stack(
      children: [
        Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 4),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: RingBakColors.navy,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: RingBakColors.orange,
                            width: 2.5,
                          ),
                        ),
                        child: const Icon(
                          Icons.directions_bus_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'RingBak',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      _PillToggle(
                        labels: const ['TR', 'EN'],
                        selected: localeCode == 'en' ? 1 : 0,
                        onSelect: (index) {
                          unawaited(
                            ref
                                .read(localeProvider.notifier)
                                .setLocale(Locale(index == 1 ? 'en' : 'tr')),
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: isDark ? 'Light' : 'Dark',
                        icon: Icon(
                          isDark
                              ? Icons.light_mode_rounded
                              : Icons.dark_mode_rounded,
                        ),
                        onPressed: () {
                          unawaited(
                            ref.read(themeModeProvider.notifier).setThemeMode(
                                  isDark ? ThemeMode.light : ThemeMode.dark,
                                ),
                          );
                        },
                      ),
                      IconButton(
                        tooltip: l10n.navSettings,
                        icon: const Icon(Icons.settings_rounded),
                        onPressed: () => context.go(AppRoutes.studentSettings),
                      ),
                      IconButton(
                        tooltip: l10n.signOut,
                        icon: const Icon(Icons.logout_rounded),
                        onPressed: () =>
                            ref.read(authRepositoryProvider).signOut(),
                      ),
                    ],
                  ),
                ),
                Expanded(child: body),
              ],
            ),
          ),
          bottomNavigationBar: RingBakFloatingDock(
            selectedIndex: widget.initialIndex == 0 ? _dockIndex : 0,
            onSelect: (index) {
              if (widget.initialIndex != 0) {
                context.go(AppRoutes.studentHome);
              }
              setState(() => _dockIndex = index);
            },
          ),
        ),
        if (_splashVisible) const Positioned.fill(child: RingBakSplash()),
      ],
    );
  }
}

class _PillToggle extends StatelessWidget {
  const _PillToggle({
    required this.labels,
    required this.selected,
    required this.onSelect,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Theme.of(context).colorScheme.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < labels.length; i++)
            GestureDetector(
              onTap: () => onSelect(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color:
                      selected == i ? RingBakColors.orange : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  labels[i],
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    color: selected == i ? Colors.white : null,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StudentHomeBody extends ConsumerStatefulWidget {
  const _StudentHomeBody();

  @override
  ConsumerState<_StudentHomeBody> createState() => _StudentHomeBodyState();
}

class _StudentHomeBodyState extends ConsumerState<_StudentHomeBody> {
  String _direction = RingDirections.dormsToCampus;
  String? _selectedStopId;
  GeoPoint? _userLocation;
  bool _locationLoading = false;
  Timer? _clock;
  Timer? _simTimer;
  LiveFix? _simulatedFix;
  int _nowMs = DateTime.now().millisecondsSinceEpoch;

  @override
  void dispose() {
    _clock?.cancel();
    _simTimer?.cancel();
    super.dispose();
  }

  void _syncClock(bool hasBuses) {
    if (!hasBuses) {
      _clock?.cancel();
      _clock = null;
      return;
    }
    _nowMs = DateTime.now().millisecondsSinceEpoch;
    _clock ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _nowMs = DateTime.now().millisecondsSinceEpoch);
      }
    });
  }

  void _selectStop(CampusStop stop) {
    setState(() => _selectedStopId = stop.id);
    if (_userLocation == null) unawaited(_loadLocation());
  }

  Future<void> _loadLocation() async {
    if (_locationLoading) return;
    setState(() => _locationLoading = true);
    final position = await const UserLocationService().currentPosition();
    if (!mounted) return;
    setState(() {
      _locationLoading = false;
      _userLocation = position ?? _userLocation;
    });
  }

  Future<void> _nearestStop(List<CampusStop> stops) async {
    await _loadLocation();
    final user = _userLocation;
    if (user == null || !mounted) return;
    CampusStop? nearest;
    var best = double.infinity;
    for (final stop in stops) {
      final location = stop.location;
      if (location == null) continue;
      final distance = RingTelemetry.distanceMeters(user, location);
      if (distance < best) {
        best = distance;
        nearest = stop;
      }
    }
    if (nearest != null) _selectStop(nearest);
  }

  /// Local Simulate Run: interpolates a shuttle through the stops.
  /// No Firebase write; purely a preview marker.
  void _simulateRun(List<CampusStop> stops, String direction) {
    final points = [
      for (final stop in stops)
        if (stop.location != null) stop.location!,
    ];
    if (points.length < 2) return;
    _simTimer?.cancel();
    var step = 0;
    const totalSteps = 60;
    _simTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted || step > totalSteps) {
        _simTimer?.cancel();
        return;
      }
      final progress = step / totalSteps * (points.length - 1);
      final index = progress.floor().clamp(0, points.length - 2);
      final point = RingTelemetry.interpolate(
        points[index],
        points[index + 1],
        progress - index,
      );
      setState(() {
        _simulatedFix = LiveFix(
          uniId: AppConstants.defaultUniversityId,
          busId: 'SIM',
          shiftId: 'sim',
          lat: point.lat,
          lng: point.lng,
          speedMps: 24 / 3.6,
          heading: 0,
          accuracyMeters: 5,
          timestamp: DateTime.now().toUtc(),
          source: FixSource.mock,
          direction: direction,
        );
      });
      step++;
    });
  }

  EtaResult? _etaToLastStop(
    LiveFix? fix,
    List<GeoPoint> polyline,
    int staleThresholdSeconds,
  ) {
    if (fix == null || polyline.length < 2) return null;
    final speedMps = RingTelemetry.effectiveSpeedKmh(fix) / 3.6;
    final bus = EtaEngine.snapToRoute(
      GeoPoint(lat: fix.lat, lng: fix.lng),
      polyline,
    );
    return EtaEngine.computeEta(
      fix: fix.copyWith(speedMps: speedMps),
      nowUtc: DateTime.fromMillisecondsSinceEpoch(_nowMs, isUtc: true),
      busProgressMeters: bus.progressMeters,
      targetStopProgressMeters: bus.totalLengthMeters,
      totalRouteMeters: bus.totalLengthMeters,
      previousSmoothedSpeedMps: speedMps,
      staleAfter: Duration(seconds: staleThresholdSeconds),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final uniId = ref.watch(authStateProvider).valueOrNull?.uniId ??
        AppConstants.defaultUniversityId;
    final configAsync = ref.watch(universityConfigProvider(uniId));
    final timetables = ref.watch(timetableListProvider(uniId)).valueOrNull;

    String? noServiceDetail;
    String? fallbackHeadline;
    if (timetables != null) {
      final now = DateTime.now();
      final dayType = TimetableLogic.defaultDayTypeForDate(now);
      final table = TimetableLogic.tableForDay(
        timetables,
        dayType,
        direction: _direction,
      );
      if (table == null) {
        fallbackHeadline = l10n.noServiceHeadline;
        noServiceDetail = dayType == DayType.weekend
            ? l10n.noWeekendServiceTitle
            : l10n.noDeparturesListedTitle;
      } else {
        final next = TimetableLogic.nextService(table, now);
        final origin = table.origin;
        if (next == null) {
          fallbackHeadline = l10n.noServiceHeadline;
          noServiceDetail = l10n.noMoreTripsToday;
        } else {
          fallbackHeadline = switch (next.kind) {
            NextServiceKind.frequencyBlock => next.block == null
                ? l10n.noServiceHeadline
                : '${next.block!.everyMinutes} DK',
            NextServiceKind.frequencyBlockStart =>
              next.block?.start ?? l10n.noServiceHeadline,
            NextServiceKind.exactDeparture => next.time,
          };
          final block = next.block;
          noServiceDetail = switch (next.kind) {
            NextServiceKind.frequencyBlock => block == null
                ? l10n.noMoreTripsToday
                : l10n.frequencyServiceNow(
                    block.start,
                    block.end,
                    block.everyMinutes,
                  ),
            NextServiceKind.frequencyBlockStart => block == null
                ? l10n.noMoreTripsToday
                : l10n.nextFrequencyService(
                    block.start,
                    block.end,
                    block.everyMinutes,
                  ),
            NextServiceKind.exactDeparture =>
              '${l10n.nextScheduledTrip}: ${next.time}'
                  '${origin == null ? '' : ' ($origin)'}',
          };
        }
      }
    }
    final routes = ref.watch(campusRoutesProvider(uniId)).valueOrNull ??
        const <CampusRoute>[];
    final allStops = ref.watch(campusStopsProvider(uniId)).valueOrNull ??
        const <CampusStop>[];
    final buses = ref.watch(activeBusesProvider(uniId)).valueOrNull ??
        const <String, LiveFix>{};
    _syncClock(buses.isNotEmpty);

    return configAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text(err.toString())),
      data: (config) {
        if (config == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final route = RingTelemetry.routeForDirection(routes, _direction);
        final direction = route?.direction ?? _direction;
        final stops = RingTelemetry.stopsForRoute(allStops, route);
        final staleSeconds = route?.staleThresholdSeconds ?? 180;
        final fixes = buses.values.toList()
          ..sort((a, b) => a.busId.compareTo(b.busId));
        final simFix = _simulatedFix;
        final mapFixes = [...fixes, if (simFix != null) simFix];
        final activeFix = RingTelemetry.shuttleForDirection(fixes, direction);
        final selected = stops
            .where((s) => s.id == _selectedStopId && s.location != null)
            .firstOrNull;
        final polyline = [
          for (final stop in stops)
            if (stop.location != null) stop.location!,
        ];
        final language = Localizations.localeOf(context).languageCode;
        final toCampus = direction == RingDirections.dormsToCampus;
        final liveAgeSeconds = activeFix == null
            ? null
            : ((_nowMs - activeFix.timestamp.millisecondsSinceEpoch) / 1000)
                .floor();
        final liveFresh = liveAgeSeconds != null &&
            liveAgeSeconds >= 0 &&
            liveAgeSeconds <= staleSeconds;

        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            RingBakEditorialHero(
              watermark: 'RING 01',
              title: toCampus ? 'Yurttan → Kampüse' : 'Kampüsten → Yurda',
              subtitle: liveFresh
                  ? (language == 'tr' ? 'Canlı telemetri' : 'Live telemetry')
                  : activeFix == null
                      ? l10n.noRingInService
                      : l10n.lastDataSecondsAgo(
                          liveAgeSeconds == null || liveAgeSeconds < 0
                              ? 0
                              : liveAgeSeconds,
                        ),
              badgeCount: '${stops.length}',
              badgeLabel: 'DURAK',
              liveDotColor:
                  liveFresh ? RingBakColors.liveGreen : RingBakColors.orange,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Expanded(
                    child: _DirectionButton(
                      label: 'Kampüse',
                      active: toCampus,
                      onTap: () => setState(() {
                        _direction = RingDirections.dormsToCampus;
                        _selectedStopId = null;
                      }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _DirectionButton(
                      label: 'Yurda',
                      active: !toCampus,
                      onTap: () => setState(() {
                        _direction = RingDirections.campusToDorms;
                        _selectedStopId = null;
                      }),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Container(
                height: 340,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1A0F1419),
                      blurRadius: 24,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CampusMapView(
                          config: config,
                          routes: route == null ? const [] : [route],
                          stops: stops,
                          liveFixes: mapFixes,
                          selectedStop: selected,
                          userLocation: _userLocation,
                          onStopTap: _selectStop,
                        ),
                      ),
                      Positioned(
                        left: 12,
                        top: 12,
                        child: Chip(
                          avatar: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: liveFresh
                                  ? RingBakColors.liveGreen
                                  : RingBakColors.orange,
                            ),
                          ),
                          label: Text(
                            liveFresh
                                ? 'CANLI'
                                : activeFix == null
                                    ? l10n.noRingInService
                                    : l10n.lastDataSecondsAgo(
                                        liveAgeSeconds == null ||
                                                liveAgeSeconds < 0
                                            ? 0
                                            : liveAgeSeconds,
                                      ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 12,
                        right: 12,
                        bottom: 12,
                        child: Row(
                          children: [
                            ActionChip(
                              avatar: const Icon(
                                Icons.play_arrow_rounded,
                                size: 16,
                              ),
                              label: const Text('Simulate Run'),
                              onPressed: () => _simulateRun(stops, direction),
                            ),
                            const SizedBox(width: 8),
                            ActionChip(
                              avatar: const Icon(
                                Icons.near_me_rounded,
                                size: 16,
                              ),
                              label: const Text('En Yakın Durak'),
                              onPressed: () => unawaited(_nearestStop(stops)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (selected != null)
              StopSheet(
                stop: selected,
                directionLabel: toCampus
                    ? l10n.directionDormsToCampus
                    : l10n.directionCampusToDorms,
                fallbackHeadline: fallbackHeadline ?? '--:--',
                status: RingTelemetry.approachingStatus(
                  shuttle: RingTelemetry.shuttleForDirection(
                    mapFixes,
                    direction,
                    stop: selected.location,
                  ),
                  stop: selected.location!,
                  staleThresholdSeconds: staleSeconds,
                  nowMs: _nowMs,
                ),
                walk: _userLocation == null
                    ? null
                    : RingTelemetry.walkToStop(
                        user: _userLocation!,
                        stop: selected.location!,
                      ),
                locationLoading: _locationLoading,
                onGetLocation: () => unawaited(_loadLocation()),
                onClose: () => setState(() => _selectedStopId = null),
              )
            else
              StudentTrackingSheet(
                activeFix: activeFix,
                eta: _etaToLastStop(activeFix, polyline, staleSeconds),
                recommendation: null,
                onTrackRing: () {},
                onOpenTimetable: () => context.go(AppRoutes.studentTimetable),
                onNavigate: () => unawaited(_loadLocation()),
                onOpenAlerts: () {},
                noServiceDetail: noServiceDetail,
              ),
            const SizedBox(height: 6),
            for (final stop in stops)
              _StopRow(
                stop: stop,
                language: language,
                selected: stop.id == _selectedStopId,
                walkMeters: _userLocation == null || stop.location == null
                    ? null
                    : RingTelemetry.distanceMeters(
                        _userLocation!,
                        stop.location!,
                      ).round(),
                etaLabel: _stopEtaLabel(
                  stop,
                  mapFixes,
                  direction,
                  staleSeconds,
                  fallbackHeadline,
                ),
                onTap: () => _selectStop(stop),
              ),
          ],
        );
      },
    );
  }

  String _stopEtaLabel(
    CampusStop stop,
    List<LiveFix> fixes,
    String direction,
    int staleSeconds,
    String? fallbackHeadline,
  ) {
    final location = stop.location;
    if (location == null) return fallbackHeadline ?? '--:--';
    final status = RingTelemetry.approachingStatus(
      shuttle: RingTelemetry.shuttleForDirection(
        fixes,
        direction,
        stop: location,
      ),
      stop: location,
      staleThresholdSeconds: staleSeconds,
      nowMs: _nowMs,
    );
    final eta = status.etaMinutes;
    if (eta == null) return fallbackHeadline ?? '--:--';
    return eta == 0 ? 'Durakta' : '~$eta dk';
  }
}

class _DirectionButton extends StatelessWidget {
  const _DirectionButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: active
              ? RingBakColors.navy
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Theme.of(context).colorScheme.outline),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: active ? Colors.white : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _StopRow extends StatelessWidget {
  const _StopRow({
    required this.stop,
    required this.language,
    required this.selected,
    required this.walkMeters,
    required this.etaLabel,
    required this.onTap,
  });

  final CampusStop stop;
  final String language;
  final bool selected;
  final int? walkMeters;
  final String etaLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final order = stop.order;
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 18),
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Theme.of(context).colorScheme.outline),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? RingBakColors.orange : RingBakColors.navy,
              ),
              child: Center(
                child: Text(
                  '${order ?? '·'}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    stop.localizedName(language),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (walkMeters != null)
                    Text(
                      '$walkMeters m yürüme',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                ],
              ),
            ),
            Text(
              etaLabel,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(color: RingBakColors.orange),
            ),
          ],
        ),
      ),
    );
  }
}
