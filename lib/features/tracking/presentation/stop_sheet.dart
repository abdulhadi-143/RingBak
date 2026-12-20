import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ringbak/core/theme/app_theme.dart';
import 'package:ringbak/core/theme/ringbak_theme.dart';
import 'package:ringbak/features/map/domain/campus_stop.dart';
import 'package:ringbak/features/tracking/domain/ring_telemetry.dart';
import 'package:ringbak/l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [url] outside the app; returns whether anything handled it.
/// Injectable so widget tests never touch a real platform channel.
typedef ExternalUrlLauncher = Future<bool> Function(Uri url);

Future<bool> _launchExternal(Uri url) {
  return launchUrl(url, mode: LaunchMode.externalApplication);
}

/// Editorial stop sheet (top plane): tiny tracked kicker, one huge
/// ETA readout, tiny walking metadata, signal Yol Tarifi actions.
///
/// Headline logic: live ETA ("4 DK") or DURAKTA when a shuttle is
/// heading this way; otherwise [fallbackHeadline] — the next
/// scheduled departure time, a peak-frequency readout, or a stated
/// no-service headline supplied by the shell from timetable data.
/// Never a dead waiting state.
///
/// The Google / Apple Maps buttons open walking directions in the
/// external maps app (saddr/daddr for Apple, origin/destination for
/// Google). If nothing can open the link it is copied instead, and
/// the share/open fallback copies the Apple link for iPhone users
/// to paste into the system share sheet or Maps. No `canLaunchUrl`
/// pre-check: it needs per-scheme Android `<queries>` / iOS
/// `LSApplicationQueriesSchemes` entries and can say no for https
/// links that would in fact open.
class StopSheet extends StatelessWidget {
  const StopSheet({
    super.key,
    required this.stop,
    required this.status,
    required this.walk,
    required this.locationLoading,
    required this.onGetLocation,
    required this.onClose,
    this.directionLabel,
    this.fallbackHeadline,
    this.launchExternalUrl = _launchExternal,
  });

  final CampusStop stop;
  final ApproachingRingStatus status;
  final WalkToStopInfo? walk;
  final bool locationLoading;
  final VoidCallback onGetLocation;
  final VoidCallback onClose;

  /// Active direction, e.g. "KAMPÜSTEN → YURDA" (tiny kicker).
  final String? directionLabel;

  /// Next scheduled service headline when no shuttle is heading
  /// this way (opposite direction / none live), e.g. "16:15".
  final String? fallbackHeadline;
  final ExternalUrlLauncher launchExternalUrl;

  Future<void> _openMaps(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    var opened = false;
    if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
      try {
        opened = await launchExternalUrl(uri);
      } on Object {
        // PlatformException / MissingPluginException (no handler, no
        // plugin on this platform): fall through to the copy below.
        opened = false;
      }
    }
    if (opened) return;
    await Clipboard.setData(ClipboardData(text: url));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).mapsOpenFailedLinkCopied),
      ),
    );
  }

  Future<void> _shareDirections(BuildContext context, String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).directionsLinkCopied),
      ),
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
    final eta = status.etaMinutes;
    final headline = eta == null
        ? (fallbackHeadline ?? l10n.noServiceHeadline)
        : eta == 0
            ? l10n.atStopHeadline
            : '$eta DK';
    final kickerParts = <String>[
      if (order != null) l10n.stopKicker(order.toString().padLeft(2, '0')),
      if (directionLabel != null) directionLabel!.toUpperCase(),
      if (status.isStale)
        l10n.lastDataSecondsAgo(status.ageSeconds).toUpperCase(),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: RingBakGlassCard(
        borderRadius: 28,
        padding: const EdgeInsets.fromLTRB(18, 12, 10, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    kickerParts.join(' · '),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Material(
                  color: theme.colorScheme.surfaceContainerHighest,
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip:
                        MaterialLocalizations.of(context).closeButtonTooltip,
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: onClose,
                  ),
                ),
              ],
            ),
            Text(
              headline,
              style: theme.textTheme.displayMedium?.copyWith(
                color: status.isStale
                    ? theme.colorScheme.onSurfaceVariant
                    : theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: RingBakColors.liveGreen.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: RingBakColors.liveGreen,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Flexible(child: Text(status.label)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(name.toUpperCase(), style: theme.textTheme.titleLarge),
            const SizedBox(height: 6),
            if (locationLoading)
              Text(
                l10n.locationLoading.toUpperCase(),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            else if (walkInfo == null) ...[
              Text(
                l10n.locationUnavailable,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: onGetLocation,
                  icon: const Icon(Icons.my_location_rounded, size: 16),
                  label: Text(l10n.getMyLocation.toUpperCase()),
                ),
              ),
            ] else ...[
              Text(
                l10n.walkingKicker(walkInfo.meters, walkInfo.walkMinutes),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.brandOf(context),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () =>
                          _openMaps(context, walkInfo.appleMapsUrl),
                      child: Text(l10n.openAppleMaps),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.brandOf(context),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () =>
                          _openMaps(context, walkInfo.googleMapsUrl),
                      child: Text(l10n.openGoogleMaps),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () =>
                    _shareDirections(context, walkInfo.appleMapsUrl),
                icon: const Icon(Icons.ios_share_rounded, size: 16),
                label: Text(l10n.shareDirections),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
