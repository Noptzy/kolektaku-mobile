part of 'watch_controller.dart';

const _statusEvery = Duration(seconds: 1);

Object? _torrentOwner;

Future<void> _releaseTorrent(TorrentGateway gateway, Object owner) async {
  if (!identical(_torrentOwner, owner)) return;
  _torrentOwner = null;
  await gateway.stop();
}

extension WatchTorrent on WatchController {
  Future<void> useTorrent(TorrentChoiceDto choice) async {
    final unit = loaded?.playback.unit ?? torrentUnit(units, request.episode);
    final position = session?.engine.snapshot.value.position;
    final generation = ++_generation;
    final gateway = torrentOffer.gateway;
    final owner = Object();
    _torrentOwner = owner;
    bool stale() => _disposed || generation != _generation;
    notice.value = preparingNotice(null);
    final timer = Timer.periodic(_statusEvery, (timer) async {
      if (stale()) {
        timer.cancel();
        await _releaseTorrent(gateway, owner);
        return;
      }
      final status = await gateway.status();
      if (!stale()) notice.value = preparingNotice(status);
    });
    try {
      final playback = await gateway.start(choice, request.episode);
      if (stale()) {
        await _releaseTorrent(gateway, owner);
        return;
      }
      final next = torrentEpisode(
        playback: playback,
        choice: choice,
        unit: unit,
        release: () => _releaseTorrent(gateway, owner),
      );
      await _teardown();
      await _begin(next, position ?? Duration.zero, generation);
    } on Object catch (failure) {
      if (stale()) return;
      error = failure;
      _notify();
    } finally {
      timer.cancel();
      if (!_disposed) notice.value = null;
    }
  }
}
