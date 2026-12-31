import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import 'even_column.dart';

class SettingGroup extends StatelessWidget {
  const SettingGroup({
    super.key,
    required this.children,
    this.name,
    this.lowered = false,
  });

  final String? name;
  final bool lowered;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final shown = name;
    final card = ClipRRect(
      borderRadius: Radii.cardShape,
      child: EvenColumn(spacing: 2, children: children),
    );
    if (shown == null && !lowered) return card;
    return EvenColumn(
      spacing: Spacing.sm,
      fixed: 1,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: Spacing.xs),
          child: Text(
            shown ?? '',
            style: words(
              14,
              24,
              weight: 500,
              color: ShadTheme.of(context).colorScheme.mutedForeground,
            ),
          ),
        ),
        card,
      ],
    );
  }
}
