import 'package:flutter/material.dart';
import 'package:ringbak/l10n/app_localizations.dart';
import 'package:ringbak/core/theme/app_theme.dart';
import 'package:ringbak/core/theme/ringbak_theme.dart';
import 'package:ringbak/features/tracking/domain/eta_engine.dart';
import 'package:ringbak/features/tracking/domain/live_fix.dart';
import 'package:ringbak/features/tracking/domain/recommendation_engine.dart';

/// Bottom summary card on the Student Home screen.
class StudentTrackingSheet extends StatelessWidget {
  const StudentTrackingSheet({
    super.key,
    required this.activeFix,
    required this.eta,
    required this.recommendation,
    required this.onTrackRing,
    required this.onOpenTimetable,
    required this.onNavigate,
    required this.onOpenAlerts,
    this.noServiceDetail,
  });

  final LiveFix? activeFix;
  final EtaResult? eta;
  final RecommendationResult? recommendation;
  final VoidCallback onTrackRing;
  final VoidCallback onOpenTimetable;
  final VoidCallback onNavigate;
  final VoidCallback onOpenAlerts;

  /// Timetable-derived line under "no Ring in service" (next departure,
  /// no more today, or no weekend service). Null while the timetable
  /// has not loaded, so no dangling "next trip" label is shown.
  final String? noServiceDetail;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(12),
      child: RingBakGlassCard(
        borderRadius: 28,
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (activeFix == null)
              _NoServiceHeader(
                l10n: l10n,
                theme: theme,
                detail: noServiceDetail,
              )
            else
              _ActiveBusHeader(
                fix: activeFix!,
                eta: eta,
                recommendation: recommendation,
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: onTrackRing,
                  icon: const Icon(Icons.directions_bus_rounded, size: 18),
                  label: Text(l10n.btnTrackRing),
                ),
                FilledButton.tonalIcon(
                  onPressed: onOpenTimetable,
                  icon: const Icon(Icons.schedule_rounded, size: 18),
                  label: Text(l10n.btnTimetable),
                ),
                OutlinedButton.icon(
                  onPressed: onNavigate,
                  icon: const Icon(Icons.near_me_rounded, size: 18),
                  label: Text(l10n.btnNavigate),
                ),
                OutlinedButton.icon(
                  onPressed: onOpenAlerts,
                  icon: const Icon(
                    Icons.notifications_active_rounded,
                    size: 18,
                  ),
                  label: Text(l10n.btnAlerts),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NoServiceHeader extends StatelessWidget {
  const _NoServiceHeader({
    required this.l10n,
    required this.theme,
    required this.detail,
  });

  final AppLocalizations l10n;
  final ThemeData theme;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppTheme.foreground(context).withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            Icons.directions_bus_outlined,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.noRingInService.toUpperCase(),
                style: theme.textTheme.displaySmall,
              ),
              if (detail != null)
                Text(
                  detail!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActiveBusHeader extends StatelessWidget {
  const _ActiveBusHeader({
    required this.fix,
    required this.eta,
    required this.recommendation,
  });

  final LiveFix fix;
  final EtaResult? eta;
  final RecommendationResult? recommendation;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final speedKmh = (fix.speedMps * 3.6).round();
    final isStale = eta?.isStale ?? false;

    final qualityText = switch (eta?.gpsQuality) {
      GpsQuality.good => l10n.gpsQualityGood,
      GpsQuality.weak => l10n.gpsQualityWeak,
      GpsQuality.stale || null => l10n.gpsQualityStale,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              fix.busId,
              style: theme.textTheme.titleLarge?.copyWith(
                color: isStale ? theme.colorScheme.onSurfaceVariant : null,
              ),
            ),
            if (eta != null)
              Text(
                isStale
                    ? l10n.lastDataSecondsAgo(
                        eta!.fixAge.inSeconds < 0 ? 0 : eta!.fixAge.inSeconds,
                      )
                    : l10n.etaMinutes(eta!.etaMinutes),
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: isStale
                      ? theme.colorScheme.onSurfaceVariant
                      : theme.colorScheme.onSurface,
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '${l10n.busSpeed(speedKmh)} • $qualityText',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (recommendation != null) ...[
          const SizedBox(height: 10),
          _RecommendationChip(rec: recommendation!),
        ],
      ],
    );
  }
}

class _RecommendationChip extends StatelessWidget {
  const _RecommendationChip({required this.rec});

  final RecommendationResult rec;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (color, icon, title, body) = switch (rec.type) {
      RecommendationType.wait => (
          AppTheme.foreground(context),
          Icons.hourglass_bottom_rounded,
          l10n.recWaitTitle,
          l10n.recWaitBody(rec.waitMinutes),
        ),
      RecommendationType.walk => (
          AppTheme.foreground(context),
          Icons.directions_walk_rounded,
          l10n.recWalkTitle,
          l10n.recWalkBody,
        ),
      RecommendationType.publicTransport => (
          AppTheme.foreground(context),
          Icons.commute_rounded,
          l10n.recPublicTitle,
          l10n.recPublicBody,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$title — $body',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
