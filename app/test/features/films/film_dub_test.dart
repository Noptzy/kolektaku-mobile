import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/films/film_loader.dart';
import 'package:kolektaku/features/films/film_turns.dart';
import 'package:kolektaku/features/watch/episode_loader.dart';
import 'package:kolektaku/features/watch/voice_choices.dart';
import 'package:kolektaku/src/rust/dto/films.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../../support/fake_film_gateway.dart';

final _item = MediaRefDto(
  kind: MediaRefKind.source,
  id: BigInt.zero,
  source: filmSource,
  item: '940721',
);

FilmLoader _films(FakeFilmGateway gateway, Future<String?> Function() asked) =>
    FilmLoader(
      gateway: gateway,
      place: (
        reference: const FilmRefDto(kind: FilmKindDto.movie, id: 940721),
        season: 0,
      ),
      episodes: () async => const [],
      original: asked,
      turns: FilmTurns(),
    );

void main() {
  test('a foreign film finds its dub at the other player and back', () async {
    final gateway = FakeFilmGateway();
    final films = _films(gateway, () async => 'ja');
    String? voiceAt(LoadedEpisode loaded) {
      expect(films.pageOf(loaded.stream.set.sources.single.url), isNotNull);
      return films.spoken.picked;
    }

    final first = await films.loader.load(_item, 1);
    expect(
      [for (final one in voiceChoices(first)) (one.label, one.chosen)],
      [('Suara asli', true), (filmDub, false)],
    );
    expect(voiceAt(first), isNull);

    final dub = await films.loader.load(_item, 1, audio: filmDub);
    expect(voiceChoices(dub).last.chosen, isTrue);
    expect(voiceAt(dub), 'en');
    expect(gateway.attempts, [0, 1]);

    final back = await films.loader.load(_item, 1);
    expect(voiceAt(back), isNull);
    expect(gateway.attempts, [0, 1]);
  });

  test('a voice picked by hand survives a reload', () async {
    final films = _films(FakeFilmGateway(), () async => 'ja');
    final first = await films.loader.load(_item, 1);
    final url = first.stream.set.sources.single.url;
    films.pageOf(url);
    films.spoken.pick('it');
    films.pageOf(url);
    expect(films.spoken.picked, 'it');
  });

  test('an English film has no dub to look for', () async {
    final films = _films(FakeFilmGateway(), () async => 'en');
    expect(voiceChoices(await films.loader.load(_item, 1)), isEmpty);
  });

  test('a slow answer about the language does not hold the film', () async {
    final films = _films(
      FakeFilmGateway(),
      () => Future.delayed(const Duration(seconds: 5), () => 'ja'),
    );
    final watch = Stopwatch()..start();
    expect(voiceChoices(await films.loader.load(_item, 1)), hasLength(2));
    expect(watch.elapsed, lessThan(const Duration(seconds: 3)));
  });

  test('a missing dub is told once', () async {
    final films = _films(FakeFilmGateway(), () async => 'ko');
    var told = 0;
    films.spoken.onMissing = () => told++;
    const only = [(language: 'und', on: true)];
    await films.spoken.wanted(only);
    expect(told, 0);
    films.pageOf('dub:1');
    await films.spoken.wanted(only);
    await films.spoken.wanted(only);
    expect(told, 1);
  });
}
