import 'package:flutter/widgets.dart';

import 'focus_door.dart';

class Pressable extends StatelessWidget {
  const Pressable({
    super.key,
    required this.onTap,
    required this.child,
    this.label,
    this.minSize = 0,
    this.selected,
    this.onHold,
  });

  final VoidCallback? onTap;
  final Widget child;
  final String? label;
  final double minSize;
  final bool? selected;
  final VoidCallback? onHold;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: label,
      selected: selected,
      child: FocusDoor(
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          onLongPress: onHold,
          onSecondaryTap: onHold,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: minSize, minHeight: minSize),
            child: child,
          ),
        ),
      ),
    );
  }
}
