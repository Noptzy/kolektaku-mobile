import '../../core/title_kind.dart';
import '../../src/rust/dto/cards.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../films/film_cards.dart';
import '../offline/offline_titles.dart';

MediaCardDto favoriteCard(FavoriteDto favorite) {
  return MediaCardDto(
    reference: favorite.reference,
    title: favorite.title,
    coverUrl: favorite.coverUrl,
    score: favorite.score,
    year: favorite.year,
    format: favorite.format,
    latestLabel: titleKindLabel(kindOfTitle(favorite.kind, favorite.reference)),
    genres: const [],
    limited: false,
    sources: const [],
  );
}

MediaCardDto downloadedCard(OfflineShelf shelf) => MediaCardDto(
  reference: shelf.reference,
  title: shelf.title,
  coverUrl: shelf.coverUrl,
  latestLabel: '${shelf.episodes.length} episode tersimpan',
  genres: const [],
  limited: false,
  sources: const [],
);

TitleKind kindOfTitle(MediaKindDto kind, MediaRefDto reference) =>
    filmRefOf(reference) == null ? titleKindOf(kind) : TitleKind.film;

String kindScopeLabel(TitleKind? kind) => switch (kind) {
  null => 'Semua',
  TitleKind.film => 'Film & series',
  _ => titleKindLabel(kind),
};

String clearHistoryMessage(TitleKind? kind) {
  final named = kind == null ? '' : ' ${kindScopeLabel(kind).toLowerCase()}';
  return 'Seluruh riwayat$named akan dihapus dan tidak bisa dikembalikan.';
}

List<ProgressDto> latestPerTitle(List<ProgressDto> items) {
  final seen = <(MediaKindDto, Object)>{};
  return [
    for (final item in items)
      if (seen.add((item.kind, filmRefOf(item.reference) ?? item.reference)))
        item,
  ];
}
