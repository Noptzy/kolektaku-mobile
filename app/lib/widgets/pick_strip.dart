import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/kolektaku_color_scheme.dart';
import '../core/theme/kolektaku_text.dart';
import '../core/theme/kolektaku_tokens.dart';
import 'pressable.dart';
import 'slide_strip.dart';
import 'squash_group.dart';

class PickStrip extends StatelessWidget {
  const PickStrip({
    super.key,
    required this.labels,
    required this.selected,
    required this.onPick,
    required this.sides,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onPick;
  final EdgeInsets sides;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return SlideStrip(
      sides: sides,
      count: labels.length,
      selected: selected,
      look: SquashLook(color: scheme.pick, rest: scheme.secondary),
      itemBuilder: (index) => Pressable(
        onTap: () => onPick(index),
        selected: index == selected,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: AnimatedDefaultTextStyle(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : Motion.regular,
            style: words(
              14,
              20,
              weight: 500,
              even: true,
              color: index == selected ? scheme.onPick : scheme.foreground,
            ),
            child: Text(labels[index], maxLines: 1),
          ),
        ),
      ),
    );
  }
}
