import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/films/film_cards.dart';
import '../../src/rust/dto/art.dart';
import '../../src/rust/dto/media.dart';
import 'gateway_providers.dart';

const noArt = TitleArtDto(wides: [], posters: []);

final titleArtProvider = FutureProvider.family<TitleArtDto, MediaRefDto>((
  ref,
  reference,
) {
  final gateway = ref.watch(artGatewayProvider);
  final film = filmRefOf(reference);
  if (film != null) return gateway.ofFilm(film);
  if (reference.kind == MediaRefKind.source) return noArt;
  return gateway.ofAnime(reference.id);
});
