import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers/gateway_providers.dart';
import '../../../src/rust/dto/cards.dart';
import '../../../src/rust/dto/home.dart';
import '../../../src/rust/dto/media.dart';
import '../../../src/rust/dto/settings.dart';
import '../../films/film_home.dart';

const previewCoverCount = 7;

typedef PreviewCard = ({String title, String cover});

MediaKindDto? _kindOf(HomeFocusDto focus) => switch (focus) {
  HomeFocusDto.anime => MediaKindDto.anime,
  HomeFocusDto.manga => MediaKindDto.manga,
  HomeFocusDto.novel => MediaKindDto.novel,
  HomeFocusDto.film => null,
};

List<PreviewCard> _cardsIn(List<HomeSectionDto> sections) {
  final cards = <String, PreviewCard>{};
  for (final section in sections) {
    for (final card in section.cards) {
      final cover = card.coverUrl;
      if (cover == null || cover.isEmpty) continue;
      cards.putIfAbsent(cover, () => (title: card.title, cover: cover));
    }
  }
  return cards.values.take(previewCoverCount).toList();
}

final previewCardsProvider = FutureProvider.autoDispose
    .family<List<PreviewCard>, HomeFocusDto>((ref, focus) async {
      final kind = _kindOf(focus);
      if (kind == null) {
        if (!ref.exists(filmHomeProvider)) return const [];
        return _cardsIn((await ref.read(filmHomeProvider.future)).sections);
      }
      try {
        final stored = await ref
            .read(catalogGatewayProvider)
            .homeStored(kind, HomePartDto.top);
        return _cardsIn(stored?.sections ?? const []);
      } on Object {
        return const [];
      }
    });
