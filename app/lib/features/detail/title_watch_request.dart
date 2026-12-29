import '../watch/watch_request.dart';
import 'detail_info.dart';
import 'detail_request.dart';

WatchRequest titleWatchRequest(
  DetailRequest request,
  DetailInfo info,
  double episode, {
  Duration? startAt,
  String? source,
}) => WatchRequest(
  reference: request.reference,
  kind: request.kind,
  title: info.title,
  episode: episode,
  coverUrl: info.coverUrl,
  startAt: startAt,
  preferredSource: source,
  expectedMinutes: info.isFilm ? info.durationMinutes : null,
  synopsis: info.synopsis,
);
