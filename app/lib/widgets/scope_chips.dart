import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/kolektaku_tokens.dart';
import 'pressable.dart';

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
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: Spacing.screenGutter),
      child: Row(
        spacing: Spacing.sm,
        children: [
          for (final option in options)
            _Chip(
              key: option.key,
              label: option.label,
              selected: option.value == selected,
              onTap: () => onChanged(option.value),
            ),
        ],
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
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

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
        child: AnimatedContainer(
          duration: Motion.quick,
          padding: const EdgeInsets.symmetric(
            horizontal: Spacing.md,
            vertical: Spacing.sm,
          ),
          decoration: BoxDecoration(
            color: selected ? scheme.primary : scheme.card,
            borderRadius: Radii.chipShape,
          ),
          child: Text(
            label,
            maxLines: 1,
            style: theme.textTheme.small.copyWith(
              color: selected
                  ? scheme.primaryForeground
                  : scheme.mutedForeground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
