import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../widgets/touch_feel.dart';

const toolIconRoom = 48.0;
const toolAsleep = 0.38;

class ToolIcon extends StatelessWidget {
  const ToolIcon({
    super.key,
    required this.icon,
    required this.label,
    required this.width,
    required this.onTap,
    this.selected,
  });

  final IconData icon;
  final String label;
  final double width;
  final VoidCallback? onTap;
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      child: TouchFeel(
        onTap: onTap,
        label: label,
        builder: (context, {required pressed, required hovered}) => Opacity(
          opacity: onTap == null ? toolAsleep : 1,
          child: SizedBox(
            width: width,
            height: toolIconRoom,
            child: Icon(
              icon,
              size: 24,
              color: selected ?? false
                  ? scheme.primary
                  : hovered
                  ? scheme.foreground
                  : scheme.mutedForeground,
            ),
          ),
        ),
      ),
    );
  }
}
