import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ringbak/core/constants/app_constants.dart';
import 'package:ringbak/core/di/providers.dart';
import 'package:ringbak/core/router/app_router.dart';
import 'package:ringbak/features/map/presentation/campus_map_view.dart';
import 'package:ringbak/features/profile/presentation/profile_screen.dart';
import 'package:ringbak/features/settings/presentation/settings_screen.dart';
import 'package:ringbak/features/timetable/presentation/timetable_screen.dart';
import 'package:ringbak/features/tracking/domain/eta_engine.dart';
import 'package:ringbak/features/tracking/domain/recommendation_engine.dart';
import 'package:ringbak/features/tracking/presentation/bus_sheet.dart';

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
        title: Text(titles[initialIndex]),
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

class _StudentHomeBody extends ConsumerWidget {
  const _StudentHomeBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uniId = ref.watch(authStateProvider).valueOrNull?.uniId ??
        AppConstants.defaultUniversityId;
    final configAsync = ref.watch(universityConfigProvider(uniId));
    final routesAsync = ref.watch(campusRoutesProvider(uniId));
    final stopsAsync = ref.watch(campusStopsProvider(uniId));
    final busesAsync = ref.watch(activeBusesProvider(uniId));

    return configAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text(err.toString())),
      data: (config) {
        if (config == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final buses = busesAsync.valueOrNull ?? const {};
        final activeFix = buses.isNotEmpty ? buses.values.first : null;
        final eta = activeFix == null
            ? null
            : EtaEngine.computeEta(
                fix: activeFix,
                nowUtc: DateTime.now().toUtc(),
                busProgressMeters: 0,
                targetStopProgressMeters: 400,
                totalRouteMeters: 1200,
                previousSmoothedSpeedMps: activeFix.speedMps,
              );
        final rec = eta == null
            ? null
            : RecommendationEngine.evaluate(
                ringEtaMinutes: eta.etaMinutes,
                ringRideMinutes: 5,
                walkingMinutes: 9,
                publicTransportEnabled: config.isFeatureEnabled(
                  'publicTransportComparison',
                ),
              );

        return Column(
          children: [
            Expanded(
              child: CampusMapView(
                config: config,
                routes: routesAsync.valueOrNull ?? const [],
                stops: stopsAsync.valueOrNull ?? const [],
              ),
            ),
            StudentTrackingSheet(
              activeFix: activeFix,
              eta: eta,
              recommendation: rec,
              onTrackRing: () {},
              onOpenTimetable: () => context.go(AppRoutes.studentTimetable),
              onNavigate: () {},
              onOpenAlerts: () {},
            ),
          ],
        );
      },
    );
  }
}
