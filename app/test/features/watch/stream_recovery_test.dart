import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/player/playback_engine.dart';
import 'package:kolektaku/features/watch/player/retry_plan.dart';
import 'package:kolektaku/features/watch/player/stream_recovery.dart';
import 'package:kolektaku/src/rust/error.dart';

class _Rig {
  _Rig(RetryPlan plan) {
    recovery = StreamRecovery(plan: plan, reopen: _reopen);
    addTearDown(recovery.dispose);
  }

  late final StreamRecovery recovery;
  Object? problem;
  int brokenOpens = 0;
  int opened = 0;
  final List<String> givenUp = [];

  Future<void> _reopen() async {
    opened++;
    final error = problem;
    if (error != null) throw error;
    recovery.startFrom(Duration.zero);
    if (opened <= brokenOpens) {
      await recovery.run('mati lagi', onGiveUp: givenUp.add);
    }
  }

  Future<void> run(WidgetTester tester) async {
    final done = recovery.run('macet', onGiveUp: givenUp.add);
    await tester.pump(const Duration(minutes: 1));
    await done;
  }

  void playedUntil(int seconds) => recovery.observe(
    PlaybackSnapshot(playing: true, position: Duration(seconds: seconds)),
  );
}

void main() {
  test('each plan knows how long to wait and when to stop', () {
    Duration? wait(RetryPlan plan, int attempt, {bool watched = false}) =>
        plan.waitBefore(attempt, watched: watched);
    expect(wait(RetryPlan.once, 0), Duration.zero);
    expect(wait(RetryPlan.once, 1), isNull);
    expect(wait(RetryPlan.torrent, 99), retryWait);
    expect(wait(RetryPlan.patient, 7), const Duration(seconds: 5));
    expect(wait(RetryPlan.patient, 8), isNull);
    expect(wait(RetryPlan.brief, 0), isNull);
    expect(wait(RetryPlan.brief, 0, watched: true), isNotNull);
  });

  testWidgets('a patient plan tries on while the source refuses', (
    tester,
  ) async {
    final rig = _Rig(RetryPlan.patient)..problem = StateError('sibuk');
    await rig.run(tester);
    expect(rig.opened, RetryPlan.patient.waits.length);
    expect(rig.givenUp.single, contains('sibuk'));
    expect(rig.recovery.waiting.value, isFalse);
  });

  testWidgets('the notice stays until something really plays', (tester) async {
    final rig = _Rig(RetryPlan.patient);
    await rig.run(tester);
    expect(rig.opened, 1);
    expect(rig.recovery.waiting.value, isTrue);
    rig.playedUntil(1);
    expect(rig.recovery.waiting.value, isFalse);
    expect(rig.givenUp, isEmpty);
  });

  testWidgets('a failure while opening again leads to another try', (
    tester,
  ) async {
    final rig = _Rig(RetryPlan.patient)..brokenOpens = 2;
    await rig.run(tester);
    expect(rig.opened, 3);
    expect(rig.givenUp, isEmpty);
  });

  testWidgets('a last try that fails while opening is reported', (
    tester,
  ) async {
    final rig = _Rig(RetryPlan.once)..brokenOpens = 1;
    await rig.run(tester);
    expect(rig.opened, 1);
    expect(rig.givenUp, ['mati lagi']);
  });

  testWidgets('a missing title is not asked for again', (tester) async {
    final rig = _Rig(RetryPlan.patient)
      ..problem = BridgeError(kind: BridgeErrorKind.notFound, detail: 'x');
    await rig.run(tester);
    expect(rig.opened, 1);
    expect(rig.givenUp, hasLength(1));
  });

  testWidgets('steady playback earns all tries back', (tester) async {
    final rig = _Rig(RetryPlan.once);
    await rig.run(tester);
    rig.playedUntil(5);
    await rig.run(tester);
    expect(rig.givenUp, hasLength(1));
    rig.playedUntil(30);
    await rig.run(tester);
    expect(rig.opened, 2);
    expect(rig.givenUp, hasLength(1));
  });
}
