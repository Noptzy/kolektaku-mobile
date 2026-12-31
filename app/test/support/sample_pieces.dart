import 'package:kolektaku/src/rust/dto/credits.dart';
import 'package:kolektaku/src/rust/dto/episodes.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/dto/standing.dart';

import 'design_sample.dart';

const sampleKinds = {
  'anime': MediaKindDto.anime,
  'comic': MediaKindDto.manga,
  'novel': MediaKindDto.novel,
};

const _formats = {'comic': 'MANGA', 'novel': 'NOVEL'};

BigInt sampleId(Object? raw) =>
    BigInt.parse('$raw'.replaceAll(RegExp('[^0-9]'), ''));

MediaSummaryDto sampleSummary(Json item) => MediaSummaryDto(
  id: sampleId(item['id']),
  kind: sampleKinds[item['kind'] ?? 'anime']!,
  titleRomaji: item['title'] as String,
  titleEnglish: item['titleEnglish'] as String?,
  titleNative: item['native'] as String?,
  synonyms: const [],
  coverUrl: (item['coverHd'] ?? item['cover']) as String?,
  format: item['format'] as String? ?? _formats[item['kind']],
  status: item['status'] as String?,
  year: item['year'] as int?,
  unitCount: item['episodes'] as int?,
  score: (item['score'] as num?)?.toDouble(),
  countryOfOrigin: 'JP',
  genres: [...(item['genres'] ?? const []) as List].cast(),
);

DateDto sampleDate(Object? raw) {
  final parts = '${raw ?? ''}'.split('-').map(int.tryParse).toList();
  return DateDto(
    year: parts.first,
    month: parts.elementAtOrNull(1),
    day: parts.elementAtOrNull(2),
  );
}

StandingDto? sampleStanding(String? rank) {
  if (rank == null) return null;
  final [place, board, span] = rank.split('|');
  return StandingDto(
    place: int.parse(place),
    board: board == 'paling populer'
        ? StandingBoardDto.popular
        : StandingBoardDto.rated,
    year: int.tryParse(span.split(' ').last),
  );
}

EpisodeInfoDto sampleEpisode(Json one) => EpisodeInfoDto(
  number: (one['number'] as num).toDouble(),
  title: one['title'] as String? ?? '',
  thumbnailUrl: one['image'] as String?,
  overview: one['story'] as String?,
  minutes: one['minutes'] as int?,
  airDay: one['day'] as int?,
  score: (one['score'] as num?)?.toDouble(),
);

CharacterDto sampleCharacter(Json one) => CharacterDto(
  id: sampleId(one['id']),
  name: one['name'] as String,
  imageUrl: one['image'] as String?,
  role: 'MAIN',
  voiceActors: [
    if (one['voice'] != null)
      VoiceActorDto(
        id: sampleId(one['voiceId'] ?? 1),
        name: one['voice'] as String,
        imageUrl: one['voiceImage'] as String?,
        language: 'Japanese',
      ),
  ],
);

List<Json> sampleList(Json item, String key) =>
    ((item[key] ?? const []) as List).cast<Json>();
