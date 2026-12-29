import '../../core/title_kind.dart';
import '../../src/rust/dto/cards.dart';
import '../../src/rust/dto/library.dart';

MediaCardDto favoriteCard(FavoriteDto favorite) {
  return MediaCardDto(
    reference: favorite.reference,
    title: favorite.title,
    coverUrl: favorite.coverUrl,
    genres: const [],
    limited: false,
    sources: const [],
  );
}

double? historyFraction(ProgressDto progress) {
  if (progress.completed || progress.length <= 0) return null;
  return (progress.position / progress.length).clamp(0.0, 1.0);
}

bool isWatched(TitleKind kind) =>
    kind == TitleKind.anime || kind == TitleKind.film;

String kindScopeLabel(TitleKind? kind) => switch (kind) {
  null => 'Semua',
  TitleKind.film => 'Film & series',
  _ => titleKindLabel(kind),
};

String waitingTitle(TitleKind? kind) => switch (kind) {
  null => 'Lanjutkan',
  _ when isWatched(kind) => 'Lanjut nonton',
  _ => 'Lanjut baca',
};

String emptyFavorites(TitleKind? kind) {
  final named = kind == null ? '' : '${titleKindLabel(kind).toLowerCase()} ';
  return 'Belum ada ${named}favorit. Ketuk ikon hati di halaman detail.';
}

String emptyHistory(TitleKind? kind, {bool filtered = false}) {
  if (filtered) return 'Tidak ada riwayat yang cocok dengan filter ini.';
  return switch (kind) {
    null => 'Belum ada yang ditonton atau dibaca.',
    _ when isWatched(kind) => 'Belum ada yang ditonton.',
    _ => 'Belum ada yang dibaca.',
  };
}

String clearHistoryMessage(TitleKind? kind) {
  final named = kind == null ? '' : ' ${kindScopeLabel(kind).toLowerCase()}';
  return 'Seluruh riwayat$named akan dihapus dan tidak bisa dikembalikan.';
}
