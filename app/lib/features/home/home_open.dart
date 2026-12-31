import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes.dart';
import '../../src/rust/dto/films.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../collection/history_launch.dart';
import '../detail/detail_request.dart';
import '../films/film_cards.dart';
import '../search/search_seed.dart';
import 'hero/hero_item.dart';
import 'hero/hero_launch.dart';
import 'home_actions.dart';

HomeActions homeActions(
  BuildContext context,
  WidgetRef ref, {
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

  Future<void> play(HeroItem item) async {
    final launch = heroLaunch(item);
    if (launch == null) return openAny(item.kind.media, item.card.reference);
    await context.push(launch.route, extra: launch.extra);
    onReturn();
  }

  Future<void> resume(ProgressDto progress) async {
    await context.push(historyRoute(progress), extra: historyRequest(progress));
    onReturn();
  }

  return HomeActions(
    onPlay: play,
    onOpen: (kind, card) => openAny(kind.media, card.reference),
    onResume: resume,
    onTitle: (progress) => openAny(progress.kind, progress.reference),
    onAll: (scope) => openSearchWith(context, ref, SearchSeed.kindOnly(scope)),
  );
}
