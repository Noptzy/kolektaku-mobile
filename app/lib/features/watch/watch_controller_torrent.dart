part of 'watch_controller.dart';

const _statusEvery = Duration(seconds: 1);

extension WatchTorrent on WatchController {
  Future<void> useTorrent(TorrentChoiceDto choice) async {
    final current = loaded;
    if (current == null) return;
    final position = session?.engine.snapshot.value.position;
    final generation = ++_generation;
    final gateway = torrentOffer.gateway;
    notice.value = preparingNotice(null);
    final timer = Timer.periodic(_statusEvery, (_) async {
      final status = await gateway.status();
      if (!_disposed && generation == _generation) {
        notice.value = preparingNotice(status);
      }
    });
    try {
      final playback = await gateway.start(choice, request.episode);
      if (generation != _generation) return;
      final next = torrentEpisode(
        playback: playback,
        choice: choice,
        unit: current.playback.unit,
        release: gateway.stop,
      );
      await _teardown();
      await _begin(next, position ?? Duration.zero, generation);
    } on Object catch (failure) {
      if (generation != _generation || _disposed) return;
      error = failure;
      _notify();
    } finally {
      timer.cancel();
      if (!_disposed) notice.value = null;
    }
  }
}
