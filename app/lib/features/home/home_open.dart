import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes.dart';
import '../../src/rust/dto/films.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import '../detail/detail_request.dart';
import '../films/film_cards.dart';
import 'home_actions.dart';

HomeActions homeActions(
  BuildContext context, {
  required VoidCallback onReturn,
}) {
  Future<void> open(MediaKindDto kind, MediaRefDto reference) async {
    await context.push(
      Routes.detail,
      extra: DetailRequest(kind: kind, reference: reference),
    );
    onReturn();
  }

  Future<void> openFilm(FilmRefDto film) async {
    await context.push(Routes.film, extra: film);
    onReturn();
  }

  void openAny(MediaKindDto? kind, MediaRefDto reference) {
    final film = filmRefOf(reference);
    if (film != null) {
      openFilm(film);
    } else if (kind != null) {
      open(kind, reference);
    }
  }

  return HomeActions(
    onOpen: (kind, card) => openAny(kind.media, card.reference),
    onResume: (ProgressDto progress) =>
        openAny(progress.kind, progress.reference),
    onGenre: (kind, GenreDto genre) =>
        context.push(Routes.genre, extra: (kind: kind, genre: genre)),
    onAllGenres: (kind) => context.push(Routes.genres, extra: kind),
  );
}
