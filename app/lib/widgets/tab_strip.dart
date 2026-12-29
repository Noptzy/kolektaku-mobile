import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/kolektaku_tokens.dart';
import 'pressable.dart';
import 'squash_group.dart';

class TabStrip<T> extends StatelessWidget {
  const TabStrip({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onChanged,
  });

  final Map<T, String> tabs;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: scheme.border)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Spacing.sm),
        child: SquashGroup(
          count: tabs.length,
          selected: tabs.keys.toList().indexOf(selected),
          look: SquashLook(color: scheme.primary, underline: 3),
          builder: (mark) => Row(
            children: [
              for (final (index, MapEntry(key: tab, value: label))
                  in tabs.entries.indexed)
                Pressable(
                  onTap: () => onChanged(tab),
                  selected: tab == selected,
                  minSize: Sizes.touchTarget,
                  child: mark(
                    index,
                    _Tab(label: label, selected: tab == selected),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.label, required this.selected});

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.all(Spacing.md),
      child: AnimatedDefaultTextStyle(
        duration: Motion.regular,
        style: theme.textTheme.small.copyWith(
          fontWeight: FontWeight.w700,
          color: selected ? scheme.foreground : scheme.mutedForeground,
        ),
        child: Text(label),
      ),
    );
  }
}
