import '../../data/gateways/film_gateway.dart';
import '../../src/rust/dto/film_detail.dart';
import '../watch/watch_progress.dart';
import '../watch/watch_request.dart';
import 'film_loader.dart';

const _minimumResumeSecs = 5;

class FilmWatchProgress implements WatchProgress {
  const FilmWatchProgress(this.gateway);

  final FilmGateway gateway;

  @override
  Future<Duration?> resumeAt(WatchRequest request) async {
    final target = filmTarget(request.film!, request.episode);
    final watched = await gateway.progressOf(target.reference);
    final saved = watched.where((entry) => entry.target == target).firstOrNull;
    if (saved == null || saved.finished) return null;
    if (saved.positionSecs < _minimumResumeSecs) return null;
    return Duration(milliseconds: (saved.positionSecs * 1000).round());
  }

  @override
  Future<void> save(WatchRequest request, Duration position, Duration length) {
    return gateway.saveProgress(
      FilmProgressDto(
        target: filmTarget(request.film!, request.episode),
        title: request.title,
        posterUrl: request.coverUrl,
        positionSecs: position.inMilliseconds / 1000,
        lengthSecs: length.inMilliseconds / 1000,
        finished: false,
        updatedAtSecs: BigInt.zero,
      ),
    );
  }
}
