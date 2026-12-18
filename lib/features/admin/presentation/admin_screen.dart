import 'package:flutter/material.dart';
import 'package:ringbak/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import 'package:ringbak/core/constants/app_constants.dart';
import 'package:ringbak/core/di/providers.dart';
import 'package:ringbak/core/theme/app_theme.dart';
import 'package:ringbak/features/admin/presentation/admin_pdf_report.dart';
import 'package:ringbak/features/map/domain/campus_stop.dart';

/// Flutter Web Admin Dashboard (`/admin`) with Live Fleet, Stop Editor,
/// Timetables, Announcements, Maintenance Log, Analytics + PDF export, and Emergency Broadcast.
class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  int _selectedSection = 0;
  final List<String> _maintenanceLog = [];

  Future<void> _confirmEmergencyBroadcast() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.adminEmergencyBroadcast),
        content: Text(l10n.adminEmergencyConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.foreground(context)),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.adminEmergencyBroadcast)),
      );
    }
  }

  Future<void> _exportPdf(List<CampusStop> stops) async {
    final bytes = await AdminPdfReportBuilder.buildReport(
      universityName: AppConstants.defaultUniversityId,
      routeName: 'Çiftlikköy Kampüs Ringi',
      stops: stops,
      generatedAt: DateTime.now().toUtc(),
    );
    await Printing.sharePdf(bytes: bytes, filename: 'ringbak_report.pdf');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stops =
        ref.watch(campusStopsProvider(AppConstants.defaultUniversityId)).valueOrNull ??
            const <CampusStop>[];
    final buses =
        ref.watch(activeBusesProvider(AppConstants.defaultUniversityId)).valueOrNull ??
            const {};

    final destinations = [
      NavigationRailDestination(
        icon: const Icon(Icons.directions_bus_rounded),
        label: Text(l10n.adminLiveFleet),
      ),
      NavigationRailDestination(
        icon: const Icon(Icons.edit_location_alt_rounded),
        label: Text(l10n.adminStopsEditor),
      ),
      NavigationRailDestination(
        icon: const Icon(Icons.schedule_rounded),
        label: Text(l10n.adminTimetables),
      ),
      NavigationRailDestination(
        icon: const Icon(Icons.campaign_rounded),
        label: Text(l10n.adminAnnouncements),
      ),
      NavigationRailDestination(
        icon: const Icon(Icons.build_rounded),
        label: Text(l10n.adminMaintenance),
      ),
      NavigationRailDestination(
        icon: const Icon(Icons.analytics_rounded),
        label: Text(l10n.adminAnalytics),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.adminScreenTitle),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.foreground(context),
                foregroundColor: Theme.of(context).colorScheme.surface,
              ),
              onPressed: _confirmEmergencyBroadcast,
              icon: const Icon(Icons.warning_rounded),
              label: Text(l10n.adminEmergencyBroadcast),
            ),
          ),
          IconButton(
            tooltip: l10n.signOut,
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
          ),
        ],
      ),
      body: Row(
        children: [
          NavigationRail(
            extended: MediaQuery.sizeOf(context).width >= 900,
            selectedIndex: _selectedSection,
            onDestinationSelected: (i) => setState(() => _selectedSection = i),
            destinations: destinations,
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: switch (_selectedSection) {
                0 => _FleetPanel(busesCount: buses.length),
                1 => _StopsEditorPanel(stops: stops),
                5 => _AnalyticsPanel(
                    stopsCount: stops.length,
                    onExportPdf: () => _exportPdf(stops),
                  ),
                4 => _MaintenancePanel(
                    entries: _maintenanceLog,
                    onAdd: (entry) => setState(() => _maintenanceLog.add(entry)),
                  ),
                _ => Card(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(l10n.phasePlaceholderNotice),
                      ),
                    ),
                  ),
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FleetPanel extends StatelessWidget {
  const _FleetPanel({required this.busesCount});
  final int busesCount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.adminLiveFleet, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            Text('Active buses: $busesCount'),
          ],
        ),
      ),
    );
  }
}

class _StopsEditorPanel extends StatelessWidget {
  const _StopsEditorPanel({required this.stops});
  final List<CampusStop> stops;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: stops.length,
        separatorBuilder: (_, __) => const Divider(),
        itemBuilder: (context, index) {
          final s = stops[index];
          final locText = s.location == null
              ? 'TODO(survey)'
              : '${s.location!.lat.toStringAsFixed(5)}, ${s.location!.lng.toStringAsFixed(5)}';
          return ListTile(
            leading: Icon(
              s.isPlaced ? Icons.location_on_rounded : Icons.edit_location_alt_rounded,
              color: s.isPlaced ? AppTheme.foreground(context) : AppTheme.foreground(context),
            ),
            title: Text(s.localizedName(Localizations.localeOf(context).languageCode)),
            subtitle: Text('${s.id} • $locText'),
            trailing: Text(l10n.save),
          );
        },
      ),
    );
  }
}

class _MaintenancePanel extends StatelessWidget {
  const _MaintenancePanel({required this.entries, required this.onAdd});

  final List<String> entries;
  final ValueChanged<String> onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l10n.adminMaintenance, style: Theme.of(context).textTheme.headlineSmall),
                FilledButton.icon(
                  onPressed: () => onAdd('bus_pilot_01 • ${DateTime.now().toIso8601String()}'),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l10n.save),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                children: entries.map((e) => ListTile(title: Text(e))).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnalyticsPanel extends StatelessWidget {
  const _AnalyticsPanel({
    required this.stopsCount,
    required this.onExportPdf,
  });

  final int stopsCount;
  final VoidCallback onExportPdf;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l10n.adminAnalytics, style: Theme.of(context).textTheme.headlineSmall),
                FilledButton.icon(
                  onPressed: onExportPdf,
                  icon: const Icon(Icons.picture_as_pdf_rounded),
                  label: Text(l10n.adminExportPdf),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Configured stop candidates: $stopsCount'),
          ],
        ),
      ),
    );
  }
}
