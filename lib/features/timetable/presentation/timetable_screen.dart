import 'package:flutter/material.dart';
import 'package:ringbak/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ringbak/core/constants/app_constants.dart';
import 'package:ringbak/core/di/providers.dart';
import 'package:ringbak/core/theme/app_theme.dart';
import 'package:ringbak/features/timetable/domain/timetable.dart';
import 'package:ringbak/features/timetable/domain/timetable_logic.dart';

/// Timetable screen with Weekday / Weekend / Holiday tabs and offline
/// cache support. A day with no departures in the data (currently the
/// weekend) shows a stated no-service card, not a blank list.
class TimetableScreen extends ConsumerStatefulWidget {
  const TimetableScreen({super.key, this.clockOverride});

  final DateTime? clockOverride;

  @override
  ConsumerState<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends ConsumerState<TimetableScreen> {
  late DayType _selectedDay;

  @override
  void initState() {
    super.initState();
    _selectedDay = TimetableLogic.defaultDayTypeForDate(
      widget.clockOverride ?? DateTime.now(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final uniId = ref.watch(authStateProvider).valueOrNull?.uniId ??
        AppConstants.defaultUniversityId;
    final timetablesAsync = ref.watch(timetableListProvider(uniId));
    final now = widget.clockOverride ?? DateTime.now();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SegmentedButton<DayType>(
            segments: [
              ButtonSegment(
                value: DayType.weekday,
                label: Text(l10n.dayWeekday),
              ),
              ButtonSegment(
                value: DayType.weekend,
                label: Text(l10n.dayWeekend),
              ),
              ButtonSegment(
                value: DayType.holiday,
                label: Text(l10n.dayHoliday),
              ),
            ],
            selected: {_selectedDay},
            onSelectionChanged: (sel) => setState(() => _selectedDay = sel.first),
          ),
        ),
        if (_selectedDay == DayType.holiday)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Card(
              color: AppTheme.warningAmber.withValues(alpha: 0.14),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(
                      Icons.event_busy_rounded,
                      color: AppTheme.warningAmber,
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(l10n.holidayOverrideBanner)),
                  ],
                ),
              ),
            ),
          ),
        Expanded(
          child: timetablesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text(e.toString())),
            data: (tables) {
              // Straight from the data: an empty or absent weekend
              // list is a stated no-service state, never a blank list
              // and never weekday times borrowed for the weekend. If
              // official weekend times are added to the data later,
              // they land in the same list below with no code change.
              final entries = TimetableLogic.tripsForDay(tables, _selectedDay);
              if (entries.isEmpty) {
                return _NoServiceState(dayType: _selectedDay);
              }

              // Only today's own day type gets a "next" highlight;
              // browsing another day must not fake a countdown, and
              // after the last departure today we say so plainly.
              final isToday =
                  _selectedDay == TimetableLogic.defaultDayTypeForDate(now);
              final nextIdx =
                  isToday ? TimetableLogic.findNextTripIndex(entries, now) : null;

              return Column(
                children: [
                  if (isToday && nextIdx == null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              const Icon(Icons.directions_bus_outlined),
                              const SizedBox(width: 10),
                              Expanded(child: Text(l10n.noMoreTripsToday)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: entries.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        final isNext = index == nextIdx;
                        return Card(
                          color: isNext
                              ? AppTheme.universityOrange
                                  .withValues(alpha: 0.12)
                              : null,
                          child: ListTile(
                            leading: Icon(
                              Icons.schedule_rounded,
                              color:
                                  isNext ? AppTheme.universityOrange : null,
                            ),
                            title: Text(entry.departureTime),
                            trailing: Text(
                              switch (entry.status) {
                                TripOverrideStatus.onTime =>
                                  l10n.tripStatusOnTime,
                                TripOverrideStatus.delayed =>
                                  l10n.tripStatusDelayed,
                                TripOverrideStatus.cancelled =>
                                  l10n.tripStatusCancelled,
                              },
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Honest empty state for a day the current timetable lists no
/// departures for (today: the weekend). Wording stays tied to the
/// data ("in the current timetable"), so it stops being shown the
/// moment real times for that day are published.
class _NoServiceState extends StatelessWidget {
  const _NoServiceState({required this.dayType});

  final DayType dayType;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isWeekend = dayType == DayType.weekend;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.directions_bus_outlined,
                  size: 36,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: 12),
                Text(
                  isWeekend
                      ? l10n.noWeekendServiceTitle
                      : l10n.noDeparturesListedTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  isWeekend
                      ? l10n.noWeekendServiceBody
                      : l10n.noDeparturesListedBody,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
