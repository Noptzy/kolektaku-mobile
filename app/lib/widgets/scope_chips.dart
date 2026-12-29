import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/kolektaku_tokens.dart';
import 'pressable.dart';
import 'squash_group.dart';

typedef ScopeOption<T> = ({Key key, T value, String label});

class ScopeChips<T> extends StatelessWidget {
  const ScopeChips({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<ScopeOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: Spacing.screenGutter),
      child: SquashGroup(
        count: options.length,
        selected: options.indexWhere((option) => option.value == selected),
        look: SquashLook(color: scheme.primary, rest: scheme.card),
        builder: (mark) => Row(
          spacing: Spacing.sm,
          children: [
            for (final (index, option) in options.indexed)
              _Chip(
                key: option.key,
                label: option.label,
                selected: option.value == selected,
                onTap: () => onChanged(option.value),
                mark: (child) => mark(index, child),
              ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.mark,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget Function(Widget child) mark;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final scheme = theme.colorScheme;
    return Pressable(
      onTap: onTap,
      selected: selected,
      label: label,
      minSize: Sizes.touchTarget,
      child: Center(
        widthFactor: 1,
        child: mark(
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Spacing.md,
              vertical: Spacing.sm,
            ),
            child: AnimatedDefaultTextStyle(
              duration: Motion.regular,
              style: theme.textTheme.small.copyWith(
                color: selected
                    ? scheme.primaryForeground
                    : scheme.mutedForeground,
                fontWeight: FontWeight.w600,
              ),
              child: Text(label, maxLines: 1),
            ),
          ),
        ),
      ),
    );
  }
}
