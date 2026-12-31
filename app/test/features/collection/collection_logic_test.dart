import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/title_kind.dart';
import 'package:kolektaku/features/collection/collection_logic.dart';
import 'package:kolektaku/src/rust/dto/library.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/widgets/media_meta.dart';

import '../../features/detail/detail_support.dart';

ProgressDto progress({
  MediaKindDto kind = MediaKindDto.anime,
  double unit = 3,
  double position = 600,
  double length = 1200,
  bool completed = false,
}) {
  return ProgressDto(
    reference: ref(7),
    kind: kind,
    unitNumber: unit,
    title: 'Judul',
    position: position,
    length: length,
    updatedAtSecs: BigInt.zero,
    completed: completed,
  );
}

void main() {
  test('a favorite becomes a card with its own title and cover', () {
    final card = favoriteCard(
      FavoriteDto(
        reference: ref(9),
        kind: MediaKindDto.anime,
        title: 'Favorit',
        coverUrl: 'https://img.test/c.jpg',
        addedAtSecs: BigInt.zero,
      ),
    );
    expect(card.title, 'Favorit');
    expect(card.coverUrl, 'https://img.test/c.jpg');
    expect(card.reference, ref(9));
  });

  test('a favorite keeps its score, year and format on the card', () {
    final card = favoriteCard(
      FavoriteDto(
        reference: ref(9),
        kind: MediaKindDto.manga,
        title: 'Komik',
        score: 8,
        year: 2018,
        format: 'MANGA',
        addedAtSecs: BigInt.zero,
      ),
    );
    expect(card.score, 8);
    expect(mediaMeta(card), '2018 · Komik');
  });

  test('a favorite saved before those were kept still names its kind', () {
    final card = favoriteCard(
      FavoriteDto(
        reference: ref(9),
        kind: MediaKindDto.novel,
        title: 'Lama',
        addedAtSecs: BigInt.zero,
      ),
    );
    expect(mediaMeta(card), 'Novel');
  });

  test('the row keeps only the latest entry of every title', () {
    final latest = latestPerTitle([
      progress(unit: 4),
      progress(unit: 3),
      progress(kind: MediaKindDto.manga),
    ]);
    expect([for (final item in latest) item.unitNumber], [4, 3]);
    expect(latest.last.kind, MediaKindDto.manga);
  });

  test('clearing names the kind it clears', () {
    expect(clearHistoryMessage(TitleKind.manga), contains('komik'));
    expect(clearHistoryMessage(null), isNot(contains('komik')));
  });
}
