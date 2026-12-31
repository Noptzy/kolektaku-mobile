import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/page_cover.dart';
import 'mini/mini_player.dart';
import 'player/playback_engine.dart';
import 'watch_controller.dart';

class CoveredPause extends StatefulWidget {
  const CoveredPause({
    super.key,
    required this.controller,
    required this.child,
  });

  final WatchController controller;
  final Widget child;

  @override
  State<CoveredPause> createState() => _CoveredPauseState();
}

class _CoveredPauseState extends State<CoveredPause> {
  PlaybackEngine? _engine;
  MiniPlayer? _mini;
  ModalRoute<Object?>? _page;
  bool _covered = false;
  bool _interrupted = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_follow);
    _follow();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _mini = MiniPlayer.of(context);
    final page = ModalRoute.of(context);
    if (identical(page, _page)) return;
    _page?.animation?.removeStatusListener(_leave);
    _page = page;
    page?.animation?.addStatusListener(_leave);
  }

  void _leave(AnimationStatus status) {
    final leaving =
        status == AnimationStatus.reverse ||
        status == AnimationStatus.dismissed;
    if (leaving) _shrink();
  }

  bool _shrink() => _mini?.keep(widget.controller, _page) ?? false;

  void _follow() {
    final engine = widget.controller.session?.engine;
    if (identical(engine, _engine)) return;
    _engine?.snapshot.removeListener(_hush);
    _engine = engine;
    engine?.snapshot.addListener(_hush);
    _hush();
  }

  void _hush() {
    final engine = _engine;
    if (!_covered || engine == null || !engine.snapshot.value.playing) return;
    if (_mini?.keeps(widget.controller) ?? false) return;
    _interrupted = true;
    unawaited(engine.pause());
  }

  void _cover() {
    _covered = true;
    if (!_shrink()) _hush();
  }

  void _show() {
    _covered = false;
    _mini?.giveBack(widget.controller);
    if (!_interrupted) return;
    _interrupted = false;
    unawaited(_engine?.play());
  }

  @override
  void dispose() {
    _page?.animation?.removeStatusListener(_leave);
    widget.controller.removeListener(_follow);
    _engine?.snapshot.removeListener(_hush);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      PageCover(onCovered: _cover, onShown: _show, child: widget.child);
}
