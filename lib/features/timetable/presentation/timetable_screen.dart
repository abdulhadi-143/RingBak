import 'package:flutter/material.dart';
import 'package:ringbak/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ringbak/core/constants/app_constants.dart';
import 'package:ringbak/core/di/providers.dart';
import 'package:ringbak/core/theme/app_theme.dart';
import 'package:ringbak/features/map/domain/campus_route.dart';
import 'package:ringbak/features/timetable/domain/timetable.dart';
import 'package:ringbak/features/timetable/domain/timetable_logic.dart';

/// Timetable screen with Weekday / Weekend / Holiday tabs, a direction
/// toggle when the day's data is directional, and peak frequency blocks
/// shown as blocks, never as invented departures. A day with no service
/// in the data (currently the weekend) shows a stated no-service card,
/// not a blank list.
class TimetableScreen extends ConsumerStatefulWidget {
  const TimetableScreen({super.key, this.clockOverride});

  final DateTime? clockOverride;

  @override
  ConsumerState<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends ConsumerState<TimetableScreen> {
  late DayType _selectedDay;
  String _direction = RingDirections.dormsToCampus;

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
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(
            l10n.navTimetable.toUpperCase(),
            style: Theme.of(context).textTheme.displaySmall,
          ),
        ),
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
              color: AppTheme.foreground(context).withValues(alpha: 0.14),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(
                      Icons.event_busy_rounded,
                      color: AppTheme.foreground(context),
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
              // Straight from the data: an empty or absent weekend is
              // a stated no-service state, never a blank list and
              // never weekday times borrowed for the weekend. A
              // generic table needs no direction toggle; directional
              // data is shown one direction at a time.
              final hasDirectional = tables.any(
                (t) =>
                    t.dayType == _selectedDay &&
                    t.isDirectional &&
                    t.hasService,
              );
              final table = TimetableLogic.tableForDay(
                tables,
                _selectedDay,
                direction: _direction,
              );
              return Column(
                children: [
                  if (hasDirectional)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: SegmentedButton<String>(
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(
                            value: RingDirections.dormsToCampus,
                            label: Text(l10n.directionDormsToCampus),
                          ),
                          ButtonSegment(
                            value: RingDirections.campusToDorms,
                            label: Text(l10n.directionCampusToDorms),
                          ),
                        ],
                        selected: {_direction},
                        onSelectionChanged: (sel) =>
                            setState(() => _direction = sel.first),
                      ),
                    ),
                  Expanded(
                    child: table == null
                        ? _NoServiceState(dayType: _selectedDay)
                        : _TimetableDay(
                            table: table,
                            // Only today's own day type gets a "next"
                            // highlight; browsing another day must not
                            // fake a countdown.
                            isToday: _selectedDay ==
                                TimetableLogic.defaultDayTypeForDate(now),
                            now: now,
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

/// One direction's day: peak frequency blocks first, then the exact
/// departures the data lists, with the next service highlighted today.
class _TimetableDay extends StatelessWidget {
  const _TimetableDay({
    required this.table,
    required this.isToday,
    required this.now,
  });

  final Timetable table;
  final bool isToday;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final entries = TimetableLogic.tripsForDay(
      [table],
      table.dayType,
      direction: table.direction,
    );
    final next = isToday ? TimetableLogic.nextService(table, now) : null;
    final origin = table.origin;

    Card card({required bool isNext, required Widget child}) {
      return Card(
        color: isNext
            ? AppTheme.foreground(context).withValues(alpha: 0.08)
            : null,
        child: child,
      );
    }

    Widget sectionTitle(String text) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
        child: Text(text, style: theme.textTheme.titleSmall),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (isToday && next == null) ...[
          Card(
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
          const SizedBox(height: 8),
        ],
        if (origin != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
            child: Text(
              l10n.departuresFrom(origin),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        if (table.frequencyBlocks.isNotEmpty) ...[
          sectionTitle(l10n.frequencyBlocksTitle),
          for (final block in table.frequencyBlocks) ...[
            card(
              isNext: next?.block == block,
              child: ListTile(
                leading: Icon(
                  Icons.bolt_rounded,
                  color: next?.block == block
                      ? AppTheme.foreground(context)
                      : null,
                ),
                title: Text(
                  l10n.frequencyBlockSummary(
                    block.start,
                    block.end,
                    block.everyMinutes,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
        if (entries.isNotEmpty) ...[
          sectionTitle(l10n.exactDeparturesTitle),
          for (final entry in entries) ...[
            card(
              isNext: next?.kind == NextServiceKind.exactDeparture &&
                  next?.time == entry.departureTime,
              child: ListTile(
                leading: Icon(
                  Icons.schedule_rounded,
                  color: next?.kind == NextServiceKind.exactDeparture &&
                          next?.time == entry.departureTime
                      ? AppTheme.foreground(context)
                      : null,
                ),
                title: Text(entry.departureTime),
                trailing: Text(
                  switch (entry.status) {
                    TripOverrideStatus.onTime => l10n.tripStatusOnTime,
                    TripOverrideStatus.delayed => l10n.tripStatusDelayed,
                    TripOverrideStatus.cancelled => l10n.tripStatusCancelled,
                  },
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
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
