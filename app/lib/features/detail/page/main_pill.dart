import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_text.dart';
import '../../../widgets/touch_feel.dart';
import 'title_tools.dart';
import 'tool_icon.dart';

class MainPill extends StatelessWidget {
  const MainPill({super.key, required this.tools, this.color});

  final TitleTools tools;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return TouchFeel(
      onTap: tools.onPlay,
      label: tools.label,
      builder: (context, {required pressed, required hovered}) => Opacity(
        opacity: tools.onPlay == null ? toolAsleep : 1,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: toolIconRoom,
          padding: const EdgeInsets.only(left: 22, right: 28),
          decoration: BoxDecoration(
            color: color ?? scheme.primary,
            borderRadius: BorderRadius.circular(pressed ? 8 : toolIconRoom / 2),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                Icon(tools.icon, size: 24, color: scheme.primaryForeground),
                ExcludeSemantics(
                  child: Text(
                    tools.label,
                    maxLines: 1,
                    style: words(
                      16,
                      20,
                      weight: 500,
                      spacing: 0.1,
                      color: scheme.primaryForeground,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
