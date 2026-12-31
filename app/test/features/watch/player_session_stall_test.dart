import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/player/player_session.dart';

import 'fake_engine.dart';
import 'player_session_test.dart' show stream;

class _Rig {
  _Rig({RetryPlan plan = RetryPlan.once}) {
    session = PlayerSession(
      engine: engine,
      stream: stream(),
      plan: plan,
      refetch: () async {
        refetches++;
        return stream(host: 'fresh');
      },
    );
    addTearDown(session.close);
  }

  final FakeEngine engine = FakeEngine();
  int refetches = 0;
  late final PlayerSession session;
}

void main() {
  testWidgets('a video that stops loading is opened again', (tester) async {
    final rig = _Rig();
    await rig.session.start(Duration.zero);
    rig.engine.emit(position: const Duration(seconds: 90), playing: true);
    rig.engine.emitBuffering();
    await tester.pump(const Duration(seconds: 20));
    expect(rig.refetches, 0);
    await tester.pump(const Duration(seconds: 6));
    expect(rig.refetches, 1);
    expect(rig.engine.startedAt.last, const Duration(seconds: 90));
  });

  testWidgets('a short pause in loading changes nothing', (tester) async {
    final rig = _Rig();
    await rig.session.start(Duration.zero);
    rig.engine.emitBuffering();
    await tester.pump(const Duration(seconds: 10));
    rig.engine.emit(position: const Duration(seconds: 1), playing: true);
    await tester.pump(const Duration(seconds: 40));
    expect(rig.refetches, 0);
  });

  testWidgets('a torrent may take as long as it needs', (tester) async {
    final rig = _Rig(plan: RetryPlan.torrent);
    await rig.session.start(Duration.zero);
    rig.engine.emitBuffering();
    await tester.pump(const Duration(minutes: 5));
    expect(rig.refetches, 0);
  });

  testWidgets('a returning connection resumes a stuck video', (tester) async {
    final rig = _Rig();
    await rig.session.start(Duration.zero);
    rig.engine.emit(position: const Duration(seconds: 40), playing: true);
    await rig.session.comeBack();
    expect(rig.refetches, 0);
    rig.engine.emitBuffering();
    await rig.session.comeBack();
    expect(rig.refetches, 1);
    expect(rig.engine.startedAt.last, const Duration(seconds: 40));
  });
}
