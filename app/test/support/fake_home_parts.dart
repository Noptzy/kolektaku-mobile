import 'package:kolektaku/src/rust/dto/cards.dart';
import 'package:kolektaku/src/rust/dto/home.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

const _topSections = {
  'trending',
  'top_rated',
  'new_week',
  'finished_week',
  'returning',
};
const _restSections = {'seasonal', 'popular'};

bool _belongs(MediaKindDto kind, HomePartDto part, String section) {
  if (section == 'latest') return part == HomePartDto.latest;
  if (kind == MediaKindDto.novel) return part == HomePartDto.top;
  return switch (part) {
    HomePartDto.top => _topSections.contains(section),
    HomePartDto.rest => _restSections.contains(section),
    HomePartDto.latest => false,
  };
}

HomePartOutcomeDto partOfHome(
  HomeDto whole,
  MediaKindDto kind,
  HomePartDto part, {
  required bool fresh,
  int fetchedAtSecs = 1000,
}) {
  return HomePartOutcomeDto(
    sections: [
      for (final section in whole.sections)
        if (_belongs(kind, part, section.id)) section,
    ],
    notices: part == HomePartDto.top ? whole.notices : const [],
    fetchedAtSecs: BigInt.from(fetchedAtSecs),
    fresh: fresh,
  );
}
