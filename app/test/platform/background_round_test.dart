import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/notifications/notification_prefs.dart';
import 'package:kolektaku/platform/background_checks.dart';
import 'package:kolektaku/platform/background_prefs.dart';
import 'package:kolektaku/platform/background_work.dart';

import '../support/fake_notifier.dart';
import '../support/fake_scheduler.dart';

class FakeWork implements BackgroundWork {
  bool offline = false;
  final List<int> budgets = [];

  @override
  Future<bool> offlineMode() async => offline;

  final List<String> kept = [];
  List<String> covers = const ['a.jpg', 'broken.jpg', 'b.jpg'];

  @override
  Future<void> prepare(int budgetSecs) async => budgets.add(budgetSecs);

  @override
  Future<List<String>> firstScreenCovers() async => covers;

  @override
  Future<void> keepImage(String url) async {
    if (url.startsWith('broken')) throw StateError('no image');
    kept.add(url);
  }
}

late MemoryPrefsStore prefs;
late FakeScheduler scheduler;

void main() {
  setUp(() {
    prefs = MemoryPrefsStore();
    NotificationPrefs.store = prefs;
    scheduler = FakeScheduler();
    checksScheduler = scheduler;
  });

  tearDown(() {
    NotificationPrefs.store = const CorePrefsStore();
    checksScheduler = const WorkmanagerScheduler();
  });

  test('the interval starts at three hours and carries the old one over', () {
    expect(backgroundHoursFrom(null, null), defaultBackgroundHours);
    expect(backgroundHoursFrom(null, '6'), 6);
    expect(backgroundHoursFrom('12', '6'), 12);
    expect(backgroundHoursFrom('0', '6'), backgroundOff);
    expect(backgroundHoursFrom('7', null), defaultBackgroundHours);
  });

  test('a round prepares data and keeps the covers it can', () async {
    final work = FakeWork();
    await runBackgroundRound(
      notifier: FakeNotifier(),
      work: work,
      startEngine: false,
    );
    expect(work.budgets, [prepareBudgetSecs]);
    expect(work.kept, ['a.jpg', 'b.jpg']);
  });

  test('in offline mode a round ends without any work', () async {
    final work = FakeWork()..offline = true;
    final notifier = FakeNotifier();
    final done = await runBackgroundRound(
      notifier: notifier,
      work: work,
      startEngine: false,
    );
    expect(done, isTrue);
    expect(work.budgets, isEmpty);
    expect(work.kept, isEmpty);
  });

  test('a round prepares nothing when preparing is off', () async {
    prefs.values[prepareKey] = '0';
    final work = FakeWork();
    await runBackgroundRound(
      notifier: FakeNotifier(),
      work: work,
      startEngine: false,
    );
    expect(work.budgets, isEmpty);
  });

  test('the schedule follows the interval, Wi-Fi rule and switches', () async {
    await scheduleBackground();
    expect(scheduler.scheduled.last, (defaultBackgroundHours, false));
    prefs.values[cellularKey] = '1';
    prefs.values[backgroundHoursKey] = '6';
    await scheduleBackground();
    expect(scheduler.scheduled.last, (6, true));
  });

  test('an interval of Mati cancels the schedule', () async {
    prefs.values[backgroundHoursKey] = '0';
    await scheduleBackground();
    expect(scheduler.cancels, 1);
    expect(scheduler.scheduled, isEmpty);
  });

  test('nothing to do in the background cancels the schedule', () async {
    prefs.values[prepareKey] = '0';
    prefs.values[enabledKey] = '0';
    await scheduleBackground();
    expect(scheduler.cancels, 1);
  });
}
