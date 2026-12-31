import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers/translation_providers.dart';
import 'hero_actions.dart';
import 'hero_item.dart';
import 'hero_words.dart';

const _riseLength = Duration(milliseconds: 320);
const _riseCurve = Cubic(0.05, 0.7, 0.1, 1);
const _riseFrom = 10.0;
const _swipeFar = 40.0;
const _wordsHeight = 190.0;

class HeroPanel extends StatefulWidget {
  const HeroPanel({
    super.key,
    required this.item,
    required this.wide,
    required this.onOpen,
    required this.onPlay,
    required this.onSwipe,
  });

  final HeroItem item;
  final bool wide;
  final VoidCallback onOpen;
  final VoidCallback onPlay;
  final ValueChanged<int> onSwipe;

  @override
  State<HeroPanel> createState() => _HeroPanelState();
}

class _HeroPanelState extends State<HeroPanel> {
  double _moved = 0;

  void _finish() {
    if (_moved.abs() > _swipeFar) widget.onSwipe(_moved < 0 ? 1 : -1);
    _moved = 0;
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final still = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      onHorizontalDragStart: (_) => _moved = 0,
      onHorizontalDragUpdate: (drag) => _moved += drag.delta.dx,
      onHorizontalDragEnd: (_) => _finish(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: widget.wide ? 20 : 14,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onOpen,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: widget.wide ? 0 : _wordsHeight,
              ),
              child: Align(
                alignment: Alignment.bottomLeft,
                heightFactor: 1,
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(item.card.reference),
                  tween: Tween(begin: still ? 1 : 0, end: 1),
                  duration: _riseLength,
                  curve: _riseCurve,
                  builder: (context, share, child) => Opacity(
                    opacity: share,
                    child: Transform.translate(
                      offset: Offset(0, _riseFrom * (1 - share)),
                      child: child,
                    ),
                  ),
                  child: widget.wide
                      ? _StoryWords(item: item)
                      : HeroWords(item: item, wide: false),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: widget.wide ? 320 : null,
              child: HeroActions(item: item, onPlay: widget.onPlay),
            ),
          ),
        ],
      ),
    );
  }
}

class _StoryWords extends ConsumerWidget {
  const _StoryWords({required this.item});

  final HeroItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final originals = [item.card.synopsis ?? ''];
    final said = shownFor(
      ref.watch(translatedTextsProvider(TextBatch(originals))),
      originals,
    );
    return HeroWords(
      item: item,
      wide: true,
      story: said.translated ? said.texts.first : originals.first,
    );
  }
}
