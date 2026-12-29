import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/settings_providers.dart';
import 'package:kolektaku/features/settings/settings_edit.dart';
import 'package:kolektaku/features/watch/player/playback_engine.dart';
import 'package:kolektaku/features/watch/player/player_session.dart';
import 'package:kolektaku/features/watch/player/player_settings_button.dart';
import 'package:kolektaku/features/watch/player/video_quality.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';

import '../../widgets/widget_harness.dart';
import 'fake_engine.dart';
import 'player_extras_ui_support.dart';
import 'player_settings_support.dart';

class _LiveEngine extends FakeEngine implements LiveQualities {
  @override
  final ValueNotifier<List<VideoQuality>> liveQualities = ValueNotifier(
    const [],
  );

  void offer(List<int> heights) =>
      liveQualities.value = qualitiesOfHeights(heights);
}

Future<(_LiveEngine, PlayerSession)> _open({SettingsDto? settings}) async {
  final engine = _LiveEngine();
  final session = PlayerSession(
    engine: engine,
    stream: stream(),
    refetch: () async => stream(),
    settings: settings ?? defaultSettings,
  );
  await session.start(Duration.zero);
  await pumpEventQueue();
  return (engine, session);
}

void main() {
  test('the wanted quality is taken as soon as the video has it', () async {
    final (engine, session) = await _open(
      settings: defaultSettings.copyWith(quality: QualityDto.p720),
    );
    expect(session.extras.tracks.value, isEmpty);
    engine.offer([480, 720, 1080]);
    await pumpEventQueue();
    expect(session.extras.trackId.value, '720');
    expect(engine.selectedQualities, ['720']);
    await session.close();
  });

  test('a choice survives a new list and ends with its quality', () async {
    final (engine, session) = await _open();
    engine.offer([480, 1080]);
    await session.extras.pickTrack('1080');
    engine.offer([480, 720, 1080]);
    await pumpEventQueue();
    expect(session.extras.trackId.value, '1080');
    engine.offer([480, 720]);
    await pumpEventQueue();
    expect(session.extras.trackId.value, isNull);
    await session.close();
  });

  test('automatic stays automatic once it was picked', () async {
    final (engine, session) = await _open(
      settings: defaultSettings.copyWith(quality: QualityDto.p480),
    );
    engine.offer([480, 1080]);
    await session.extras.pickTrack(null);
    engine.offer([480, 720, 1080]);
    await pumpEventQueue();
    expect(session.extras.trackId.value, isNull);
    await session.close();
  });

  testWidgets('the open menu grows and shrinks with the video', (tester) async {
    final (engine, session) = (await tester.runAsync(_open))!;
    await pumpAtSize(
      tester,
      Align(
        alignment: Alignment.topLeft,
        child: PlayerSettingsButton(session: session, onInteract: () {}),
      ),
    );
    await openSettings(tester);
    const row = Key('settings-row-quality');
    expect(find.byKey(row), findsNothing);
    engine.offer([480, 1080]);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(row));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('option-1080p')), findsOneWidget);
    engine.offer([1080]);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('option-1080p')), findsNothing);
    expect(find.byKey(row), findsNothing);
    expect(find.byKey(const Key('settings-row-speed')), findsOneWidget);
    await session.close();
  });
}
