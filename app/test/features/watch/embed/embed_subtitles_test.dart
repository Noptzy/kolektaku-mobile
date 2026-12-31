import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/player/cue_loading.dart';
import 'package:kolektaku/features/watch/player/embed/embed_engine.dart';
import 'package:kolektaku/features/watch/player/embed/embed_event.dart';
import 'package:kolektaku/features/watch/player/embed/embed_link.dart';
import 'package:kolektaku/features/watch/player/embed/embed_subtitles.dart';
import 'package:kolektaku/features/watch/player/playback_engine.dart';
import 'package:kolektaku/src/rust/dto/cues.dart';

const _tracks = [
  {'label': 'English', 'language': 'en-US'},
  {'label': 'Indonesian (Forced)', 'language': 'id'},
  {'label': 'Indonesian', 'language': 'id'},
  {'label': ''},
];
const _lines = [
  [1, 2.5, 'Halo'],
  [3, 4, 'Dunia'],
  ['rusak'],
];

void main() {
  test('tracks and lines are read from the page', () {
    final tracks = embedEventOf(['tracks', _tracks])!.tracks;
    expect(tracks.map((track) => track.language), ['en', 'id', 'id']);
    final lines = embedEventOf(['lines', 'Indonesian', _lines])!.lines!;
    expect(lines.label, 'Indonesian');
    expect(lines.cues.map((cue) => cue.text), ['Halo', 'Dunia']);
    expect(lines.cues.first.endMs, BigInt.from(2500));
    expect(embedEventOf(['lines', null, 3])!.lines, isNull);
  });

  test('a label tells which kind of track it is', () {
    expect(trackVariantOf('Indonesian (Signs & Songs)'), 'forced');
    expect(trackVariantOf('English (SDH)'), 'sdh');
    expect(trackVariantOf('Indonesian (VARYG)'), 'full');
    expect(frameTrackLabel(frameTrackUrl('A & B: c')), 'A & B: c');
    expect(frameTrackLabel('https://a.test/x.vtt'), isNull);
  });

  testWidgets('lines are asked for once and then remembered', (tester) async {
    final asked = <String>[];
    final subtitles = EmbedSubtitles(ask: asked.add);
    subtitles.list(embedEventOf(['tracks', _tracks])!.tracks);
    expect(subtitles.tracks.value.map((track) => track.variant), [
      'full',
      'forced',
      'full',
    ]);
    final url = subtitles.tracks.value.last.url;
    final first = subtitles.read(url);
    expect(asked, ['Indonesian']);
    subtitles.hear(embedEventOf(['lines', 'Indonesian', _lines])!.lines);
    expect((await first).length, 2);
    expect((await subtitles.read(url)).length, 2);
    expect(asked, hasLength(1));
    subtitles.dispose();
  });

  testWidgets('the engine hands frame lines to the cue loader', (tester) async {
    late EmbedLink page;
    final engine = EmbedPlaybackEngine(
      pageOf: (_) => (html: '', allowedHosts: const [], frameScript: ''),
      surface: (_, link) {
        page = link..attach((_) async {});
        return const SizedBox();
      },
    );
    await tester.pumpWidget(engine.view);
    await engine.open(const PlayableSource(url: 'x'));
    await tester.pump();
    page.onEvent(embedEventOf(['tracks', _tracks])!);
    page.onEvent(embedEventOf(['lines', 'English', _lines])!);
    final requests = <CueRequest>[];
    final load = cueLoaderFor(engine, (request) async {
      requests.add(request);
      return const CuePlanDto(cues: [], translated: false, failed: false);
    });
    CueRequest ask(String url) => CueRequest(
      url: url,
      headers: const [],
      language: 'en',
      positionMs: 0,
      translate: false,
    );
    await load(ask(frameTrackUrl('English')));
    await load(ask('https://a.test/x.vtt'));
    expect(requests.first.lines, hasLength(2));
    expect(requests.last.lines, isNull);
    final whole = requests.first;
    await load(whole.withLines(whole.lines!.take(1).toList()));
    expect(requests.last.lines, hasLength(1));
    await engine.dispose();
  });
}
