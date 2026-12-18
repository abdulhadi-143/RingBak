import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ringbak/features/map/domain/campus_stop.dart';
import 'package:ringbak/features/tracking/domain/ring_telemetry.dart';
import 'package:ringbak/features/tracking/presentation/stop_sheet.dart';
import 'package:ringbak/l10n/app_localizations.dart';

void main() {
  const googleUrl = 'https://www.google.com/maps/dir/?api=1'
      '&origin=36.78,34.52&destination=36.79,34.53&travelmode=walking';
  const appleUrl = 'https://maps.apple.com/?saddr=36.78,34.52'
      '&daddr=36.79,34.53&dirflg=w';

  const stop = CampusStop(
    id: 'stop_rektorluk',
    names: {'tr': 'Rektörlük', 'en': 'Rectorate'},
    routeIds: ['mersin_dormsToCampus'],
    type: StopType.stop,
    order: 3,
  );
  const status = ApproachingRingStatus(
    state: ApproachingRingState.idle,
    label: 'Sonraki sefer',
    meters: null,
    etaMinutes: null,
    ringRadiusMeters: 60,
    isStale: false,
    ageSeconds: 0,
  );
  const walk = WalkToStopInfo(
    meters: 420,
    walkMinutes: 5,
    googleMapsUrl: googleUrl,
    appleMapsUrl: appleUrl,
  );

  /// Records clipboard writes instead of touching a real platform.
  List<MethodCall> capturePlatformCalls(WidgetTester tester) {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        calls.add(call);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    return calls;
  }

  Future<void> pumpSheet(
    WidgetTester tester, {
    required ExternalUrlLauncher launcher,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: StopSheet(
            stop: stop,
            status: status,
            walk: walk,
            locationLoading: false,
            onGetLocation: () {},
            onClose: () {},
            launchExternalUrl: launcher,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Google Maps button opens walking directions externally',
      (tester) async {
    final platformCalls = capturePlatformCalls(tester);
    final launched = <Uri>[];
    await pumpSheet(
      tester,
      launcher: (url) async {
        launched.add(url);
        return true;
      },
    );

    await tester.tap(find.text('Directions · Google Maps'));
    await tester.pumpAndSettle();

    expect(launched, [Uri.parse(googleUrl)]);
    expect(launched.single.queryParameters['travelmode'], 'walking');
    // Opened fine: nothing copied, no failure message.
    expect(
      platformCalls.where((c) => c.method == 'Clipboard.setData'),
      isEmpty,
    );
    expect(find.textContaining('walking link copied'), findsNothing);
  });

  testWidgets('Apple Maps button opens walking directions externally',
      (tester) async {
    capturePlatformCalls(tester);
    final launched = <Uri>[];
    await pumpSheet(
      tester,
      launcher: (url) async {
        launched.add(url);
        return true;
      },
    );

    await tester.tap(find.text('Directions · Apple Maps'));
    await tester.pumpAndSettle();

    expect(launched, [Uri.parse(appleUrl)]);
    expect(launched.single.queryParameters['dirflg'], 'w');
  });

  testWidgets('when nothing can open the link, the link is copied instead',
      (tester) async {
    final platformCalls = capturePlatformCalls(tester);
    await pumpSheet(tester, launcher: (url) async => false);

    await tester.tap(find.text('Directions · Google Maps'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final copies =
        platformCalls.where((c) => c.method == 'Clipboard.setData').toList();
    expect(copies, hasLength(1));
    expect(
      (copies.single.arguments as Map<dynamic, dynamic>)['text'],
      googleUrl,
    );
    expect(
      find.text('Could not open Maps - walking link copied'),
      findsOneWidget,
    );
  });

  testWidgets('a launcher that throws also falls back to copying',
      (tester) async {
    final platformCalls = capturePlatformCalls(tester);
    await pumpSheet(
      tester,
      launcher: (url) async =>
          throw PlatformException(code: 'ACTIVITY_NOT_FOUND'),
    );

    await tester.tap(find.text('Directions · Apple Maps'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final copies =
        platformCalls.where((c) => c.method == 'Clipboard.setData').toList();
    expect(copies, hasLength(1));
    expect(
      (copies.single.arguments as Map<dynamic, dynamic>)['text'],
      appleUrl,
    );
    expect(
      find.text('Could not open Maps - walking link copied'),
      findsOneWidget,
    );
  });
}
