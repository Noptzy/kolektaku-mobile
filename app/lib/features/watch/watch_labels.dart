import '../detail/episode_info_map.dart';
import 'episode_loader.dart';
import 'episodes_sheet.dart';
import 'server_choice.dart';
import 'watch_request.dart';
import 'torrent_offer.dart';

String watchTitle(WatchRequest request, double current) {
  final tag = episodeTag(request.kind, current);
  return '${request.title}  ·  $tag';
}

String? episodeName(EpisodeInfos infos, double current) {
  final named = infos[current]?.title.trim() ?? '';
  return named.isEmpty ? null : named;
}

String watchEpisodeLine(
  WatchRequest request,
  EpisodeInfos infos,
  double current,
) {
  final tag = episodeTag(request.kind, current);
  final name = episodeName(infos, current);
  return name == null ? tag : '$tag  ·  $name';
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
