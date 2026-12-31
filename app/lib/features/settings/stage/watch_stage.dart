import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/subtitle_style.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../data/providers/settings_providers.dart';
import '../../../src/rust/dto/settings.dart';
import '../settings_labels.dart';
import 'stage_frame.dart';
import 'watch_floats.dart';
import 'watch_moment.dart';
import 'watch_picture.dart';

const _longestTick = 0.05;
const _restingAt = 6.0;
const _shade = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0x00000000), Color(0xB8000000)],
);

class WatchStage extends ConsumerStatefulWidget {
  const WatchStage({super.key, required this.roomy});

  final bool roomy;

  @override
  ConsumerState<WatchStage> createState() => _WatchStageState();
}

class _WatchStageState extends ConsumerState<WatchStage>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final ValueNotifier<double> _at = ValueNotifier(_restingAt);
  Duration _last = Duration.zero;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ticker.stop();
      _at.value = _restingAt;
    } else if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration now) {
    final gone = (now - _last).inMicroseconds / Duration.microsecondsPerSecond;
    _last = now;
    final skips = ref.read(currentSettingsProvider).autoSkip;
    _at.value = WatchMoment(
      _at.value,
      skips: skips,
    ).after(gone.clamp(0, _longestTick));
  }

  @override
  void dispose() {
    _ticker.dispose();
    _at.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(currentSettingsProvider);
    final edge = widget.roomy ? 18.0 : 12.0;
    final picture = WatchPicture(quality: now.quality, roomy: widget.roomy);
    return StageFrame(
      label: 'Contoh pemutar video',
      child: ValueListenableBuilder(
        valueListenable: _at,
        child: picture,
        builder: (context, at, child) {
          final moment = WatchMoment(at, skips: now.autoSkip);
          return Stack(
            fit: StackFit.expand,
            children: [
              child!,
              const FractionallySizedBox(
                alignment: Alignment.bottomCenter,
                heightFactor: 0.55,
                child: DecoratedBox(
                  decoration: BoxDecoration(gradient: _shade),
                ),
              ),
              Positioned(
                left: edge,
                top: edge,
                child: StagePlate(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: Text(
                    labelOf(qualityOptions, now.quality),
                    style: words(12, 20, weight: 600),
                  ),
                ),
              ),
              _Cue(settings: now, line: moment.line, roomy: widget.roomy),
              Positioned(
                top: edge,
                right: edge,
                child: SkipFloat(moment: moment),
              ),
              Positioned(
                top: edge,
                right: edge,
                child: NextFloat(moment: moment, enabled: now.autoNext),
              ),
              Positioned(
                left: widget.roomy ? 22 : 14,
                right: widget.roomy ? 22 : 14,
                bottom: widget.roomy ? 18 : 12,
                child: WatchBar(
                  moment: moment,
                  voice: labelOf(voiceOptions, now.voice),
                  goesOn: now.autoNext,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Cue extends StatelessWidget {
  const _Cue({required this.settings, required this.line, required this.roomy});

  final SettingsDto settings;
  final int line;
  final bool roomy;

  @override
  Widget build(BuildContext context) {
    final lines = settings.subtitleLanguage == SubtitleLanguageDto.english
        ? englishLines
        : indonesianLines;
    final shown = settings.subtitleLanguage != SubtitleLanguageDto.off;
    return Positioned(
      left: Spacing.lg,
      right: Spacing.lg,
      bottom: roomy ? 72 : 56,
      child: AnimatedOpacity(
        opacity: shown ? 1 : 0,
        duration: Motion.quick,
        child: Center(
          child: AnimatedContainer(
            duration: Motion.quick,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration:
                subtitleBoxDecoration(settings) ??
                BoxDecoration(borderRadius: BorderRadius.circular(6)),
            child: AnimatedDefaultTextStyle(
              duration: Motion.regular,
              curve: Motion.out,
              textAlign: TextAlign.center,
              style: DefaultTextStyle.of(context).style
                  .merge(subtitleTextStyle(settings, base: roomy ? 26 : 17)),
              child: Text(lines[line], textScaler: TextScaler.noScaling),
            ),
          ),
        ),
      ),
    );
  }
}
