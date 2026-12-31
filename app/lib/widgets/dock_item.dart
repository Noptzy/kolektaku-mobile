import 'package:flutter/widgets.dart';

import 'dock_icon.dart';
import 'touch_feel.dart';

const _hoverWash = Color(0x17FFFFFF);

class BottomDestination {
  const BottomDestination({
    required this.label,
    required this.icon,
    IconData? iconOn,
    this.path = '',
    this.turn = 0,
    this.hop = 0,
    this.sway = 0,
  }) : iconOn = iconOn ?? icon;

  final String label;
  final IconData icon;
  final IconData iconOn;
  final String path;
  final double turn;
  final double hop;
  final double sway;
}

typedef DockItemLayout = Widget Function(Widget icon);

class DockItem extends StatelessWidget {
  DockItem({
    required this.destination,
    required this.selected,
    required this.onTap,
    required this.radius,
    this.layout,
  }) : super(key: Key('menu-${destination.label}'));

  final BottomDestination destination;
  final bool selected;
  final VoidCallback onTap;
  final double radius;
  final DockItemLayout? layout;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      child: TouchFeel(
        onTap: onTap,
        label: destination.label,
        builder: (context, {required pressed, required hovered}) {
          final icon = DockIcon(
            destination: destination,
            selected: selected,
            pressed: pressed,
            hovered: hovered,
          );
          return DecoratedBox(
            decoration: BoxDecoration(
              color: hovered && !selected ? _hoverWash : null,
              borderRadius: BorderRadius.circular(radius),
            ),
            child: SizedBox.expand(
              child: ExcludeSemantics(
                child: layout?.call(icon) ?? Center(child: icon),
              ),
            ),
          );
        },
      ),
    );
  }
}
