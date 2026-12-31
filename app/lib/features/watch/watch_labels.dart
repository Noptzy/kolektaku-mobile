import '../../src/rust/dto/films.dart';
import '../detail/episode_info_map.dart';
import 'episode_loader.dart';
import 'episodes_sheet.dart';
import 'server_choice.dart';
import 'watch_request.dart';
import 'torrent_offer.dart';

String unitTag(WatchRequest request, double current) {
  final film = request.film;
  final tag = episodeTag(request.kind, current);
  if (film == null) return tag;
  return switch (film.reference.kind) {
    FilmKindDto.movie => 'Film',
    FilmKindDto.series => 'Musim ${film.season}  ·  $tag',
  };
}

bool isMovie(WatchRequest request) =>
    request.film?.reference.kind == FilmKindDto.movie;

String unitName(WatchRequest request, double current) {
  if (isMovie(request)) return '';
  final episode = 'Episode ${numberBadge(current)}';
  final film = request.film;
  return film == null ? episode : 'Musim ${film.season} · $episode';
}

String playerLine(
  WatchRequest request,
  EpisodeInfos infos,
  double current, {
  int? year,
}) {
  final parts = [
    unitName(request, current),
    ?episodeName(infos, current),
  ].where((part) => part.isNotEmpty).join(' · ');
  return parts.isEmpty ? year?.toString() ?? '' : parts;
}

String? episodeName(EpisodeInfos infos, double current) {
  final named = infos[current]?.title.trim() ?? '';
  return named.isEmpty ? null : named;
}

typedef PlayingParts = ({String? source, String? server});

PlayingParts playingParts(LoadedEpisode? loaded, Map<String, String> sources) {
  if (loaded == null) return (source: null, server: null);
  final servers = loaded.playback.servers;
  final at = servers.indexWhere((server) => server.id == loaded.serverId);
  if (loaded.playback.source == torrentSource) {
    return (source: torrentName, server: at < 0 ? null : servers[at].label);
  }
  return (
    source: sources[loaded.playback.source],
    server: at < 0 ? null : serverLabel(servers, at),
  );
}

String? watchBackdrop(
  WatchRequest request,
  EpisodeInfos infos,
  double current,
) {
  final picture = infos[current]?.thumbnailUrl;
  if (picture != null && picture.isNotEmpty) return picture;
  return request.coverUrl;
}
