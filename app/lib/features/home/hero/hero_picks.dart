import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../widgets/cover_image.dart';
import '../../../widgets/poster.dart';
import '../../../widgets/touch_feel.dart';
import 'hero_item.dart';

const _moveLength = Duration(milliseconds: 320);
const _moveCurve = Curves.easeOutCubic;
const _quietShare = 0.7;
const _dotShare = 0.6;

Duration _lengthOf(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : _moveLength;

class HeroDots extends StatelessWidget {
  const HeroDots({
    super.key,
    required this.items,
    required this.shown,
    required this.onPick,
  });

  final List<HeroItem> items;
  final int shown;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final (index, item) in items.indexed)
          Semantics(
            button: true,
            selected: index == shown,
            label: 'Tampilkan ${item.card.title}',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onPick(index),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 13,
                ),
                child: AnimatedContainer(
                  key: index == shown ? const Key('hero-dot-on') : null,
                  duration: _lengthOf(context),
                  curve: _moveCurve,
                  width: index == shown ? 24 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: index == shown
                        ? scheme.primary
                        : scheme.outline.withValues(alpha: _dotShare),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class HeroCovers extends StatelessWidget {
  const HeroCovers({
    super.key,
    required this.items,
    required this.shown,
    required this.onPick,
  });

  final List<HeroItem> items;
  final int shown;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.all(4),
    child: Row(
      spacing: 8,
      children: [
        for (final (index, item) in items.indexed)
          _Cover(item: item, on: index == shown, onTap: () => onPick(index)),
      ],
    ),
  );
}

class _Cover extends StatelessWidget {
  const _Cover({required this.item, required this.on, required this.onTap});

  final HeroItem item;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(16);
    return Semantics(
      selected: on,
      child: TouchFeel(
        onTap: onTap,
        label: 'Tampilkan ${item.card.title}',
        builder: (context, {required pressed, required hovered}) =>
            AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: on || hovered ? 1 : _quietShare,
              child: AnimatedContainer(
                duration: _lengthOf(context),
                curve: _moveCurve,
                width: on ? 92 : 64,
                height: 92,
                foregroundDecoration: BoxDecoration(
                  borderRadius: shape,
                  border: on
                      ? Border.all(
                          color: ShadTheme.of(context).colorScheme.primary,
                          width: 3,
                          strokeAlign: BorderSide.strokeAlignOutside,
                        )
                      : null,
                ),
                child: ClipRRect(
                  borderRadius: shape,
                  child: CoverImage(
                    url: item.card.coverUrl,
                    placeholder: const PosterPlaceholder(),
                  ),
                ),
              ),
            ),
      ),
    );
  }
}
