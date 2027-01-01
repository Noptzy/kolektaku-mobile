import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../data/providers/connectivity_providers.dart';
import '../../../src/rust/dto/settings.dart';
import '../../../widgets/cat_loader.dart' show catFaceAsset;
import '../news_prefs.dart';
import '../news_test_signal.dart';
import 'news_alert.dart';
import 'preview_covers.dart';
import 'stage_frame.dart';
import 'watch_picture.dart' show sceneAsset;

const _dusk = Color(0x9E080C10);
const _night = Color(0xD9080C10);
const _grey = ColorFilter.matrix([
  0.34,
  1.14,
  0.12,
  0,
  0,
  0.34,
  1.14,
  0.12,
  0,
  0,
  0.34,
  1.14,
  0.12,
  0,
  0,
  0,
  0,
  0,
  1,
  0,
]);

class NewsStage extends ConsumerWidget {
  const NewsStage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(newsPrefsProvider).value ?? const NewsPrefs();
    final awake =
        prefs.notify && !prefs.idle && !ref.watch(offlineModeProvider);
    final tries = ref.watch(newsTestSignalProvider);
    return StageFrame(
      label: 'Contoh notifikasi',
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(sceneAsset, fit: BoxFit.cover),
          AnimatedContainer(
            duration: Motion.regular,
            color: awake ? _dusk : _night,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Column(
              spacing: Spacing.sm,
              children: [
                Text(
                  '19.30',
                  style: words(40, 44, weight: 700, spacing: -1, even: true),
                ),
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      AnimatedOpacity(
                        opacity: awake ? 0 : 1,
                        duration: Motion.regular,
                        child: const _Asleep(),
                      ),
                      _Alerts(awake: awake, tries: tries),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Asleep extends StatelessWidget {
  const _Asleep();

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    spacing: Spacing.xs,
    children: [
      ColorFiltered(
        colorFilter: _grey,
        child: Image.asset(catFaceAsset, width: 44, height: 44),
      ),
      Text(
        'Tidak ada kabar masuk',
        style: words(
          14,
          20,
          color: ShadTheme.of(context).colorScheme.mutedForeground,
        ),
      ),
    ],
  );
}

class _Alerts extends ConsumerWidget {
  const _Alerts({required this.awake, required this.tries});

  final bool awake;
  final int tries;

  Widget _sample(
    WidgetRef ref,
    HomeFocusDto focus, {
    required String spare,
    required String body,
    required double shown,
  }) {
    final card = ref.watch(previewCardsProvider(focus)).value?.firstOrNull;
    return NewsAlert(
      title: card?.title ?? spare,
      body: body,
      cover: card?.cover,
      shown: shown,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => OverflowBox(
    alignment: Alignment.topCenter,
    minHeight: 0,
    maxHeight: double.infinity,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        if (tries > 0) NewsTestAlert(key: ValueKey(tries)),
        if (awake)
          StageLoop(
            time: const Duration(seconds: 9),
            still: 0.5,
            builder: (context, at) => Column(
              spacing: 6,
              children: [
                _sample(
                  ref,
                  HomeFocusDto.anime,
                  spare: 'Sousou no Frieren',
                  body: 'Episode 5 sudah tayang',
                  shown: alertShown(at, 0.06, 0.12, 0.9, 0.95),
                ),
                _sample(
                  ref,
                  HomeFocusDto.manga,
                  spare: 'Chainsaw Man',
                  body: 'Chapter 189 sudah ada',
                  shown: alertShown(at, 0.26, 0.32, 0.9, 0.95),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
