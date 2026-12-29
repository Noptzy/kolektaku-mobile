import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'playback_engine.dart';

const _white = Color(0xFFFFFFFF);

class CenterPlayButton extends StatelessWidget {
  const CenterPlayButton({
    super.key,
    required this.snapshot,
    required this.onPressed,
    this.waiting,
    this.skips = false,
    this.onPrevious,
    this.onNext,
  });

  final ValueListenable<PlaybackSnapshot> snapshot;
  final VoidCallback onPressed;
  final ValueListenable<bool>? waiting;
  final bool skips;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  bool get _loading =>
      waiting != null && snapshot.value.buffering && !waiting!.value;

  Widget _skip(String key, IconData icon, VoidCallback? onTap) {
    return ShadIconButton.ghost(
      key: Key(key),
      width: 56,
      height: 56,
      iconSize: 30,
      foregroundColor: _white,
      hoverForegroundColor: _white,
      icon: Icon(icon),
      onPressed: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final play = ListenableBuilder(
      listenable: Listenable.merge([snapshot, waiting]),
      builder: (context, child) => GestureDetector(
        key: const Key('play-pause'),
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: Opacity(
          opacity: _loading ? 0 : 1,
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: Color(0x66000000),
              shape: BoxShape.circle,
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Icon(
                snapshot.value.playing ? LucideIcons.pause : LucideIcons.play,
                size: 34,
                color: _white,
              ),
            ),
          ),
        ),
      ),
    );
    if (!skips) return Center(child: play);
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 28,
        children: [
          _skip('previous-episode', LucideIcons.skipBack, onPrevious),
          play,
          _skip('next-episode', LucideIcons.skipForward, onNext),
        ],
      ),
    );
  }
}
