import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/kolektaku_tokens.dart';
import 'option_chip.dart';
import 'squash_group.dart';

typedef Choice<T> = ({Key? key, T value, String label});

class ChoiceWrap<T> extends StatelessWidget {
  const ChoiceWrap({
    super.key,
    required this.choices,
    required this.selected,
    required this.onPick,
  });

  final List<Choice<T>> choices;
  final T? selected;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return SquashGroup(
      count: choices.length,
      selected: choices.indexWhere((choice) => choice.value == selected),
      look: SquashLook(
        color: scheme.primary,
        rest: scheme.card,
        restRing: scheme.border,
      ),
      builder: (mark) => Wrap(
        spacing: Spacing.sm,
        runSpacing: Spacing.sm,
        children: [
          for (final (index, choice) in choices.indexed)
            mark(
              index,
              OptionChip(
                key: choice.key,
                label: choice.label,
                selected: choice.value == selected,
                bare: true,
                onTap: () => onPick(choice.value),
              ),
            ),
        ],
      ),
    );
  }
}
