import 'dart:convert';
import 'dart:io';

import 'package:kolektaku/src/rust/dto/films.dart';
import 'package:kolektaku/src/rust/dto/schedule.dart';

import 'design_sample.dart';

final sampleNow = DateTime(2026, 12, 30, 18);

ScheduledTitleDto _title(Json item) {
  final id = int.parse((item['id'] as String).replaceAll(RegExp('[^0-9]'), ''));
  final kind = switch (item['kind']) {
    'series' => FilmKindDto.series,
    'film' => FilmKindDto.movie,
    _ => null,
  };
  final score = (item['score'] as num?)?.toDouble();
  final wide = item['banner'] as String?;
  final loose = item['loose'] as bool;
  final at = DateTime.fromMillisecondsSinceEpoch(item['at'] as int);
  final day = DateTime.utc(at.year, at.month, at.day);
  return ScheduledTitleDto(
    anime: kind == null ? BigInt.from(id) : null,
    film: kind == null ? null : FilmRefDto(kind: kind, id: id),
    title: item['title'] as String,
    coverUrl: item['cover'] as String?,
    wideUrl: wide == null || wide.isEmpty ? null : wide,
    synopsis: item['synopsis'] as String?,
    genres: [...item['genres'] as List].cast(),
    format: item['format'] as String?,
    score: score == null || score <= 0 ? null : score,
    atSecs: (loose ? day : at).millisecondsSinceEpoch ~/ 1000,
    timed: !loose,
    season: item['part'] as int?,
    episode: item['number'] as int?,
    lastEpisode: item['till'] as int?,
    episodeName: item['name'] as String?,
  );
}

List<ScheduledTitleDto> sampleSchedule() => [
  for (final item in jsonDecode(
    File('$sampleFolder/jadwal.json').readAsStringSync(),
  ) as List)
    _title(item as Json),
];
