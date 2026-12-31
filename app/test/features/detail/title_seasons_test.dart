import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/detail/title_seasons.dart';
import 'package:kolektaku/src/rust/dto/credits.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import 'detail_support.dart';

MediaSummaryDto _season(int id, {MediaKindDto kind = MediaKindDto.anime}) =>
    summary(id: id, title: 'Musim $id', year: 2010 + id, kind: kind);

RelationDto _link(String type, MediaSummaryDto media) =>
    RelationDto(relationType: type, media: media);

List<int> _ids(List<MediaSummaryDto> seasons) => [
  for (final season in seasons) season.id.toInt(),
];

void main() {
  test('the whole chain is listed before any season is opened', () {
    final open = detail(
      head: _season(2),
      relations: [_link('SEQUEL', _season(3)), _link('PREQUEL', _season(1))],
    );
    final chain = [for (var id = 1; id <= 6; id++) _season(id)];
    expect(_ids(titleSeasons([open], known: chain)), [1, 2, 3, 4, 5, 6]);
  });

  test('earlier and later seasons stand around the open one', () {
    final open = detail(
      head: _season(2),
      relations: [
        _link('SEQUEL', _season(3)),
        _link('PREQUEL', _season(1)),
        _link('SIDE_STORY', _season(9)),
        _link('SEQUEL', _season(8, kind: MediaKindDto.novel)),
      ],
    );
    expect(_ids(titleSeasons([open])), [1, 2, 3]);
  });

  test('a visited season adds its own neighbours once', () {
    final second = detail(
      head: _season(2),
      relations: [_link('SEQUEL', _season(3))],
    );
    final third = detail(
      head: _season(3),
      relations: [_link('PREQUEL', _season(2)), _link('SEQUEL', _season(4))],
    );
    expect(_ids(titleSeasons([second, third])), [2, 3, 4]);
  });

  test('a comic has no seasons', () {
    final comic = detail(head: _season(1, kind: MediaKindDto.manga));
    expect(titleSeasons([comic]), isEmpty);
  });

  test('the options carry the year and length when known', () {
    final options = titleSeasonOptions([
      _season(3),
      summary(year: null, units: null),
    ]);
    expect(options.first.label, 'Musim 3');
    expect(options.first.detail, '2013 · 1 eps');
    expect(options.last.detail, 'Belum tayang');
  });
}
