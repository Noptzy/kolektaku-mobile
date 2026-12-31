import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/settings_providers.dart';
import 'package:kolektaku/features/watch/player/embed/embed_event.dart';
import 'package:kolektaku/features/watch/player/embed/embed_subtitles.dart';
import 'package:kolektaku/features/watch/player/player_extras.dart';
import 'package:kolektaku/features/watch/player/subtitle_delay.dart';
import 'package:kolektaku/src/rust/dto/cues.dart';
import 'package:kolektaku/src/rust/dto/stream_extras.dart';

import 'fake_engine.dart';

const url = 'https://subs.test/a.srt';

const track = SubtitleDto(
  label: 'Indonesian',
  language: 'id',
  variant: 'full',
  url: url,
  isDefault: false,
);

List<CueDto> lines(String text) => [
  CueDto(startMs: BigInt.zero, endMs: BigInt.from(1000), text: text),
];

class _Engine extends FakeEngine with EmbedTold {
  _Engine(MatchLines match)
    : told = EmbedSubtitles(ask: ((_) {}), match: match);

  @override
  final EmbedSubtitles told;
}

typedef _Sent = ({String url, List<String> texts, Duration by});

void main() {
  late List<_Sent> sent;
  late List<String> asked;
  late _Engine engine;
  late PlayerExtras extras;
  int loads = 0;

  setUp(() {
    sent = [];
    asked = [];
    loads = 0;
    engine = _Engine(
      (url, versions, by) => sent.add((
        url: url,
        texts: [for (final one in versions) one.first.text],
        by: by,
      )),
    );
    engine.told.versions = (language, shown) async {
      asked.add('$language ${shown.first.text}');
      return [lines('dua'), lines('tiga')];
    };
    extras = PlayerExtras(
      engine: engine,
      settings: defaultSettings,
      cueLoader: cueLoaderFor(engine, (request) async {
        if (request.lines == null) loads++;
        return CuePlanDto(
          cues: request.lines ?? lines('satu'),
          translated: false,
          failed: false,
        );
      }),
      seek: (_) async {},
    );
  });

  tearDown(() => extras.dispose());

  void told(double by, int pick) =>
      engine.told.move(embedEventOf(['shift', sent.last.url, by, pick])!.shift);

  test('the first lines show at once and the others join later', () async {
    await extras.selectSubtitle(track);
    await pumpEventQueue();
    expect(extras.cues.value.first.text, 'satu');
    expect(asked, ['id satu']);
    expect(sent.map((one) => one.texts.join(' ')), ['satu', 'satu dua tiga']);
  });

  test('a version that fits the voice better takes over', () async {
    await extras.selectSubtitle(track);
    await pumpEventQueue();
    told(-1.4, 2);
    await pumpEventQueue();
    expect(extras.cues.value.first.text, 'tiga');
    expect(extras.subtitleDelay, const Duration(milliseconds: -1400));
    expect(loads, 1);
    expect(sent, hasLength(2));
  });

  test('a shift of the shown version keeps its lines', () async {
    await extras.selectSubtitle(track);
    await pumpEventQueue();
    final shown = extras.cues.value;
    told(0.8, 0);
    await pumpEventQueue();
    expect(identical(extras.cues.value, shown), isTrue);
    expect(extras.subtitleDelay, const Duration(milliseconds: 800));
  });

  test('coming back to a track keeps the version that was found', () async {
    await extras.selectSubtitle(track);
    await pumpEventQueue();
    told(5, 1);
    await pumpEventQueue();
    await extras.selectSubtitle(
      const SubtitleDto(
        label: 'English',
        language: 'en',
        variant: 'full',
        url: 'https://subs.test/b.srt',
        isDefault: false,
      ),
    );
    await pumpEventQueue();
    await extras.selectSubtitle(track);
    await pumpEventQueue();
    expect(extras.cues.value.first.text, 'dua');
    expect(sent.last.by, const Duration(seconds: 5));
    expect(sent.last.texts.first, 'dua');
  });

  test('lines that are read but never shown are not followed', () async {
    await extras.selectSubtitle(track);
    await pumpEventQueue();
    const other = SubtitleDto(
      label: 'Chinese',
      language: 'zh',
      variant: 'full',
      url: 'https://subs.test/c.srt',
      isDefault: false,
    );
    await extras.subtitleCues.fetch.linesOrNone(other, const []);
    await pumpEventQueue();
    expect(sent.map((one) => one.url).toSet(), {url});
  });

  test('outside versions that cannot be read change nothing', () async {
    engine.told.versions = (_, _) => Future.error(StateError('mati'));
    await extras.selectSubtitle(track);
    await pumpEventQueue();
    expect(extras.cues.value.first.text, 'satu');
    expect(sent, hasLength(1));
  });
}
