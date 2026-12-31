import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/data/providers/title_hue_provider.dart';
import 'package:kolektaku/features/films/film_cards.dart';
import 'package:kolektaku/src/rust/dto/credits.dart';
import 'package:kolektaku/src/rust/dto/film_detail.dart';
import 'package:kolektaku/src/rust/dto/film_facts.dart';
import 'package:kolektaku/src/rust/dto/film_makers.dart';
import 'package:kolektaku/src/rust/dto/films.dart';

import 'design_sample.dart';
import 'fake_film_gateway.dart';
import 'sample_detail.dart';
import 'screen_harness.dart';

const _countries = {'Amerika Serikat': 'US'};

class OneFilm extends FakeFilmGateway {
  OneFilm(this.shown, List<FilmEpisodeDto> episodes) {
    episodeList = episodes;
  }

  final FilmDetailDto shown;

  @override
  Future<FilmDetailDto> detail(FilmRefDto reference) async => shown;
}

BigInt _id(Object? raw) =>
    BigInt.parse('0${'$raw'.replaceAll(RegExp('[^0-9]'), '')}');

FilmCardDto _card(Json item) => FilmCardDto(
  reference: FilmRefDto(
    kind: item['kind'] == 'series' ? FilmKindDto.series : FilmKindDto.movie,
    id: _id('${item['id']}'.split(':').first).toInt(),
  ),
  title: item['title'] as String,
  year: item['year'] as int?,
  score: (item['score'] as num?)?.toDouble(),
  posterUrl: item['cover'] as String?,
  posterHdUrl: item['coverHd'] as String?,
  backdropUrl: item['banner'] as String?,
  genres: [...item['genres'] as List].cast(),
);

int? _day(Object? raw) {
  final date = DateTime.tryParse('${raw ?? ''}');
  return date == null
      ? null
      : DateTime.utc(
          date.year,
          date.month,
          date.day,
        ).difference(DateTime.utc(1970)).inDays;
}

FilmFactsDto _facts(Json item) {
  final series = item['kind'] == 'series';
  List<String> texts(String key) => [...(item[key] ?? const []) as List].cast();
  final sizes = [...(item['partSizes'] ?? const []) as List].cast<int>();
  return FilmFactsDto(
    status: series ? FilmStatusDto.ended : FilmStatusDto.released,
    firstDay: _day(item['begin']),
    lastDay: series ? _day('2013-09-30') : null,
    makers: texts('makers'),
    networks: texts('networks'),
    studios: texts('studios'),
    countries: [
      for (final name in texts('countries'))
        FilmCountryDto(code: _countries[name] ?? '', name: name),
    ],
    language: 'en',
    episodeCount: series ? sizes.fold<int>(0, (sum, one) => sum + one) : null,
    crew: [
      for (final one in sampleList(item, 'crew'))
        CrewMemberDto(
          id: _id(one['id']),
          name: one['name'] as String,
          jobs: [one['voice'] as String? ?? ''],
          photoUrl: one['image'] as String?,
        ),
    ],
    firms: [
      for (final one in sampleList(item, 'firms'))
        FilmFirmDto(
          id: _id(one['id']),
          name: one['name'] as String,
          logoUrl: one['image'] as String?,
          isNetwork: one['voice'] == 'Jaringan',
        ),
    ],
    cost: item['cost'] as int?,
    gross: item['gross'] as int?,
  );
}

SamplePage sampleFilmPage(Json item) {
  final card = _card(item);
  final series = card.reference.kind == FilmKindDto.series;
  final video = (item['videos'] as List).firstOrNull as String?;
  final seasons = sampleList(item, 'seasons');
  final detail = FilmDetailDto(
    card: card,
    backdropUrl: card.backdropUrl,
    overview: item['synopsis'] as String? ?? '',
    genres: card.genres,
    minutes: item['minutes'] as int?,
    trailer: video == null
        ? null
        : TrailerDto(site: 'youtube', videoId: video.trim()),
    seasons: [
      for (final (index, season) in seasons.indexed)
        FilmSeasonDto(
          number: index + 1,
          name: season['label'] as String? ?? '',
          episodeCount: season['episodes'] as int? ?? 0,
          posterUrl: season['cover'] as String?,
          year: season['year'] as int?,
        ),
    ],
    facts: _facts(item),
    cast: [
      for (final one in sampleList(item, 'cast'))
        CastMemberDto(
          id: _id(one['id']),
          name: one['name'] as String,
          character: one['voice'] as String?,
          photoUrl: one['image'] as String?,
        ),
    ],
    related: [for (final one in sampleList(item, 'similar')) _card(one)],
    links: sampleLinks(item),
  );
  final films = OneFilm(detail, [
    if (series)
      for (final one in sampleList(item, 'list'))
        FilmEpisodeDto(
          number: one['number'] as int,
          title: one['title'] as String?,
          thumbnailUrl: one['image'] as String?,
          overview: one['story'] as String?,
          minutes: one['minutes'] as int?,
          airDay: one['day'] as int?,
          score: (one['score'] as num?)?.toDouble(),
        ),
  ]);
  films.watched = [
    if (series)
      FilmProgressDto(
        target: FilmTargetDto(reference: card.reference, season: 2, episode: 3),
        title: card.title,
        positionSecs: 1240,
        lengthSecs: 2940,
        finished: false,
        updatedAtSecs: BigInt.one,
      )
    else
      FilmProgressDto(
        target: FilmTargetDto(reference: card.reference, season: 0, episode: 0),
        title: card.title,
        positionSecs: 3100,
        lengthSecs: 9960,
        finished: false,
        updatedAtSecs: BigInt.one,
      ),
  ];
  final harness = ScreenHarness(films: films)..readCover = readCoverPixels;
  harness.art.films[card.reference] = sampleArt(item);
  assert(filmRefOf(filmReference(card.reference)) == card.reference);
  return (harness: harness, place: (path: Routes.film, extra: card.reference));
}
