import '../../../core/dates.dart';
import '../../../core/labels.dart';
import '../../../src/rust/dto/credits.dart';
import '../../../src/rust/dto/media.dart';
import '../../../src/rust/dto/standing.dart';
import '../release_note.dart';

enum FactKind { plain, format, status }

typedef TitleFact = ({String text, FactKind kind});

const _authorWords = ['story', 'original creator', 'author'];
const _artistRoles = {'art', 'illustration', 'illustrations'};
const _mostAuthors = 2;

bool _isAuthor(String role) {
  final plain = role.toLowerCase().split('(').first.trim();
  return _artistRoles.contains(plain) || _authorWords.any(plain.contains);
}

List<TitleFact> plainFacts(List<String?> words) => [
  for (final word in words)
    if (word != null && word.isNotEmpty) (text: word, kind: FactKind.plain),
];

String? unitAmount(int? count, MediaKindDto kind) => count == null || count < 1
    ? null
    : '$count ${kind == MediaKindDto.anime ? 'episode' : 'chapter'}';

String? shortStatus(String? status, MediaKindDto kind) =>
    switch (status?.toUpperCase()) {
      'RELEASING' => kind == MediaKindDto.anime ? 'Tayang' : 'Terbit',
      'NOT_YET_RELEASED' => 'Segera',
      'CANCELLED' => kind == MediaKindDto.anime ? 'Dibatalkan' : 'Batal',
      _ => statusLabel(status, kind),
    };

String? seasonName(String? season) => switch (season?.toUpperCase()) {
  'WINTER' => 'musim dingin',
  'SPRING' => 'musim semi',
  'SUMMER' => 'musim panas',
  'FALL' => 'musim gugur',
  _ => null,
};

String? standingLine(StandingDto? standing) {
  if (standing == null) return null;
  final board = switch (standing.board) {
    StandingBoardDto.popular => 'paling populer',
    StandingBoardDto.rated => 'skor tertinggi',
  };
  final year = standing.year;
  final season = seasonName(standing.season);
  final when = year == null
      ? 'sepanjang masa'
      : season == null
      ? 'tahun $year'
      : '$season $year';
  return 'Nomor ${standing.place} $board $when';
}

String? authorOf(List<StaffDto> staff, MediaKindDto kind) {
  if (kind == MediaKindDto.anime) return null;
  final names = <String>{
    for (final one in staff)
      if (_isAuthor(one.role)) one.name,
  };
  return names.isEmpty ? null : names.take(_mostAuthors).join(', ');
}

String? nextUpLine(NextAiringDto? airing) {
  if (airing == null) return null;
  final moment = DateTime.fromMillisecondsSinceEpoch(
    airing.airingAtSecs.toInt() * 1000,
  );
  return 'Episode ${airing.episode} tayang ${airingMoment(moment)}';
}

String? comingLine(String? status, DateDto? start, MediaKindDto kind) {
  final day = releaseDateLabel(start);
  if (day == null || !isUnreleased(status)) return null;
  return '${kind == MediaKindDto.anime ? 'Tayang' : 'Terbit'} $day';
}

String otherNames({
  required String title,
  required String? native,
  required String? english,
  required bool withLogo,
}) {
  if (withLogo) return [title, ?native].join(' · ');
  return {
    for (final name in [native, english])
      if (name != null &&
          name.isNotEmpty &&
          name.toLowerCase() != title.toLowerCase())
        name,
  }.join(' · ');
}
