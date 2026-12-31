import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../core/subtitle_text.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../src/rust/dto/settings.dart';
import 'player_session.dart';
import 'subtitle_delay.dart';
import 'subtitle_logic.dart';

const _leastLift = 14.0;
const _restingShare = 0.08;
const _aboveControls = 60.0;
const _nudge = 12.0;
const _base = 17.0;
const _fullscreenScale = 1.3;

double subtitleBottomPadding({
  required bool lifted,
  required double safeBottom,
  double tall = 0,
}) {
  final resting = math.max(_leastLift, tall * _restingShare);
  final above = math.max(_aboveControls, resting + _nudge);
  return (lifted ? above : resting) + safeBottom;
}

class SubtitleOverlay extends StatelessWidget {
  const SubtitleOverlay({
    super.key,
    required this.session,
    required this.settings,
    required this.lifted,
    this.fullscreen = false,
  });

  final PlayerSession session;
  final SettingsDto settings;
  final bool lifted;
  final bool fullscreen;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(child: _cues());
  }

  Widget _cues() {
    final extras = session.extras;
    return ListenableBuilder(
      listenable: Listenable.merge([
        extras.cues,
        extras.subtitleShift,
        extras.subtitle,
        ?extras.heardShifts,
        extras.subtitleCues.slow,
        session.engine.snapshot,
      ]),
      builder: (context, _) {
        final now = session.engine.snapshot.value;
        if (extras.subtitleCues.slow.value && now.playing && !now.buffering) {
          return _Placed(lifted: lifted, child: const _LoadingNote());
        }
        final at = now.position;
        final cue = cueAt(extras.cues.value, at - extras.subtitleDelay);
        if (cue == null) return const SizedBox.shrink();
        return _Placed(
          lifted: lifted,
          child: SubtitleText(
            text: cue.text,
            settings: settings,
            base: fullscreen ? _base * _fullscreenScale : _base,
            textKey: const Key('subtitle-line'),
          ),
        );
      },
    );
  }
}

class _Placed extends StatelessWidget {
  const _Placed({required this.lifted, required this.child});

  final bool lifted;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Align(
      alignment: Alignment.bottomCenter,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          subtitleBottomPadding(
            lifted: lifted,
            tall: box.maxHeight,
            safeBottom: MediaQuery.viewPaddingOf(context).bottom,
          ),
        ),
        child: child,
      ),
    ),
  );
}

class _LoadingNote extends StatelessWidget {
  const _LoadingNote();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    key: const Key('subtitle-loading'),
    decoration: BoxDecoration(
      color: const Color(0x80000000),
      borderRadius: Radii.chipShape,
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      child: Text(
        'Memuat subtitle…',
        style: words(13, 18, weight: 500, color: const Color(0xE6FFFFFF)),
      ),
    ),
  );
}
