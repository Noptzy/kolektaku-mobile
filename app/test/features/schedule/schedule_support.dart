import 'package:kolektaku/src/rust/dto/films.dart';
import 'package:kolektaku/src/rust/dto/schedule.dart';

final wednesday = DateTime(2026, 12, 30, 20);

int _localSecs(DateTime moment) => moment.millisecondsSinceEpoch ~/ 1000;

int _daySecs(DateTime day) =>
    DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/ 1000;

ScheduledTitleDto anime(
  int id,
  DateTime at, {
  String? name,
  int? episode = 13,
  String? synopsis,
}) => ScheduledTitleDto(
  anime: BigInt.from(id),
  title: name ?? 'Anime $id',
  synopsis: synopsis,
  genres: const ['Action'],
  format: 'TV',
  atSecs: _localSecs(at),
  timed: true,
  episode: episode,
);

ScheduledTitleDto series(
  int id,
  DateTime day, {
  int? season = 2,
  int? episode = 5,
  int? last,
  String? episodeName,
}) => ScheduledTitleDto(
  film: FilmRefDto(kind: FilmKindDto.series, id: id),
  title: 'Series $id',
  genres: const [],
  atSecs: _daySecs(day),
  timed: false,
  season: season,
  episode: episode,
  lastEpisode: last,
  episodeName: episodeName,
);

ScheduledTitleDto movie(int id, DateTime day) => ScheduledTitleDto(
  film: FilmRefDto(kind: FilmKindDto.movie, id: id),
  title: 'Film $id',
  genres: const [],
  atSecs: _daySecs(day),
  timed: false,
);
