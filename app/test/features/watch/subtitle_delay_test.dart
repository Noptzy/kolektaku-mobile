import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/settings_providers.dart';
import 'package:kolektaku/features/watch/player/embed/embed_event.dart';
import 'package:kolektaku/features/watch/player/embed/embed_subtitles.dart';
import 'package:kolektaku/features/watch/player/playback_engine.dart';
import 'package:kolektaku/features/watch/player/player_extras.dart';
import 'package:kolektaku/features/watch/player/subtitle_delay.dart';
import 'package:kolektaku/src/rust/dto/cues.dart';
import 'package:kolektaku/src/rust/dto/stream_extras.dart';

import 'fake_engine.dart';

class _ToldEngine extends FakeEngine with EmbedTold {
  _ToldEngine({MatchLines? match})
    : told = EmbedSubtitles(ask: ((_) {}), match: match);

  @override
  final EmbedSubtitles told;
}

EmbedEvent _shift(Object? label, Object? by) =>
    embedEventOf(['shift', label, by])!;

void main() {
  test('a shift may point back in time and needs a name', () {
    expect(_shift('English', -3.8).shift, (
      label: 'English',
      by: const Duration(milliseconds: -3800),
      pick: 0,
    ));
    expect(_shift(null, 1).shift, isNull);
    expect(_shift('English', double.nan).shift, isNull);
  });

  test('the heard shift joins the one the viewer chose', () {
    final engine = _ToldEngine();
    final extras = PlayerExtras(
      engine: engine,
      settings: defaultSettings,
      cueLoader: (_) async => throw StateError('unused'),
      seek: (_) async {},
    );
    addTearDown(extras.dispose);
    extras.subtitle.value = SubtitleDto(
      label: 'English',
      language: 'en',
      variant: 'full',
      url: frameTrackUrl('English'),
      isDefault: false,
    );
    expect(extras.subtitleDelay, Duration.zero);
    engine.told.move(_shift('English', -3.8).shift);
    expect(extras.subtitleDelay, const Duration(milliseconds: -3800));
    extras.subtitleShift.value = const Duration(milliseconds: 500);
    expect(extras.subtitleDelay, const Duration(milliseconds: -3300));
    engine.told.move(_shift('Indonesian', 2).shift);
    expect(extras.subtitleDelay, const Duration(milliseconds: -3300));
  });

  testWidgets('spare lines are followed and shifted by their address', (
    tester,
  ) async {
    const url = 'https://subs.test/a.srt';
    final followed = <String>[];
    final engine = _ToldEngine(match: (url, _, _) => followed.add(url));
    final line = CueDto(startMs: BigInt.zero, endMs: BigInt.one, text: 'Halo');
    followOn(engine)!(
      const SubtitleDto(
        label: 'Indonesian',
        language: 'id',
        variant: 'full',
        url: url,
        isDefault: false,
      ),
      [line],
    );
    expect(followed, [url]);
    engine.told.move(_shift(url, 1.2).shift);
    expect(engine.heardShifts.value, {url: const Duration(milliseconds: 1200)});
  });

  test('another video starts without the shift of the last one', () {
    final told = EmbedSubtitles(ask: (_) {});
    addTearDown(told.dispose);
    told.move(_shift('English', 2).shift);
    expect(told.shifts.value, isNotEmpty);
    told.reset();
    expect(told.shifts.value, isEmpty);
  });
}
