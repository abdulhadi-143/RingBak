import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ringbak/features/tracking/presentation/bus_sheet.dart';
import 'package:ringbak/l10n/app_localizations.dart';

void main() {
  Future<void> pumpSheet(WidgetTester tester, {String? detail}) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: StudentTrackingSheet(
            activeFix: null,
            eta: null,
            recommendation: null,
            onTrackRing: () {},
            onOpenTimetable: () {},
            onNavigate: () {},
            onOpenAlerts: () {},
            noServiceDetail: detail,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('no-service header shows the timetable-derived detail',
      (tester) async {
    await pumpSheet(
      tester,
      detail: 'No weekend service in the current timetable',
    );

    // v3 editorial headline is uppercased in the sheet.
    expect(find.text('NO RING IN SERVICE'), findsOneWidget);
    expect(
      find.text('No weekend service in the current timetable'),
      findsOneWidget,
    );
    expect(find.text('Next scheduled trip'), findsNothing);
  });

  testWidgets('without timetable data there is no dangling next-trip label',
      (tester) async {
    await pumpSheet(tester);

    expect(find.text('NO RING IN SERVICE'), findsOneWidget);
    expect(find.text('Next scheduled trip'), findsNothing);
  });
}
