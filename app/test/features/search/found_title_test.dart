import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/title_kind.dart';
import 'package:kolektaku/features/search/found_title.dart';
import 'package:kolektaku/features/search/title_grid.dart';
import 'package:kolektaku/src/rust/dto/cards.dart';

import 'search_support.dart';

HomeDto _home(Map<String, List<int>> sections) => HomeDto(
  sections: [
    for (final MapEntry(key: id, value: ids) in sections.entries)
      HomeSectionDto(id: id, cards: [for (final one in ids) card(one)]),
  ],
  notices: const [],
);

List<String> _names(List<FoundTitle> found) => [
  for (final one in found) '${one.kind.name}-${one.card.reference.id}',
];

void main() {
  test('kinds take turns and prefer their popular shelf', () {
    final found = browseEverything({
      TitleKind.anime: _home({
        'trending': [1, 2],
        'popular': [3, 4],
      }),
      TitleKind.manga: _home({
        'trending': [5],
      }),
    });
    expect(_names(found), ['anime-3', 'manga-5', 'anime-4']);
  });

  test('the mix stops at the browse count', () {
    final found = browseEverything({
      TitleKind.anime: _home({
        'popular': [for (var one = 0; one < 40; one++) one],
      }),
    });
    expect(found, hasLength(browseCount));
  });

  test('one kind lists every shelf without repeats', () {
    final home = _home({
      'trending': [1, 2],
      'popular': [2, 3],
    });
    expect(_names(browseOf(TitleKind.novel, home)), [
      'novel-1',
      'novel-2',
      'novel-3',
    ]);
  });

  test('the count says when more titles are waiting', () {
    expect(countTitle(12, more: false), '12 judul');
    expect(countTitle(20, more: true), '20+ judul');
  });
}
