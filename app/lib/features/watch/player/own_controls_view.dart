import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../src/rust/dto/settings.dart';
import 'playback_engine.dart';
import 'player_overlays.dart';
import 'player_session.dart';
import 'subtitle_overlay.dart';
import 'translation_notice.dart';

const controlsLinger = Duration(seconds: 4);

class OwnControlsView extends StatefulWidget {
  const OwnControlsView({
    super.key,
    required this.session,
    required this.engine,
    required this.settings,
    required this.onFullscreen,
  });

  final PlayerSession session;
  final OwnControlsEngine engine;
  final SettingsDto settings;
  final VoidCallback onFullscreen;

  @override
  State<OwnControlsView> createState() => _OwnControlsViewState();
}

class _OwnControlsViewState extends State<OwnControlsView> {
  StreamSubscription<void>? _asks;
  Timer? _linger;
  bool _touched = false;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void didUpdateWidget(OwnControlsView old) {
    super.didUpdateWidget(old);
    if (old.engine != widget.engine) _listen();
  }

  void _listen() {
    _asks?.cancel();
    _asks = widget.engine.fullscreenAsks.listen((_) => widget.onFullscreen());
  }

  @override
  void dispose() {
    _asks?.cancel();
    _linger?.cancel();
    super.dispose();
  }

  void _touch() {
    _linger?.cancel();
    _linger = Timer(controlsLinger, () => setState(() => _touched = false));
    if (!_touched) setState(() => _touched = true);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Color(0xFF000000)),
        Listener(
          key: const Key('own-controls'),
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) => _touch(),
          child: widget.session.engine.view,
        ),
        ValueListenableBuilder<PlaybackSnapshot>(
          valueListenable: widget.session.engine.snapshot,
          builder: (context, snapshot, _) => SubtitleOverlay(
            session: widget.session,
            settings: widget.settings,
            lifted: _touched || !snapshot.playing,
          ),
        ),
        TranslationNotice(session: widget.session),
        _preparing(),
        _failure(),
      ],
    );
  }

  Widget _preparing() {
    return ValueListenableBuilder<PlaybackSnapshot>(
      valueListenable: widget.session.engine.snapshot,
      builder: (context, snapshot, _) =>
          snapshot.buffering && snapshot.duration == Duration.zero
          ? const IgnorePointer(child: BufferingBadge())
          : const SizedBox.shrink(),
    );
  }

  Widget _failure() {
    return ValueListenableBuilder<String?>(
      valueListenable: widget.session.failure,
      builder: (context, reason, _) => reason == null
          ? const SizedBox.shrink()
          : StatusPanel(
              message: 'Video gagal diputar',
              detail: reason,
              onRetry: widget.session.retry,
            ),
    );
  }
}
