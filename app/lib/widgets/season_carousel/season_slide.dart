import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../cover_image.dart';
import '../touch_feel.dart';

const _artRadius = 24.0;
const _wordsPadding = EdgeInsets.fromLTRB(12, 6, 12, 8);
const _restShade = 0x47000000;
const _artGap = 8.0;
const _titleLine = 20.0;
const _factsLine = 16.0;

typedef SeasonOption<T> = ({
  T value,
  String label,
  String detail,
  String? posterUrl,
});

double slideWordsHeight(TextScaler scaler) =>
    _artGap +
    _wordsPadding.vertical +
    scaler.scale(_titleLine) +
    scaler.scale(_factsLine);

class SeasonSlide<T> extends StatelessWidget {
  const SeasonSlide({
    super.key,
    required this.option,
    required this.selected,
    required this.artSize,
    required this.onTap,
    this.wordsLight = 1,
    this.alignment = Alignment.center,
  });

  final SeasonOption<T> option;
  final bool selected;
  final Size artSize;
  final VoidCallback onTap;
  final double wordsLight;
  final Alignment alignment;

  Widget _art(ShadColorScheme scheme) => ClipRRect(
    borderRadius: BorderRadius.circular(_artRadius),
    child: SizedBox(
      width: double.infinity,
      height: artSize.height,
      child: OverflowBox(
        minWidth: artSize.width,
        maxWidth: artSize.width,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            color: selected ? null : const Color(_restShade),
          ),
          child: ColoredBox(
            color: scheme.secondary,
            child: CoverImage(
              url: option.posterUrl,
              alignment: alignment,
              sourceAspect: Sizes.posterAspect,
              placeholder: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _words(ShadColorScheme scheme) => AnimatedContainer(
    duration: Motion.regular,
    padding: _wordsPadding,
    decoration: BoxDecoration(
      color: selected ? scheme.primary : scheme.primary.withValues(alpha: 0),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _line(
          option.label,
          words(
            15,
            _titleLine,
            weight: 500,
            spacing: 0.15,
            color: selected ? scheme.primaryForeground : scheme.foreground,
          ),
        ),
        _line(
          option.detail,
          words(
            12,
            _factsLine,
            even: true,
            color: selected ? scheme.primaryForeground : scheme.mutedForeground,
          ),
        ),
      ],
    ),
  );

  Widget _line(String text, TextStyle style) =>
      Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      child: TouchFeel(
        onTap: onTap,
        label: '${option.label}, ${option.detail}',
        builder: (context, {required pressed, required hovered}) =>
            ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: _artGap,
                children: [
                  _art(scheme),
                  Opacity(opacity: wordsLight, child: _words(scheme)),
                ],
              ),
            ),
      ),
    );
  }
}
