import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../../platform/pip.dart';
import '../../../platform/screen_awake.dart';
import '../awake_guard.dart';
import '../watch_controller.dart';
import '../watch_request.dart';

class MiniPlayer extends ChangeNotifier {
  MiniPlayer({required this.pip, required ScreenAwake awake})
    : awake = AwakeGuard(awake);

  final PipHost pip;
  final AwakeGuard awake;
  WatchController? _kept;
  WatchController? _shown;
  ModalRoute<Object?>? _page;
  bool _owned = false;
  bool _closed = false;

  static MiniPlayer? of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<MiniPlayerScope>()?.player;

  WatchController? get shown => _shown;

  ModalRoute<Object?>? get page => _page;

  bool keeps(WatchController controller) => identical(controller, _kept);

  bool shows(WatchController controller) => identical(controller, _shown);

  bool keep(WatchController controller, ModalRoute<Object?>? page) {
    if (identical(controller, _kept)) return true;
    if (_closed || !controller.isPlaying) return false;
    if (_kept != null) close();
    _kept = controller;
    _page = page;
    _follow();
    return true;
  }

  void giveBack(WatchController controller) {
    if (!identical(controller, _kept) || _owned) return;
    _forget();
  }

  bool adopt(WatchController controller) {
    if (!identical(controller, _kept)) return false;
    _owned = true;
    _page = null;
    return true;
  }

  WatchController? take(WatchRequest request) {
    final kept = _kept;
    if (kept == null) return null;
    if (!_owned || !identical(kept.request, request)) {
      close();
      return null;
    }
    _forget();
    return kept;
  }

  void close() {
    final kept = _kept;
    if (kept == null) return;
    final owned = _owned;
    _forget();
    if (!owned) {
      final engine = kept.session?.engine;
      return _soon(() => unawaited(engine?.pause()));
    }
    awake.follow(null);
    _soon(kept.dispose);
  }

  void _forget() {
    _kept = null;
    _page = null;
    _owned = false;
    _follow();
  }

  void _follow() => _soon(() {
    if (_closed || identical(_shown, _kept)) return;
    _shown = _kept;
    notifyListeners();
  });

  void _soon(VoidCallback deed) {
    final scheduler = SchedulerBinding.instance;
    final calm = switch (scheduler.schedulerPhase) {
      SchedulerPhase.idle || SchedulerPhase.postFrameCallbacks => true,
      _ => false,
    };
    if (calm) return deed();
    scheduler
      ..addPostFrameCallback((_) => deed())
      ..ensureVisualUpdate();
  }

  @override
  void dispose() {
    _closed = true;
    if (_owned) _kept?.dispose();
    _kept = null;
    awake.dispose();
    unawaited(pip.dispose());
    super.dispose();
  }
}

class MiniPlayerScope extends InheritedWidget {
  const MiniPlayerScope({
    super.key,
    required this.player,
    required super.child,
  });

  final MiniPlayer player;

  @override
  bool updateShouldNotify(MiniPlayerScope old) => old.player != player;
}
