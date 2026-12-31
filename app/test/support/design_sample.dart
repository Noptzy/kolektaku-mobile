import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:kolektaku/data/providers/title_hue_provider.dart';
import 'package:kolektaku/features/films/film_cards.dart';
import 'package:kolektaku/features/films/film_progress.dart';
import 'package:kolektaku/features/home/resume_art.dart';
import 'package:kolektaku/src/rust/dto/art.dart';
import 'package:kolektaku/src/rust/dto/cards.dart';
import 'package:kolektaku/src/rust/dto/film_detail.dart';
import 'package:kolektaku/src/rust/dto/films.dart';
import 'package:kolektaku/src/rust/dto/library.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import 'sample_films.dart';
import 'screen_harness.dart';

typedef Json = Map<String, dynamic>;

const sampleFolder = '../tasks/bahan/contoh';
const _shelves = {'film': FilmKindDto.movie, 'series': FilmKindDto.series};
const _kinds = {
  'anime': MediaKindDto.anime,
  'comic': MediaKindDto.manga,
  'novel': MediaKindDto.novel,
};

const _comicFormats = {'comic': 'MANGA', 'novel': 'NOVEL'};

bool get hasDesignSample =>
    autoUpdateGoldenFiles && File('$sampleFolder/beranda.json').existsSync();

int _number(String id) =>
    int.parse(id.split(':').first.replaceAll(RegExp('[^0-9]'), ''));

FilmRefDto _film(Json item) => FilmRefDto(
  kind: item['kind'] == 'series' ? FilmKindDto.series : FilmKindDto.movie,
  id: _number(item['id'] as String),
);

bool _isFilm(Json item) => item['kind'] == 'film' || item['kind'] == 'series';

MediaRefDto _reference(Json item) => _isFilm(item)
    ? filmReference(_film(item))
    : MediaRefDto(
        kind: MediaRefKind.catalog,
        id: BigInt.from(_number(item['id'] as String)),
        source: '',
        item: '',
      );

MediaCardDto sampleCardOf(Json item) => MediaCardDto(
  reference: _reference(item),
  title: item['title'] as String,
  coverUrl: item['cover'] as String?,
  coverHdUrl: item['coverHd'] as String?,
  bannerUrl: item['banner'] as String?,
  synopsis: item['synopsis'] as String?,
  score: (item['score'] as num?)?.toDouble(),
  year: item['year'] as int?,
  format: item['format'] as String? ?? _comicFormats[item['kind']],
  status: item['status'] as String?,
  unitCount: item['episodes'] as int?,
  genres: [...item['genres'] as List].cast(),
  limited: false,
  sources: const [],
);

FilmCardDto _filmCard(Json item) => FilmCardDto(
  reference: _film(item),
  title: item['title'] as String,
  year: item['year'] as int?,
  score: (item['score'] as num?)?.toDouble(),
  posterUrl: item['cover'] as String?,
  posterHdUrl: item['coverHd'] as String?,
  genres: [...item['genres'] as List].cast(),
  backdropUrl: item['banner'] as String?,
  overview: item['synopsis'] as String?,
);

List<Json> _cards(List<Json> groups, String kind, String id) => [
  for (final group in groups)
    if (group['kind'] == kind && group['id'] == id)
      ...(group['cards'] as List).cast<Json>(),
];

HomeDto _home(List<Json> groups, String kind) {
  HomeSectionDto section(String id, List<Json> cards) => HomeSectionDto(
    id: id,
    cards: [for (final one in cards) sampleCardOf(one)],
  );
  final popular = _cards(groups, kind, 'popular');
  return HomeDto(
    sections: [
      section('trending', _cards(groups, kind, 'trending')),
      section('popular', popular),
      if (kind == 'anime') ...[
        section('top_rated', popular.take(1).toList()),
        section('new_week', popular.skip(1).take(1).toList()),
      ],
    ],
    notices: const [],
  );
}

ProgressDto _opened(Json item, int order) {
  final film = _isFilm(item) ? _film(item) : null;
  final season = int.tryParse((item['id'] as String).split(':').last) ?? 0;
  final at = BigInt.from(100 - order);
  if (film != null) {
    return filmAsProgress(
      FilmProgressDto(
        target: FilmTargetDto(
          reference: film,
          season: film.kind == FilmKindDto.series ? season : 0,
          episode: film.kind == FilmKindDto.series ? item['unit'] as int : 0,
        ),
        title: item['title'] as String,
        posterUrl: item['cover'] as String?,
        positionSecs: (item['at'] as num).toDouble(),
        lengthSecs: (item['length'] as num).toDouble(),
        finished: false,
        updatedAtSecs: at,
      ),
    );
  }
  return ProgressDto(
    reference: _reference(item),
    kind: _kinds[item['kind']]!,
    unitNumber: (item['unit'] as num).toDouble(),
    title: item['title'] as String,
    coverUrl: item['cover'] as String?,
    position: (item['at'] as num).toDouble(),
    length: (item['length'] as num).toDouble(),
    updatedAtSecs: at,
    completed: false,
  );
}

TitleArtDto _art(Json art) {
  final logo = art['logo'] as Json?;
  return TitleArtDto(
    logo: logo == null
        ? null
        : TitleLogoDto(
            url: logo['image'] as String,
            ratio: (logo['ratio'] as num).toDouble(),
          ),
    wides: [...art['wides'] as List].cast(),
    posters: const [],
  );
}

({ScreenHarness harness, List<Override> extra}) designSample() {
  final data =
      jsonDecode(File('$sampleFolder/beranda.json').readAsStringSync()) as Json;
  final groups = (data['groups'] as List).cast<Json>();
  final opened = (data['opened'] as List).cast<Json>();
  final harness = ScreenHarness(
    films: SampleFilms({
      for (final MapEntry(key: name, value: kind) in _shelves.entries)
        kind: [
          for (final item in _cards(groups, name, 'trending')) _filmCard(item),
        ],
    }),
  )..readCover = readCoverPixels;
  harness.catalog.onHome = (kind) async => _home(
    groups,
    _kinds.entries.firstWhere((entry) => entry.value == kind).key,
  );
  final all = [
    for (final (order, item) in opened.indexed) _opened(item, order),
  ];
  harness.library.continueResult = all;
  final stills = {
    for (final (order, item) in opened.indexed)
      openedUnit(all[order]): (item['art'] ?? item['banner']) as String?,
  };
  for (final MapEntry(key: id, value: art) in (data['art'] as Json).entries) {
    final found = _art(art as Json);
    if (id.startsWith('f-') || id.startsWith('s-')) {
      final kind = id.startsWith('s-') ? FilmKindDto.series : FilmKindDto.movie;
      harness.art.films[FilmRefDto(kind: kind, id: _number(id))] = found;
    } else if (!id.contains('-')) {
      harness.art.anime[int.parse(id)] = found;
    }
  }
  return (
    harness: harness,
    extra: [resumeArtProvider.overrideWith((ref, unit) async => stills[unit])],
  );
}
