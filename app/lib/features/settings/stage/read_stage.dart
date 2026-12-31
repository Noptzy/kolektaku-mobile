import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../data/providers/settings_providers.dart';
import '../../../src/rust/dto/settings.dart';
import '../../reader/reader_look.dart' show comicViewIn;
import 'comic_pair.dart';
import 'comic_strip.dart';
import 'novel_paper.dart';
import 'stage_frame.dart';

class ReadStage extends ConsumerWidget {
  const ReadStage({super.key, required this.roomy});

  final bool roomy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(currentSettingsProvider);
    return StageFrame(
      label: 'Contoh halaman komik dan novel',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: roomy ? 10 : 8,
            child: _Desk(
              view: comicViewIn(now, wide: roomy),
              leftward: now.comicDirection == ComicDirectionDto.rightToLeft,
              roomy: roomy,
            ),
          ),
          Expanded(
            flex: 10,
            child: NovelPaper(settings: now, roomy: roomy),
          ),
        ],
      ),
    );
  }
}

class _Desk extends StatelessWidget {
  const _Desk({
    required this.view,
    required this.leftward,
    required this.roomy,
  });

  final ComicViewDto view;
  final bool leftward;
  final bool roomy;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.2),
          radius: 0.8,
          colors: [scheme.secondary, scheme.low],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final pair = view == ComicViewDto.double;
          final across = comicAspect * (pair ? 2 : 1);
          final tall = math.min(
            box.maxHeight - (roomy ? 48 : 32),
            (box.maxWidth - (roomy ? 56 : 28)) / across,
          );
          return Center(
            child: pair
                ? ComicPair(tall: tall, leftward: leftward)
                : ComicStrip(
                    tall: tall,
                    scrolls: view == ComicViewDto.scroll,
                    leftward: leftward,
                  ),
          );
        },
      ),
    );
  }
}
