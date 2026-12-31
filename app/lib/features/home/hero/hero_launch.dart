import '../../../core/routes.dart';
import '../../../src/rust/dto/films.dart';
import '../../../src/rust/dto/media.dart';
import '../../collection/history_launch.dart';
import '../../films/film_cards.dart';
import '../../films/film_progress.dart';
import '../../watch/watch_request.dart';
import 'hero_item.dart';

typedef HeroLaunch = ({String route, Object extra});

HeroLaunch? heroLaunch(HeroItem item) {
  final started = item.progress;
  if (started != null) {
    return (route: historyRoute(started), extra: historyRequest(started));
  }
  final card = item.card;
  if (item.isBook || item.waits) return null;
  final film = filmRefOf(card.reference);
  if (film == null) {
    return (
      route: Routes.watch,
      extra: WatchRequest(
        reference: card.reference,
        kind: MediaKindDto.anime,
        title: card.title,
        episode: 1,
        coverUrl: card.coverUrl,
        synopsis: card.synopsis,
      ),
    );
  }
  final part = film.kind == FilmKindDto.series ? 1 : 0;
  return (
    route: Routes.filmWatch,
    extra: filmWatchRequest(
      FilmTargetDto(reference: film, season: part, episode: part),
      title: card.title,
      coverUrl: card.coverUrl,
      synopsis: card.synopsis,
    ),
  );
}
