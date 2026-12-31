import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/kolektaku_tokens.dart';
import 'dock_item.dart';
import 'dock_slots.dart';

const _turnTime = Duration(milliseconds: 420);
const _swapTime = Duration(milliseconds: 160);
const _tintTime = Duration(milliseconds: 290);
const _tintCurve = Interval(0.3, 1, curve: Curves.ease);
const _pressedScale = 0.86;

class DockIcon extends StatelessWidget {
  const DockIcon({
    super.key,
    required this.destination,
    required this.selected,
    required this.pressed,
    required this.hovered,
  });

  final BottomDestination destination;
  final bool selected;
  final bool pressed;
  final bool hovered;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final still = MediaQuery.disableAnimationsOf(context);
    final color = selected
        ? scheme.primaryForeground
        : hovered
        ? scheme.foreground
        : scheme.mutedForeground;
    return AnimatedScale(
      scale: pressed && !still ? _pressedScale : 1,
      duration: Motion.quick,
      curve: Motion.out,
      child: AnimatedRotation(
        turns: selected ? destination.turn : 0,
        duration: still ? Duration.zero : _turnTime,
        curve: Motion.out,
        child: IconGreeting(
          destination: destination,
          selected: selected,
          child: TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: color),
            duration: still ? Duration.zero : _tintTime,
            curve: _tintCurve,
            builder: (context, tint, _) => SizedBox.square(
              dimension: dockIconSize,
              child: Stack(
                children: [
                  _face(destination.icon, tint, shown: !selected),
                  if (destination.iconOn != destination.icon)
                    _face(destination.iconOn, tint, shown: selected),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _face(IconData icon, Color? tint, {required bool shown}) {
    final alone = destination.iconOn == destination.icon;
    return AnimatedOpacity(
      opacity: shown || alone ? 1 : 0,
      duration: _swapTime,
      child: Icon(icon, size: dockIconSize, color: tint),
    );
  }
}

class IconGreeting extends StatelessWidget {
  const IconGreeting({
    super.key,
    required this.destination,
    required this.selected,
    required this.child,
  });

  final BottomDestination destination;
  final bool selected;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: selected ? 1 : 0),
    duration: selected && !MediaQuery.disableAnimationsOf(context)
        ? _turnTime
        : Duration.zero,
    curve: Curves.easeOut,
    builder: (context, way, child) => Transform(
      alignment: Alignment.center,
      transform: Matrix4.identity()
        ..translateByDouble(0, -destination.hop * math.sin(math.pi * way), 0, 1)
        ..rotateZ(_swing(way)),
      child: child,
    ),
    child: child,
  );

  double _swing(double way) =>
      2 * math.pi * destination.sway * math.sin(2 * math.pi * way) * (1 - way);
}
