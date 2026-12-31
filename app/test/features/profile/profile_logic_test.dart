import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/dto/profile.dart';

import '../detail/detail_support.dart';

AppearanceDto appearance(
  int id, {
  int? year,
  String? role,
  String? credit,
  List<String> characters = const [],
  List<VoicedCharacterDto> voiced = const [],
  String? format = 'TV',
}) {
  return AppearanceDto(
    media: summary(id: id, year: year, format: format, title: 'Judul $id'),
    role: role,
    characters: characters,
    voiced: voiced,
    credit: credit,
  );
}

void main() {
  test('a manga title keeps its kind for opening', () {
    final item = AppearanceDto(
      media: summary(kind: MediaKindDto.manga),
      characters: const [],
      voiced: const [],
    );
    expect(item.media.kind, MediaKindDto.manga);
  });
}
