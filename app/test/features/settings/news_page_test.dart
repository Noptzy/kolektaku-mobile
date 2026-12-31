import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/connectivity_providers.dart';
import 'package:kolektaku/features/notifications/notification_prefs.dart';
import 'package:kolektaku/features/settings/news_prefs.dart';
import 'package:kolektaku/features/settings/setting_id.dart';
import 'package:kolektaku/platform/background_checks.dart';
import 'package:kolektaku/platform/background_prefs.dart';
import 'package:kolektaku/src/rust/dto/follow.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../../support/fake_notifier.dart';
import '../../support/fake_scheduler.dart';
import 'settings_support.dart';

late MemoryPrefsStore prefs;
late FakeScheduler scheduler;
late FakeNotifier device;

class _Offline extends OfflineMode {
  @override
  bool build() => true;
}

Future<void> open(
  WidgetTester tester, {
  FakeNotifier? notifier,
  List<UpdateEventDto> events = const [],
  bool failing = false,
  bool offline = false,
  Map<String, String> stored = const {},
}) async {
  prefs = MemoryPrefsStore()..values.addAll(stored);
  NotificationPrefs.store = prefs;
  scheduler = FakeScheduler();
  checksScheduler = scheduler;
  device = notifier ?? FakeNotifier();
  addTearDown(() {
    NotificationPrefs.store = const CorePrefsStore();
    checksScheduler = const WorkmanagerScheduler();
  });
  await openPage(
    tester,
    'notifikasi',
    extra: [
      deviceNotifierProvider.overrideWithValue(device),
      followCheckProvider.overrideWithValue(
        () async => failing ? throw StateError('offline') : events,
      ),
      if (offline) offlineModeProvider.overrideWith(_Offline.new),
    ],
  );
}

Future<void> answer(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

void main() {
  test('the summary names the interval and the network', () {
    expect(
      newsSummary(const NewsPrefs(hours: 3), offline: false),
      'Setiap 3 jam · Wi-Fi saja',
    );
    expect(
      newsSummary(const NewsPrefs(hours: 6, cellular: true), offline: false),
      'Setiap 6 jam · Wi-Fi dan seluler',
    );
    expect(newsSummary(const NewsPrefs(hours: 0), offline: false), 'Mati');
    expect(newsSummary(const NewsPrefs(), offline: true), 'Mati');
  });

  testWidgets('picking an interval saves it and reschedules', (tester) async {
    await open(tester);
    await openRow(tester, SettingId.hours);
    await answer(tester, 'option-Setiap 6 jam');
    expect(prefs.values[backgroundHoursKey], '6');
    expect(scheduler.scheduled.last, (6, false));
    expect(find.text('Setiap 6 jam'), findsOneWidget);
  });

  testWidgets('without background checks the other switches rest', (
    tester,
  ) async {
    await open(tester, stored: {backgroundHoursKey: '0'});
    expect(isOn(tester, SettingId.prepare), isFalse);
    await openRow(tester, SettingId.prepare);
    expect(prefs.values[prepareKey], isNull);
  });

  testWidgets('mobile data needs a confirmation before it is allowed', (
    tester,
  ) async {
    await open(tester);
    await openRow(tester, SettingId.cellular);
    expect(find.text('Pakai data seluler?'), findsOneWidget);
    await answer(tester, 'confirm-ok');
    expect(prefs.values[cellularKey], '1');
    expect(scheduler.scheduled.last.$2, isTrue);
  });

  testWidgets('declining keeps the schedule on Wi-Fi only', (tester) async {
    await open(tester);
    await openRow(tester, SettingId.cellular);
    await answer(tester, 'confirm-cancel');
    expect(prefs.values[cellularKey], isNull);
    expect(scheduler.scheduled, isEmpty);
  });

  testWidgets('turning preparing off is saved', (tester) async {
    await open(tester);
    await openRow(tester, SettingId.prepare);
    expect(prefs.values[prepareKey], '0');
  });

  testWidgets('news is switched on with the permission of the phone', (
    tester,
  ) async {
    await open(tester, notifier: FakeNotifier(permitted: false));
    expect(isOn(tester, SettingId.notify), isFalse);
    await openRow(tester, SettingId.notify);
    expect(device.permissionAsks, 1);
    expect(isOn(tester, SettingId.notify), isTrue);
    await openRow(tester, SettingId.notify);
    expect(isOn(tester, SettingId.notify), isFalse);
  });

  testWidgets('a refused permission is explained', (tester) async {
    await open(tester, notifier: FakeNotifier(permitted: false, grants: false));
    await openRow(tester, SettingId.notify);
    expect(find.textContaining('Izin notifikasi ditolak'), findsOneWidget);
    expect(isOn(tester, SettingId.notify), isFalse);
  });

  testWidgets('a test notification is sent and shown on the preview', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('run-notifyTest')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(device.tests, 1);
    expect(find.text('Notifikasi berfungsi'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Notifikasi berfungsi'), findsNothing);
  });

  testWidgets('checking now says when there is nothing new', (tester) async {
    await open(tester);
    await run(tester, SettingId.notifyCheck);
    expect(find.text('Belum ada episode atau chapter baru.'), findsOneWidget);
    expect(device.shown, isEmpty);
  });

  testWidgets('checking now sends what is new as notifications', (
    tester,
  ) async {
    final event = UpdateEventDto(
      reference: MediaRefDto(
        kind: MediaRefKind.catalog,
        id: BigInt.one,
        source: '',
        item: '',
      ),
      kind: MediaKindDto.anime,
      title: 'Judul',
      unitNumber: 5,
      previous: 4,
    );
    await open(tester, events: [event]);
    await run(tester, SettingId.notifyCheck);
    expect(device.shown.single, [event]);
    expect(find.textContaining('1 kabar baru'), findsOneWidget);
  });

  testWidgets('a failing check says it could not look', (tester) async {
    await open(tester, failing: true);
    await run(tester, SettingId.notifyCheck);
    expect(device.shown, isEmpty);
    expect(find.textContaining('Belum bisa'), findsOneWidget);
  });

  testWidgets('offline mode stops the checks and says why', (tester) async {
    await open(tester, offline: true);
    expect(find.text('Berhenti selama mode offline.'), findsOneWidget);
    await openRow(tester, SettingId.hours);
    expect(find.byKey(const Key('option-Setiap 6 jam')), findsNothing);
  });
}
