import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/kolektaku_color_scheme.dart';
import '../core/theme/kolektaku_text.dart';
import '../core/theme/kolektaku_tokens.dart';
import 'pressable.dart';
import 'squash_group.dart';

typedef SegmentOption<T> = ({Key key, T value, String label});

const _inset = 4.0;

class SegmentSwitch<T> extends StatelessWidget {
  const SegmentSwitch({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.segmentWidth,
  });

  final List<SegmentOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final double? segmentWidth;

  Widget _segment(BuildContext context, SegmentOption<T> option, Widget pill) {
    return Pressable(
      key: option.key,
      onTap: () => onChanged(option.value),
      selected: option.value == selected,
      label: option.label,
      minSize: Sizes.touchTarget,
      child: Padding(padding: const EdgeInsets.all(_inset), child: pill),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final width = segmentWidth;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.highest,
        borderRadius: Radii.chipShape,
      ),
      child: SquashGroup(
        count: options.length,
        selected: options.indexWhere((option) => option.value == selected),
        look: SquashLook(color: scheme.pick),
        builder: (mark) => Row(
          mainAxisSize: width == null ? MainAxisSize.max : MainAxisSize.min,
          children: [
            for (final (index, option) in options.indexed)
              _sized(
                width,
                _segment(
                  context,
                  option,
                  mark(
                    index,
                    SquashLabel(
                      label: option.label,
                      selected: option.value == selected,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _sized(double? width, Widget child) => width == null
      ? Expanded(child: child)
      : SizedBox(width: width, child: child);
}

class SquashLabel extends StatelessWidget {
  const SquashLabel({super.key, required this.label, required this.selected});

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final scheme = theme.colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: Sizes.touchTarget - 8),
      child: Center(
        child: AnimatedDefaultTextStyle(
          duration: Motion.regular,
          style: theme.textTheme.body.copyWith(
            color: selected ? scheme.onPick : scheme.mutedForeground,
            fontWeight: FontWeight.w500,
          ),
          child: Text(label, maxLines: 1),
        ),
      ),
    );
  }
}
