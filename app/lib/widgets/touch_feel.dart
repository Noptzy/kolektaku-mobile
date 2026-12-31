import 'package:flutter/widgets.dart';

import 'focus_door.dart';

typedef TouchBuilder = Widget Function(
  BuildContext context, {
  required bool pressed,
  required bool hovered,
});

class TouchFeel extends StatefulWidget {
  const TouchFeel({
    super.key,
    required this.builder,
    this.onTap,
    this.onHold,
    this.label,
  });

  final TouchBuilder builder;
  final VoidCallback? onTap;
  final VoidCallback? onHold;
  final String? label;

  @override
  State<TouchFeel> createState() => _TouchFeelState();
}

class _TouchFeelState extends State<TouchFeel> {
  bool _pressed = false;
  bool _hovered = false;

  void _press(bool value) {
    if (_pressed != value && mounted) setState(() => _pressed = value);
  }

  void _hover(bool value) {
    if (_hovered != value && mounted) setState(() => _hovered = value);
  }

  @override
  Widget build(BuildContext context) {
    final tap = widget.onTap;
    return Semantics(
      button: tap != null,
      label: widget.label,
      child: MouseRegion(
        onEnter: (_) => _hover(true),
        onExit: (_) => _hover(false),
        child: FocusDoor(
          onTap: tap,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: tap,
            onLongPress: widget.onHold,
            onSecondaryTap: widget.onHold,
            onTapDown: tap == null ? null : (_) => _press(true),
            onTapUp: tap == null ? null : (_) => _press(false),
            onTapCancel: tap == null ? null : () => _press(false),
            child: widget.builder(
              context,
              pressed: _pressed,
              hovered: _hovered,
            ),
          ),
        ),
      ),
    );
  }
}
