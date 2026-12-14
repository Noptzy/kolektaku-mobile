import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/notifications/notification_prefs.dart';
import 'package:kolektaku/features/settings/background_section.dart';
import 'package:kolektaku/platform/background_checks.dart';
import 'package:kolektaku/platform/background_prefs.dart';

import '../../support/fake_scheduler.dart';
import '../../support/screen_harness.dart';

late MemoryPrefsStore prefs;
late FakeScheduler scheduler;

Future<ScreenHarness> open(WidgetTester tester) async {
  prefs = MemoryPrefsStore();
  NotificationPrefs.store = prefs;
  scheduler = FakeScheduler();
  checksScheduler = scheduler;
  addTearDown(() {
    NotificationPrefs.store = const CorePrefsStore();
    checksScheduler = const WorkmanagerScheduler();
  });
  final harness = ScreenHarness();
  await harness.pump(
    tester,
    const SingleChildScrollView(child: BackgroundSection()),
    size: const Size(390, 1000),
  );
  return harness;
}

void main() {
  test('the summary names the interval and the network', () {
    expect(
      backgroundSummary(hours: 3, cellular: false),
      'Tiap 3 jam · Wi-Fi saja',
    );
    expect(backgroundSummary(hours: 0, cellular: true), 'Mati');
  });

  testWidgets('picking an interval saves it and reschedules', (tester) async {
    await open(tester);
    await tester.tap(find.text('6 jam'));
    await tester.pumpAndSettle();
    expect(prefs.values[backgroundHoursKey], '6');
    expect(scheduler.scheduled.last, (6, false));
  });

  testWidgets('mobile data needs a confirmation before it is allowed', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Izinkan data seluler'));
    await tester.pumpAndSettle();
    expect(find.text('Pakai data seluler?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-ok')));
    await tester.pumpAndSettle();
    expect(prefs.values[cellularKey], '1');
    expect(scheduler.scheduled.last.$2, isTrue);
  });

  testWidgets('declining keeps the schedule on Wi-Fi only', (tester) async {
    await open(tester);
    await tester.tap(find.text('Izinkan data seluler'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-cancel')));
    await tester.pumpAndSettle();
    expect(prefs.values[cellularKey], isNull);
    expect(scheduler.scheduled, isEmpty);
  });

  testWidgets('turning preparing off is saved', (tester) async {
    await open(tester);
    await tester.tap(find.text('Siapkan data di latar'));
    await tester.pumpAndSettle();
    expect(prefs.values[prepareKey], '0');
  });

  testWidgets('offline mode is switched on from here and reaches the core', (
    tester,
  ) async {
    final harness = await open(tester);
    expect(find.text('Mode offline'), findsOneWidget);
    await tester.tap(find.byKey(const Key('offline-mode')));
    await tester.pumpAndSettle();
    expect(harness.network.switched, [true]);
  });
}
