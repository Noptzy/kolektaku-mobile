import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers/art_providers.dart';
import '../../../src/rust/dto/credits.dart';
import '../../../src/rust/dto/media.dart';
import '../../detail/detail_providers.dart';
import '../../detail/detail_request.dart';
import '../../films/film_cards.dart';
import 'hero_item.dart';

typedef HeroPictures = ({String? cover, String? wide, bool waiting});

MediaDetailDto? _known(WidgetRef ref, HeroItem item) {
  final reference = item.card.reference;
  final kind = item.kind.media;
  if (kind == null || filmRefOf(reference) != null) return null;
  if (reference.kind == MediaRefKind.source) return null;
  final request = DetailRequest(kind: kind, reference: reference);
  return ref.watch(detailProvider(request)).value?.catalog?.detail;
}

HeroPictures heroPictures(WidgetRef ref, HeroItem item, {required bool wide}) {
  final card = item.card;
  final cover = card.coverHdUrl;
  if (!wide) {
    final sharp = cover ?? _known(ref, item)?.summary.coverHdUrl;
    return (cover: sharp ?? card.coverUrl, wide: null, waiting: false);
  }
  final art = item.hasArt
      ? ref.watch(titleArtProvider(card.reference))
      : const AsyncData(noArt);
  final waiting = art.isLoading && !art.hasValue;
  final found = art.value?.wides.firstOrNull ?? card.bannerUrl;
  final picture = found ?? (waiting ? null : _known(ref, item)?.bannerUrl);
  return (cover: cover ?? card.coverUrl, wide: picture, waiting: waiting);
}
