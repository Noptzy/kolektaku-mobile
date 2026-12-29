import 'package:kolektaku/data/gateways/film_gateway.dart';
import 'package:kolektaku/src/rust/dto/film_detail.dart';
import 'package:kolektaku/src/rust/dto/films.dart';
import 'package:kolektaku/src/rust/dto/stream_extras.dart';

const dune = FilmRefDto(kind: FilmKindDto.movie, id: 693134);
const breakingBad = FilmRefDto(kind: FilmKindDto.series, id: 1396);

FilmCardDto filmNamed(String title, FilmRefDto reference) =>
    FilmCardDto(reference: reference, title: title, year: 2024, score: 8.1);

FilmProgressDto watchedFilm(
  FilmRefDto reference, {
  int season = 0,
  int episode = 0,
  double position = 600,
  bool finished = false,
}) => FilmProgressDto(
  target: FilmTargetDto(reference: reference, season: season, episode: episode),
  title: 'Judul tersimpan',
  positionSecs: position,
  lengthSecs: 6000,
  finished: finished,
);

typedef BrowseCall = ({
  FilmKindDto kind,
  FilmShelfDto shelf,
  String query,
  int page,
});

class FakeFilmGateway implements FilmGateway {
  List<FilmCardDto> cards = const [];
  FilmKindDto? onlyKind;
  bool hasNext = false;
  Object? error;
  Object? openError;
  List<FilmSeasonDto> seasons = const [];
  List<FilmEpisodeDto> episodeList = const [];
  List<SubtitleDto> subtitles = const [];
  List<FilmProgressDto> watched = [];
  final List<BrowseCall> browsed = [];
  final List<FilmTargetDto> opened = [];
  final List<FilmProgressDto> saved = [];
  final List<FilmRefDto> forgotten = [];
  final List<int> seasonsAsked = [];

  void _check() {
    final problem = error;
    if (problem != null) throw problem;
  }

  @override
  Future<FilmPageDto> browse(
    FilmKindDto kind,
    FilmShelfDto shelf,
    String query,
    int page,
  ) async {
    browsed.add((kind: kind, shelf: shelf, query: query, page: page));
    _check();
    if (onlyKind != null && onlyKind != kind) {
      return const FilmPageDto(cards: [], hasNext: false);
    }
    return FilmPageDto(cards: cards, hasNext: hasNext);
  }

  @override
  Future<FilmDetailDto> detail(FilmRefDto reference) async {
    _check();
    return FilmDetailDto(
      card: filmNamed('Dune: Part Two', reference),
      overview: 'Paul Atreides bersatu dengan kaum Fremen.',
      genres: const ['Petualangan'],
      minutes: 167,
      seasons: seasons,
    );
  }

  @override
  Future<List<FilmEpisodeDto>> episodes(int series, int season) async {
    seasonsAsked.add(season);
    return episodeList;
  }

  @override
  Future<FilmPlaybackDto> open(FilmTargetDto target) async {
    opened.add(target);
    final problem = openError;
    if (problem != null) throw problem;
    return FilmPlaybackDto(
      html: '<html></html>',
      allowedHost: 'player.test',
      frameScript: 'dress()',
      subtitles: subtitles,
    );
  }

  @override
  Future<void> saveProgress(FilmProgressDto progress) async =>
      saved.add(progress);

  @override
  Future<List<FilmProgressDto>> progressOf(FilmRefDto reference) async => [
    for (final entry in watched)
      if (entry.target.reference == reference) entry,
  ];

  @override
  Future<List<FilmProgressDto>> waiting() async => watched;

  @override
  Future<void> forget(FilmRefDto reference) async {
    forgotten.add(reference);
    watched = [
      for (final entry in watched)
        if (entry.target.reference != reference) entry,
    ];
  }
}
