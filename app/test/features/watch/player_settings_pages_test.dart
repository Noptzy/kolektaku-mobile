import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/episode_loader.dart';
import 'package:kolektaku/features/watch/server_choice.dart';
import 'package:kolektaku/features/watch/voice_choices.dart';

import 'player_settings_support.dart';
import 'watch_fixtures.dart';
import 'watch_harness.dart';

LoadedEpisode _loaded({bool variants = false, String server = 'srv1'}) =>
    LoadedEpisode(
      playback: playbackOn('a', servers: 4, variants: variants),
      stream: streamOf('x'),
      serverId: server,
    );

void main() {
  test('sub and dub servers become two voices', () {
    final voices = voiceChoices(_loaded(variants: true, server: 'srv3'));
    expect(voices.map((one) => one.label), ['Suara asli', 'Dub']);
    expect(voices.map((one) => one.chosen), [false, true]);
    expect((voices.first.choice as PickServer).id, 'srv1');
  });

  test('servers that do not tell the voice offer none', () {
    expect(voiceChoices(_loaded()), isEmpty);
    expect(voiceChoices(null), isEmpty);
    expect(voicePage(_loaded(), (_) {}), isNull);
  });

  testWidgets('picking another voice reopens the video with it', (
    tester,
  ) async {
    final harness = WatchHarness(variants: true);
    await harness.open(tester);
    await openTool(tester, 'audio');
    expect(isChosen(tester, 'Suara asli'), isTrue);
    await pick(tester, 'Dub');
    expect(harness.resolvedServers, ['srv1', 'srv3']);
  });

  testWidgets('picking the same voice changes nothing', (tester) async {
    final harness = WatchHarness(variants: true);
    await harness.open(tester);
    await openTool(tester, 'audio');
    await pick(tester, 'Suara asli');
    expect(harness.resolvedServers, ['srv1']);
  });
}
