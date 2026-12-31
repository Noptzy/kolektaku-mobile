import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers/gateway_providers.dart';
import '../../../src/rust/dto/cards.dart';
import '../../../src/rust/dto/home.dart';
import '../../../src/rust/dto/media.dart';
import '../../../src/rust/dto/settings.dart';
import '../../films/film_home.dart';

const previewCoverCount = 7;

MediaKindDto? _kindOf(HomeFocusDto focus) => switch (focus) {
  HomeFocusDto.anime => MediaKindDto.anime,
  HomeFocusDto.manga => MediaKindDto.manga,
  HomeFocusDto.novel => MediaKindDto.novel,
  HomeFocusDto.film => null,
};

List<String> _coversIn(List<HomeSectionDto> sections) {
  final covers = {
    for (final section in sections)
      for (final card in section.cards)
        if (card.coverUrl case final cover? when cover.isNotEmpty) cover,
  };
  return covers.take(previewCoverCount).toList();
}

final previewCoversProvider = FutureProvider.autoDispose
    .family<List<String>, HomeFocusDto>((ref, focus) async {
      final kind = _kindOf(focus);
      if (kind == null) {
        if (!ref.exists(filmHomeProvider)) return const [];
        return _coversIn((await ref.read(filmHomeProvider.future)).sections);
      }
      try {
        final stored = await ref
            .read(catalogGatewayProvider)
            .homeStored(kind, HomePartDto.top);
        return _coversIn(stored?.sections ?? const []);
      } on Object {
        return const [];
      }
    });
