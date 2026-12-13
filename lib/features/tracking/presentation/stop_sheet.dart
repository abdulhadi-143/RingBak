import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ringbak/core/theme/app_theme.dart';
import 'package:ringbak/features/map/domain/campus_stop.dart';
import 'package:ringbak/features/tracking/domain/ring_telemetry.dart';
import 'package:ringbak/l10n/app_localizations.dart';

/// Stop card shown when a stop marker or list item is tapped: live
/// approaching status plus walking distance and map links.
///
/// There is no `url_launcher` in the app, so the Google / Apple Maps
/// walking links are copied to the clipboard instead of opened.
class StopSheet extends StatelessWidget {
  const StopSheet({
    super.key,
    required this.stop,
    required this.status,
    required this.walk,
    required this.locationLoading,
    required this.onGetLocation,
    required this.onClose,
  });

  final CampusStop stop;
  final ApproachingRingStatus status;
  final WalkToStopInfo? walk;
  final bool locationLoading;
  final VoidCallback onGetLocation;
  final VoidCallback onClose;

  Future<void> _copyLink(BuildContext context, String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).mapsLinkCopied)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final walkInfo = walk;
    final order = stop.order;
    final name = stop.localizedName(
      Localizations.localeOf(context).languageCode,
    );

    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    order == null ? name : '$order. $name',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: onClose,
                ),
              ],
            ),
            Row(
              children: [
                Icon(
                  Icons.directions_bus_rounded,
                  size: 20,
                  color: status.isStale
                      ? theme.colorScheme.onSurfaceVariant
                      : AppTheme.universityOrange,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(status.label, style: theme.textTheme.bodyLarge),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (locationLoading)
              Text(l10n.locationLoading, style: theme.textTheme.bodyMedium)
            else if (walkInfo == null) ...[
              Text(l10n.locationUnavailable, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.tonalIcon(
                  onPressed: onGetLocation,
                  icon: const Icon(Icons.my_location_rounded, size: 18),
                  label: Text(l10n.getMyLocation),
                ),
              ),
            ] else ...[
              Row(
                children: [
                  const Icon(Icons.directions_walk_rounded, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    l10n.walkingSummary(walkInfo.meters, walkInfo.walkMinutes),
                    style: theme.textTheme.bodyLarge,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _copyLink(context, walkInfo.googleMapsUrl),
                    icon: const Icon(Icons.map_rounded, size: 18),
                    label: Text(l10n.copyGoogleMapsLink),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _copyLink(context, walkInfo.appleMapsUrl),
                    icon: const Icon(Icons.map_outlined, size: 18),
                    label: Text(l10n.copyAppleMapsLink),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
