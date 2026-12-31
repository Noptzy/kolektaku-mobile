import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/theme/kolektaku_tokens.dart';
import '../../../widgets/poster.dart';
import 'player_note.dart';
import 'player_room.dart';
import 'player_top.dart';

const slowAfter = Duration(seconds: 10);
const slowHint = 'Agak lama, masih mencoba…';

class StandbyPanel extends StatefulWidget {
  const StandbyPanel({
    super.key,
    required this.title,
    required this.onBack,
    this.line,
    this.message,
    this.imageUrl,
    this.detail,
    this.onRetry,
    this.onServer,
    this.fullscreen = false,
  });

  final String title;
  final String? line;
  final VoidCallback onBack;
  final String? message;
  final String? imageUrl;
  final String? detail;
  final VoidCallback? onRetry;
  final VoidCallback? onServer;
  final bool fullscreen;

  @override
  State<StandbyPanel> createState() => _StandbyPanelState();
}

class _StandbyPanelState extends State<StandbyPanel> {
  Timer? _timer;
  bool _slow = false;

  bool get _busy => widget.onRetry == null;

  @override
  void initState() {
    super.initState();
    _timer = Timer(slowAfter, () {
      if (mounted) setState(() => _slow = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final room = PlayerRoom.of(context, fullscreen: widget.fullscreen);
    final late = _busy && _slow;
    return LayoutBuilder(
      builder: (context, box) => Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0xFF000000)),
          _Backdrop(url: widget.imageUrl),
          PlayerNote(
            busy: _busy,
            title: widget.message,
            text: late ? slowHint : widget.detail,
            onRetry: widget.onRetry,
            onServer: _busy && !late ? null : widget.onServer,
          ),
          Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: room.top,
              child: PlayerTop(
                title: widget.title,
                line: widget.line,
                showsWords: box.maxWidth >= wordsFrom,
                onBack: widget.onBack,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final address = url;
    if (address == null || address.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) => Image.network(
        address,
        key: const Key('standby-backdrop'),
        fit: BoxFit.cover,
        cacheWidth: decodeWidth(
          constraints.maxWidth,
          MediaQuery.devicePixelRatioOf(context),
        ),
        gaplessPlayback: true,
        errorBuilder: (context, error, stack) => const SizedBox.shrink(),
        frameBuilder: (context, child, frame, synchronous) => AnimatedOpacity(
          opacity: frame == null && !synchronous ? 0 : 1,
          duration: Motion.regular,
          child: child,
        ),
      ),
    );
  }
}
