import 'package:flutter/widgets.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/kolektaku_text.dart';
import 'center_play_button.dart';
import 'clock_format.dart';
import 'player_button.dart';
import 'player_room.dart';
import 'player_session.dart';
import 'player_top.dart';
import 'seek_bar.dart';

class PlayerControls extends StatelessWidget {
  const PlayerControls({
    super.key,
    required this.session,
    required this.title,
    required this.room,
    required this.onFullscreen,
    required this.onBack,
    required this.onInteract,
    this.episodeLine,
    this.tools,
    this.awake = true,
    this.onPrevious,
    this.onNext,
  });

  final PlayerSession session;
  final String title;
  final String? episodeLine;
  final PlayerRoom room;
  final Widget? tools;
  final bool awake;
  final VoidCallback onFullscreen;
  final VoidCallback onBack;
  final VoidCallback onInteract;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => BackdropGroup(
      child: Stack(
        fit: StackFit.expand,
        children: [
          _center(),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(padding: room.low, child: _low()),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: room.top,
              child: PlayerTop(
                title: title,
                line: episodeLine,
                showsWords: box.maxWidth >= wordsFrom,
                tools: tools,
                onBack: onBack,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _center() {
    final snapshot = session.engine.snapshot;
    return ListenableBuilder(
      listenable: Listenable.merge([
        snapshot,
        session.waiting,
        session.failure,
      ]),
      builder: (context, _) {
        final now = snapshot.value;
        final told =
            now.buffering ||
            session.waiting.value ||
            session.failure.value != null;
        if (told) return const SizedBox.shrink();
        return CenterControls(
          room: room,
          playing: now.playing,
          step: session.skipStep,
          onToggle: () {
            session.togglePlay();
            onInteract();
          },
          onSkip: (step) {
            session.skip(step);
            onInteract();
          },
          onPrevious: onPrevious,
          onNext: onNext,
        );
      },
    );
  }

  Widget _low() => Row(
    spacing: 12,
    children: [
      Padding(
        padding: const EdgeInsets.only(left: 4),
        child: ValueListenableBuilder(
          valueListenable: session.engine.snapshot,
          builder: (context, snapshot, _) => Text(
            clockPair(snapshot),
            key: const Key('player-clock'),
            maxLines: 1,
            style: words(13, 20, weight: 500, even: true, color: playerWhite),
          ),
        ),
      ),
      Expanded(
        child: SeekBar(
          snapshot: session.engine.snapshot,
          skips: session.extras.marks,
          waiting: session.waiting,
          awake: awake,
          onScrub: onInteract,
          onSeek: (fraction) {
            session.seekToFraction(fraction);
            onInteract();
          },
        ),
      ),
      PlayerButton(
        key: const Key('fullscreen'),
        icon: room.fullscreen ? AppIcons.exitFullscreen : AppIcons.fullscreen,
        label: room.fullscreen ? 'Keluar dari layar penuh' : 'Layar penuh',
        onTap: onFullscreen,
      ),
    ],
  );
}
