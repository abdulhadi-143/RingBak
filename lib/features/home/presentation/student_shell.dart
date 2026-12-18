import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ringbak/core/constants/app_constants.dart';
import 'package:ringbak/core/di/providers.dart';
import 'package:ringbak/core/router/app_router.dart';
import 'package:ringbak/core/theme/app_theme.dart';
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

/// Navigation shell for the Student role (Home, Timetable, Profile, Settings).
class StudentShell extends ConsumerWidget {
  const StudentShell({super.key, required this.initialIndex});

  final int initialIndex;

  static const List<String> _routes = [
    AppRoutes.studentHome,
    AppRoutes.studentTimetable,
    AppRoutes.studentProfile,
    AppRoutes.studentSettings,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final titles = [
      l10n.navHome,
      l10n.navTimetable,
      l10n.navProfile,
      l10n.navSettings,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[initialIndex].toUpperCase()),
        actions: [
          IconButton(
            tooltip: l10n.signOut,
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
          ),
        ],
      ),
      body: switch (initialIndex) {
        0 => const _StudentHomeBody(),
        1 => const TimetableScreen(),
        2 => const ProfileScreen(),
        _ => const SettingsScreen(),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: initialIndex,
        onDestinationSelected: (index) => context.go(_routes[index]),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.map_rounded),
            label: l10n.navHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.schedule_rounded),
            label: l10n.navTimetable,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_rounded),
            label: l10n.navProfile,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_rounded),
            label: l10n.navSettings,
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
  int _nowMs = DateTime.now().millisecondsSinceEpoch;

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  /// One-second tick only while a shuttle is known, so the stale
  /// label keeps counting after the last live update arrives.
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

    // Home countdown line, straight from today's timetable data in
    // the selected direction: a peak frequency block, the next exact
    // departure, "no more today", or the weekend no-service state.
    // Null until the timetable loads; weekday times are never
    // presented as a weekend countdown, and dateless exam-period
    // service is never promised here.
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
              NextServiceKind.exactDeparture => next.time ?? '--:--',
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
        final activeFix = RingTelemetry.shuttleForDirection(fixes, direction);
        final selected = stops
            .where((s) => s.id == _selectedStopId && s.location != null)
            .firstOrNull;
        final polyline = [
          for (final stop in stops)
            if (stop.location != null) stop.location!,
        ];
        final language = Localizations.localeOf(context).languageCode;

        final theme = Theme.of(context);
        const backWord = 'RING 01';
        final liveAgeSeconds = activeFix == null
            ? null
            : ((_nowMs - activeFix.timestamp.millisecondsSinceEpoch) / 1000)
                .floor();
        final liveFresh = liveAgeSeconds != null &&
            liveAgeSeconds >= 0 &&
            liveAgeSeconds <= staleSeconds;

        // THREE PLANES: oversized back type, inset map canvas,
        // floating pill controls + overlapping bottom sheet.
        return Column(
          children: [
            Expanded(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    top: -8,
                    left: 6,
                    right: 0,
                    child: Text(
                      backWord,
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 96,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -5,
                        height: 0.9,
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.10),
                      ),
                    ),
                  ),
                  const Positioned(
                    top: 4,
                    right: 12,
                    child: Text(
                      '11 DURAK · ÇİFTLİKKÖY',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 62,
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: CampusMapView(
                      config: config,
                      routes: route == null ? const [] : [route],
                      stops: stops,
                      liveFixes: fixes,
                      selectedStop: selected,
                      userLocation: _userLocation,
                      onStopTap: _selectStop,
                    ),
                  ),
                  if (routes.length > 1)
                    Positioned(
                      top: 42,
                      left: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          border:
                              Border.all(color: theme.colorScheme.outline),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: SegmentedButton<String>(
                          showSelectedIcon: false,
                          segments: [
                            for (final item in routes)
                              ButtonSegment(
                                value: item.direction,
                                label: Text(
                                  item
                                      .localizedName(language)
                                      .toUpperCase(),
                                ),
                              ),
                          ],
                          selected: {direction},
                          onSelectionChanged: (selection) {
                            setState(() {
                              _direction = selection.first;
                              _selectedStopId = null;
                            });
                          },
                        ),
                      ),
                    ),
                  Positioned(
                    top: 104,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        border: Border.all(color: theme.colorScheme.outline),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              // Signal only while telemetry is fresh.
                              color: liveFresh
                                  ? AppTheme.signal
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            (liveFresh
                                    ? (language == 'tr' ? 'CANLI' : 'LIVE')
                                    : activeFix == null
                                        ? l10n.noRingInService
                                        : l10n.lastDataSecondsAgo(
                                            liveAgeSeconds! < 0
                                                ? 0
                                                : liveAgeSeconds,
                                          ))
                                .toUpperCase(),
                            style: theme.textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (stops.isNotEmpty)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 10,
                      child: SizedBox(
                        height: 40,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          itemCount: stops.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final stop = stops[index];
                            final order = stop.order;
                            final name = stop.localizedName(language);
                            return Center(
                              child: ChoiceChip(
                                label: Text(
                                  (order == null ? name : '$order. $name')
                                      .toUpperCase(),
                                ),
                                selected: stop.id == _selectedStopId,
                                onSelected: (_) => _selectStop(stop),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // Top plane: sheet overlaps the map's bottom edge.
            Transform.translate(
              offset: const Offset(0, -14),
              child: selected != null
                  ? StopSheet(
                      stop: selected,
                      directionLabel: direction ==
                              RingDirections.dormsToCampus
                          ? l10n.directionDormsToCampus
                          : l10n.directionCampusToDorms,
                      fallbackHeadline: fallbackHeadline ?? '--:--',
                      status: RingTelemetry.approachingStatus(
                        shuttle: RingTelemetry.shuttleForDirection(
                          fixes,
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
                  : StudentTrackingSheet(
                      activeFix: activeFix,
                      eta: _etaToLastStop(activeFix, polyline, staleSeconds),
                      recommendation: null,
                      onTrackRing: () {},
                      onOpenTimetable: () =>
                          context.go(AppRoutes.studentTimetable),
                      onNavigate: () => unawaited(_loadLocation()),
                      onOpenAlerts: () {},
                      noServiceDetail: noServiceDetail,
                    ),
            ),
          ],
        );
      },
    );
  }
}
