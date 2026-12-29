import '../src/rust/dto/media.dart';
import '../src/rust/dto/settings.dart';
import 'kind_names.dart';

enum TitleKind {
  anime(MediaKindDto.anime),
  manga(MediaKindDto.manga),
  novel(MediaKindDto.novel),
  film(null);

  const TitleKind(this.media);

  final MediaKindDto? media;
}

TitleKind titleKindOf(MediaKindDto kind) => switch (kind) {
  MediaKindDto.anime => TitleKind.anime,
  MediaKindDto.manga => TitleKind.manga,
  MediaKindDto.novel => TitleKind.novel,
};

String titleKindLabel(TitleKind kind) {
  final media = kind.media;
  return media == null ? 'Film' : kindTitle(media);
}

TitleKind focusKind(HomeFocusDto focus) => switch (focus) {
  HomeFocusDto.anime => TitleKind.anime,
  HomeFocusDto.manga => TitleKind.manga,
  HomeFocusDto.novel => TitleKind.novel,
  HomeFocusDto.film => TitleKind.film,
};
