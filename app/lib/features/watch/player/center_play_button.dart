import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../widgets/touch_feel.dart';
import 'player_button.dart';
import 'player_glass.dart';
import 'player_room.dart';

const _turn = Duration(milliseconds: 320);
const _press = Duration(milliseconds: 200);
const _easeOut = Cubic(0.05, 0.7, 0.1, 1);
const _iconSize = 30.0;

class CenterControls extends StatelessWidget {
  const CenterControls({
    super.key,
    required this.room,
    required this.playing,
    required this.step,
    required this.onToggle,
    required this.onSkip,
    this.onPrevious,
    this.onNext,
  });

  final PlayerRoom room;
  final bool playing;
  final Duration step;
  final VoidCallback onToggle;
  final ValueChanged<Duration> onSkip;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  Widget _side(String key, IconData icon, String label, VoidCallback? onTap) =>
      PlayerButton(
        key: Key(key),
        icon: icon,
        label: label,
        size: room.stepSize,
        glass: true,
        onTap: onTap,
      );

  @override
  Widget build(BuildContext context) {
    final seconds = step.inSeconds;
    return LayoutBuilder(
      builder: (context, box) => Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: room.gapIn(box.maxWidth),
            children: [
              _side(
                'previous-episode',
                AppIcons.previous,
                'Episode sebelumnya',
                onPrevious,
              ),
              _side(
                'skip-back',
                AppIcons.replay,
                'Mundur $seconds detik',
                () => onSkip(-step),
              ),
              PlayButton(room: room, playing: playing, onTap: onToggle),
              _side(
                'skip-ahead',
                AppIcons.forward,
                'Maju $seconds detik',
                () => onSkip(step),
              ),
              _side(
                'next-episode',
                AppIcons.next,
                'Episode berikutnya',
                onNext,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PlayButton extends StatelessWidget {
  const PlayButton({
    super.key,
    required this.room,
    required this.playing,
    required this.onTap,
  });

  final PlayerRoom room;
  final bool playing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return TouchFeel(
      key: const Key('play-pause'),
      onTap: onTap,
      label: playing ? 'Jeda' : 'Putar',
      builder: (context, {required pressed, required hovered}) => AnimatedScale(
        scale: pressed ? 0.94 : 1,
        duration: still ? Duration.zero : _press,
        curve: _easeOut,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: room.cornerOf(playing: playing)),
          duration: still ? Duration.zero : _turn,
          curve: _easeOut,
          builder: (context, corner, child) =>
              PlayerGlass(radius: corner, child: child!),
          child: SizedBox.fromSize(
            size: room.playSize,
            child: Icon(
              playing ? AppIcons.pause : AppIcons.play,
              size: _iconSize,
              color: ShadTheme.of(context).colorScheme.foreground,
            ),
          ),
        ),
      ),
    );
  }
}
