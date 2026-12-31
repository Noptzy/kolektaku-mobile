import '../../src/rust/dto/profile.dart';

const mostKnown = 3;
const _fewestKnown = 4;

List<AppearanceDto> bestOf(List<AppearanceDto> items) {
  final pictured = [
    for (final item in items)
      if ((item.bannerUrl ?? '').isNotEmpty) item,
  ];
  final order = {for (final (index, item) in pictured.indexed) item: index};
  pictured.sort((one, two) {
    final byScore = (two.media.score ?? 0).compareTo(one.media.score ?? 0);
    return byScore != 0 ? byScore : order[one]!.compareTo(order[two]!);
  });
  final seen = <String>{};
  return [
    for (final item in pictured)
      if (seen.add(item.bannerUrl!)) item,
  ];
}

List<AppearanceDto> bestKnown(List<AppearanceDto> best) =>
    best.length < _fewestKnown ? const [] : best.take(mostKnown).toList();

String? briefOf(ProfileKindDto kind, List<AppearanceDto> items) {
  final dated = [
    for (final item in items)
      if (item.media.year != null) item.media,
  ];
  if (dated.isEmpty) return null;
  final deed = kind == ProfileKindDto.character ? 'Muncul di' : 'Terlibat di';
  final oldest = dated.reduce((one, two) => two.year! < one.year! ? two : one);
  final titles = {for (final item in items) item.media.id}.length;
  return titles > 1
      ? '$deed $titles judul sejak ${oldest.year}, '
            'dimulai dari ${oldest.titleRomaji}.'
      : '$deed ${oldest.titleRomaji} (${oldest.year}).';
}
