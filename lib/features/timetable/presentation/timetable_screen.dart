import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ringbak/core/constants/app_constants.dart';
import 'package:ringbak/core/di/providers.dart';
import 'package:ringbak/core/theme/app_theme.dart';
import 'package:ringbak/features/timetable/domain/timetable.dart';
import 'package:ringbak/features/timetable/domain/timetable_logic.dart';

/// Timetable screen with Weekday / Weekend / Holiday tabs and offline cache support.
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
              final matching =
                  tables.where((t) => t.dayType == _selectedDay).toList();
              if (matching.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          l10n.noTimetableYet,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                );
              }

              final entries = matching.first.departureTimes
                  .map((t) => TripEntry(departureTime: t))
                  .toList();
              final nextIdx = TimetableLogic.findNextTripIndex(entries, now);

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: entries.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final entry = entries[index];
                  final isNext = index == nextIdx;
                  return Card(
                    color: isNext
                        ? AppTheme.universityOrange.withValues(alpha: 0.12)
                        : null,
                    child: ListTile(
                      leading: Icon(
                        Icons.schedule_rounded,
                        color: isNext ? AppTheme.universityOrange : null,
                      ),
                      title: Text(entry.departureTime),
                      trailing: Text(
                        switch (entry.status) {
                          TripOverrideStatus.onTime => l10n.tripStatusOnTime,
                          TripOverrideStatus.delayed => l10n.tripStatusDelayed,
                          TripOverrideStatus.cancelled =>
                            l10n.tripStatusCancelled,
                        },
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
