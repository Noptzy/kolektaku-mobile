import 'package:kolektaku/data/gateways/film_gateway.dart';
import 'package:kolektaku/src/rust/dto/cues.dart';
import 'package:kolektaku/src/rust/dto/embed.dart';
import 'package:kolektaku/src/rust/dto/film_detail.dart';
import 'package:kolektaku/src/rust/dto/film_facts.dart';
import 'package:kolektaku/src/rust/dto/film_profile.dart';
import 'package:kolektaku/src/rust/dto/films.dart';
import 'package:kolektaku/src/rust/dto/stream_extras.dart';

const dune = FilmRefDto(kind: FilmKindDto.movie, id: 693134);
const breakingBad = FilmRefDto(kind: FilmKindDto.series, id: 1396);

const noFacts = FilmFactsDto(
  crew: [],
  firms: [],
  makers: [],
  networks: [],
  studios: [],
  countries: [],
);

FilmCardDto filmNamed(String title, FilmRefDto reference) => FilmCardDto(
  reference: reference,
  title: title,
  year: 2024,
  score: 8.1,
  genres: const [],
);

FilmProgressDto watchedFilm(
  FilmRefDto reference, {
  int season = 0,
  int episode = 0,
  double position = 600,
  bool finished = false,
  int updated = 0,
}) => FilmProgressDto(
  target: FilmTargetDto(reference: reference, season: season, episode: episode),
  title: 'Judul tersimpan',
  positionSecs: position,
  lengthSecs: 6000,
  finished: finished,
  updatedAtSecs: BigInt.from(updated),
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
  FilmFactsDto facts = noFacts;
  List<CastMemberDto> cast = const [];
  List<FilmCardDto> related = const [];
  List<SubtitleDto> ownSubtitles = const [];
  List<SubtitleDto> spareSubtitles = const [];
  List<FilmProgressDto> watched = [];
  final List<BrowseCall> browsed = [];
  final List<FilmTargetDto> opened = [];
  final List<int> attempts = [];
  final List<FilmProgressDto> saved = [];
  final List<FilmRefDto> forgotten = [];
  final List<int> seasonsAsked = [];
  final List<(FilmMakerKindDto, int)> makersAsked = [];
  FilmProfileDto? makerResult;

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
      facts: facts,
      cast: cast,
      related: related,
      links: const [],
    );
  }

  @override
  Future<List<FilmEpisodeDto>> episodes(int series, int season) async {
    seasonsAsked.add(season);
    return episodeList;
  }

  @override
  Future<FilmProfileDto> maker(FilmMakerKindDto kind, BigInt id) async {
    makersAsked.add((kind, id.toInt()));
    _check();
    return makerResult!;
  }

  @override
  Future<EmbedPlaybackDto> open(FilmTargetDto target, int attempt) async {
    attempts.add(attempt);
    opened.add(target);
    final problem = openError;
    if (problem != null) throw problem;
    return EmbedPlaybackDto(
      html: '<html></html>',
      allowedHosts: const ['player.test'],
      frameScript: 'dress()',
      subtitles: ownSubtitles,
    );
  }

  @override
  Future<List<SubtitleDto>> subtitles(FilmTargetDto target) async =>
      spareSubtitles;

  @override
  Future<List<List<CueDto>>> subtitleVersions(
    FilmTargetDto target,
    String language,
    List<CueDto> shown,
  ) async => const [];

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

  @override
  Future<List<FilmProgressDto>> history() async => watched;

  @override
  Future<void> remove(FilmTargetDto target) async => watched = [
    for (final entry in watched)
      if (entry.target != target) entry,
  ];

  @override
  Future<void> clearHistory() async => watched = [];
}
