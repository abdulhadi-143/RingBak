import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ringbak/core/di/providers.dart';
import 'package:ringbak/features/auth/domain/app_user.dart';
import 'package:ringbak/features/timetable/domain/timetable.dart';
import 'package:ringbak/features/timetable/presentation/timetable_screen.dart';
import 'package:ringbak/l10n/app_localizations.dart';

void main() {
  const weekday = Timetable(
    id: 'mersin_weekday',
    routeId: 'mersin',
    dayType: DayType.weekday,
    departureTimes: ['07:30', '17:30'],
  );

  // 2026-12-12 is a Saturday, so the screen opens on the weekend tab.
  final saturdayMorning = DateTime(2026, 12, 12, 10);

  Future<void> pumpScreen(
    WidgetTester tester, {
    required List<Timetable> tables,
    required DateTime clock,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider
              .overrideWith((ref) => Stream<AppUser?>.value(null)),
          timetableListProvider
              .overrideWith((ref, id) => Stream.value(tables)),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: TimetableScreen(clockOverride: clock)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
      'weekend with no table at all states no service, '
      'without borrowing weekday times', (tester) async {
    // What the parser produces from the current seed: `weekend: []`
    // is dropped, leaving only the weekday table.
    await pumpScreen(tester, tables: const [weekday], clock: saturdayMorning);

    expect(
      find.text('No weekend service in the current timetable'),
      findsOneWidget,
    );
    expect(find.text('07:30'), findsNothing);
    expect(find.text('17:30'), findsNothing);
  });

  testWidgets('weekend table present but empty states no service too',
      (tester) async {
    await pumpScreen(
      tester,
      tables: const [
        weekday,
        Timetable(
          id: 'mersin_weekend',
          routeId: 'mersin',
          dayType: DayType.weekend,
          departureTimes: [],
        ),
      ],
      clock: saturdayMorning,
    );

    expect(
      find.text('No weekend service in the current timetable'),
      findsOneWidget,
    );
  });

  testWidgets('weekend times, once in the data, are listed as-is',
      (tester) async {
    await pumpScreen(
      tester,
      tables: const [
        weekday,
        Timetable(
          id: 'mersin_weekend',
          routeId: 'mersin',
          dayType: DayType.weekend,
          departureTimes: ['09:00', '11:00'],
        ),
      ],
      clock: saturdayMorning,
    );

    expect(find.text('09:00'), findsOneWidget);
    expect(find.text('11:00'), findsOneWidget);
    expect(
      find.text('No weekend service in the current timetable'),
      findsNothing,
    );
    expect(
      find.text('No more departures today in the current timetable.'),
      findsNothing,
    );
  });

  testWidgets('after the last departure today it says so, no fake next trip',
      (tester) async {
    await pumpScreen(
      tester,
      tables: const [
        Timetable(
          id: 'mersin_weekend',
          routeId: 'mersin',
          dayType: DayType.weekend,
          departureTimes: ['09:00'],
        ),
      ],
      clock: DateTime(2026, 12, 12, 18),
    );

    expect(find.text('09:00'), findsOneWidget);
    expect(
      find.text('No more departures today in the current timetable.'),
      findsOneWidget,
    );
  });

  testWidgets('directional weekday shows peak blocks and one direction '
      'at a time', (tester) async {
    const blocks = [
      FrequencyBlock(start: '07:45', end: '10:00', everyMinutes: 5),
      FrequencyBlock(start: '16:15', end: '17:00', everyMinutes: 5),
    ];
    await pumpScreen(
      tester,
      tables: const [
        Timetable(
          id: 'mersin_weekday_dorms',
          routeId: 'mersin',
          dayType: DayType.weekday,
          departureTimes: ['10:30'],
          direction: 'dorms_to_campus',
          origin: 'Yurtlar Bölgesi',
          frequencyBlocks: blocks,
        ),
        Timetable(
          id: 'mersin_weekday_campus',
          routeId: 'mersin',
          dayType: DayType.weekday,
          departureTimes: ['10:15'],
          direction: 'campus_to_dorms',
          origin: 'Kampüs Girişi',
          frequencyBlocks: blocks,
        ),
      ],
      clock: DateTime(2026, 12, 14, 10, 1), // a Monday
    );

    expect(find.text('07:45–10:00 · Every 5 minutes'), findsOneWidget);
    expect(find.text('16:15–17:00 · Every 5 minutes'), findsOneWidget);
    expect(find.text('Departures from Yurtlar Bölgesi'), findsOneWidget);
    expect(find.text('10:30'), findsOneWidget);
    expect(find.text('10:15'), findsNothing);

    await tester.tap(find.text('Campus → Dorms'));
    await tester.pumpAndSettle();

    expect(find.text('Departures from Kampüs Girişi'), findsOneWidget);
    expect(find.text('10:15'), findsOneWidget);
    expect(find.text('10:30'), findsNothing);
  });
}
