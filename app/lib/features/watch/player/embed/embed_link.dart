import 'dart:async';
import 'dart:convert';

import 'embed_event.dart';
import 'embed_motion.dart';

typedef RunScript = Future<void> Function(String script);

class EmbedLink {
  EmbedLink({required this.onEvent, required this.onBroken});

  final void Function(EmbedEvent event) onEvent;
  final void Function() onBroken;
  final EmbedMotion motion = EmbedMotion();
  final Completer<RunScript> _page = Completer();

  void attach(RunScript run) {
    if (!_page.isCompleted) _page.complete(run);
  }

  Future<void> _run(String script) async => (await _page.future)(script);

  Future<void> open(Duration at) => _run('window.embed.open(${at.inSeconds})');

  Future<void> play() {
    motion.held = false;
    return _run('window.embed.play()');
  }

  Future<void> pause() {
    motion.held = true;
    return _run('window.embed.pause()');
  }

  Future<void> speed(double rate) => _run('window.embed.speed($rate)');

  Future<void> quality(String? height) => _run('window.embed.quality($height)');

  Future<void> subtitle(String label) =>
      _run('window.embed.subtitle?.(${jsonEncode(label)})');

  Future<void> seek(Duration at) =>
      _run('window.embed.seek(${at.inMilliseconds / 1000})');
}
