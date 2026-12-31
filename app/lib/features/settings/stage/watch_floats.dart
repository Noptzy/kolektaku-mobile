import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import 'stage_frame.dart';
import 'watch_moment.dart';
import 'watch_picture.dart';

const _white = Color(0xFFFFFFFF);

class _Float extends StatelessWidget {
  const _Float({required this.shown, required this.child});

  final bool shown;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    opacity: shown ? 1 : 0,
    duration: Motion.regular,
    child: AnimatedSlide(
      offset: Offset(shown ? 0 : 0.1, 0),
      duration: Motion.regular,
      curve: Motion.out,
      child: child,
    ),
  );
}

class SkipFloat extends StatelessWidget {
  const SkipFloat({super.key, required this.moment});

  final WatchMoment moment;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final ink = moment.rushing ? scheme.primaryForeground : _white;
    return _Float(
      shown: moment.part == WatchPart.intro,
      child: StagePlate(
        padding: const EdgeInsets.fromLTRB(10, 6, 14, 6),
        color: moment.rushing ? scheme.primary : null,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Icon(AppIcons.next, size: 20, color: ink),
            Text(
              moment.skips ? 'Intro dilewati' : 'Lewati intro',
              style: words(13, 20, weight: 600, color: ink),
            ),
          ],
        ),
      ),
    );
  }
}

class NextFloat extends StatelessWidget {
  const NextFloat({super.key, required this.moment, required this.enabled});

  final WatchMoment moment;
  final bool enabled;

  @override
  Widget build(BuildContext context) => _Float(
    shown: enabled && moment.part == WatchPart.end,
    child: StagePlate(
      radius: 18,
      padding: const EdgeInsets.fromLTRB(8, 8, 18, 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: Spacing.md,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 76,
              height: 44,
              child: Transform.scale(
                scale: 2,
                alignment: const Alignment(0.7, -0.2),
                child: Image.asset(sceneAsset, fit: BoxFit.cover),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Episode 2', style: words(13, 18, weight: 600)),
              Text(
                'Mulai dalam ${moment.secondsLeft}',
                style: words(13, 18, even: true),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class WatchBar extends StatelessWidget {
  const WatchBar({
    super.key,
    required this.moment,
    required this.voice,
    required this.goesOn,
  });

  final WatchMoment moment;
  final String voice;
  final bool goesOn;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final over = moment.part == WatchPart.end && !goesOn;
    return SizedBox(
      height: 32,
      child: Row(
        spacing: Spacing.md,
        children: [
          AnimatedSwitcher(
            duration: Motion.quick,
            child: Icon(
              over ? AppIcons.replay : AppIcons.pause,
              key: ValueKey(over),
              size: 24,
              color: _white,
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: SizedBox(
                height: 5,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const ColoredBox(color: Color(0x47FFFFFF)),
                    const FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: introEnd / talkEnd,
                      child: ColoredBox(color: Color(0x4DFFFFFF)),
                    ),
                    FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: moment.played,
                      child: ColoredBox(color: scheme.primary),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            spacing: 2,
            children: [
              for (var bar = 0; bar < 3; bar++)
                Container(
                  width: 3,
                  height: _barHeight(bar),
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              const SizedBox(width: 4),
              Text(voice, style: words(13, 20, weight: 600, color: _white)),
            ],
          ),
        ],
      ),
    );
  }

  double _barHeight(int bar) {
    if (moment.part != WatchPart.talk) return 4;
    final wave = math.sin(moment.at * 9 + bar * 1.9);
    return 3.5 + 10.5 * (0.5 + 0.5 * wave);
  }
}
