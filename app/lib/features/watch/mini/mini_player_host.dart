import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routes.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../platform/device_kind.dart';
import '../../../platform/pip.dart';
import '../../../platform/screen_awake.dart';
import '../player/engine_view.dart';
import '../watch_controller.dart';
import 'mini_place.dart';
import 'mini_player.dart';
import 'mini_player_card.dart';

class MiniPlayerHost extends StatefulWidget {
  const MiniPlayerHost({
    super.key,
    required this.router,
    required this.child,
    this.pip,
    this.awake,
    this.onClosed,
  });

  final GoRouter router;
  final Widget child;
  final PipHost? pip;
  final ScreenAwake? awake;
  final VoidCallback? onClosed;

  @override
  State<MiniPlayerHost> createState() => _MiniPlayerHostState();
}

class _MiniPlayerHostState extends State<MiniPlayerHost> {
  late final MiniPlayer _player = MiniPlayer(
    pip: widget.pip ?? devicePip(),
    awake: widget.awake ?? ChannelScreenAwake(),
  );
  WatchController? _controller;
  Alignment _corner = Alignment.bottomRight;
  Offset? _dragged;

  @override
  void initState() {
    super.initState();
    _player.addListener(_change);
  }

  void _change() {
    _controller?.removeListener(_hear);
    _controller = _player.shown;
    _controller?.addListener(_hear);
    _dragged = null;
    if (_controller == null) widget.onClosed?.call();
    _hear();
  }

  void _hear() {
    final controller = _controller;
    if (controller != null) {
      _player.awake.follow(controller.session?.engine.snapshot);
      if (controller.resumePrompt != null) {
        controller.chooseResume(resume: true);
      }
    }
    if (mounted) setState(() {});
  }

  void _open() {
    final page = _player.page;
    final navigator = widget.router.routerDelegate.navigatorKey.currentState;
    if (page != null && page.isActive) {
      return navigator?.popUntil((route) => identical(route, page));
    }
    final request = _controller?.request;
    if (request == null) return;
    widget.router.push(
      request.isFilm ? Routes.filmWatch : Routes.watch,
      extra: request,
    );
  }

  @override
  void dispose() {
    _controller?.removeListener(_hear);
    _player
      ..removeListener(_change)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MiniPlayerScope(
    player: _player,
    child: Stack(
      children: [
        widget.child,
        if (_controller case final controller?) _place(context, controller),
      ],
    ),
  );

  Widget _place(BuildContext context, WatchController controller) {
    final session = controller.session;
    if (controller.inPip && session != null) {
      return Positioned.fill(
        child: ColoredBox(
          color: const Color(0xFF000000),
          child: EngineView(engine: session.engine),
        ),
      );
    }
    final place = MiniPlace.of(context);
    final spot = _dragged ?? place.at(_corner);
    return AnimatedPositioned(
      duration: _dragged == null ? Motion.regular : Duration.zero,
      curve: Motion.out,
      left: spot.dx,
      top: spot.dy,
      width: place.size.width,
      height: place.size.height,
      child: GestureDetector(
        onPanStart: (_) => setState(() => _dragged = spot),
        onPanUpdate: (move) => setState(
          () => _dragged = place.inside((_dragged ?? spot) + move.delta),
        ),
        onPanEnd: (_) => _drop(place, _dragged ?? spot),
        onPanCancel: () => setState(() => _dragged = null),
        child: MiniPlayerCard(
          controller: controller,
          onOpen: _open,
          onClose: _player.close,
        ),
      ),
    );
  }

  void _drop(MiniPlace place, Offset spot) => setState(() {
    _corner = place.cornerNear(spot);
    _dragged = null;
  });
}
