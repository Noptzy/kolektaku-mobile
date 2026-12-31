import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/kolektaku_color_scheme.dart';
import '../core/theme/kolektaku_text.dart';
import '../core/theme/kolektaku_tokens.dart';
import 'touch_feel.dart';

typedef MainAction = ({
  Key? key,
  String label,
  IconData icon,
  VoidCallback? onTap,
});

typedef SideAction = ({
  Key? key,
  String label,
  IconData icon,
  bool on,
  VoidCallback? onTap,
});

const joinedButtonHeight = 54.0;
const _outer = 28.0;
const _squeezed = 18.0;
const _gap = 3.0;
const _sideWidth = 64.0;
const _asleep = 0.38;

class JoinedButtons extends StatelessWidget {
  const JoinedButtons({
    super.key,
    required this.main,
    this.sides = const [],
    this.mainMinWidth,
  });

  final MainAction? main;
  final List<SideAction> sides;
  final double? mainMinWidth;

  BorderRadius _shape(int index, bool pressed) {
    if (pressed) return BorderRadius.circular(_squeezed);
    final count = sides.length + (main == null ? 0 : 1);
    return Radii.joined(index, count, _outer);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final first = main;
    final least = mainMinWidth;
    return Row(
      mainAxisSize: least == null ? MainAxisSize.max : MainAxisSize.min,
      spacing: _gap,
      children: [
        if (first != null && least == null)
          Expanded(child: _main(first, scheme, 0))
        else if (first != null)
          Flexible(child: IntrinsicWidth(child: _main(first, scheme, least!))),
        for (final (index, side) in sides.indexed)
          _side(side, scheme, index + (first == null ? 0 : 1)),
      ],
    );
  }

  Widget _main(MainAction action, ShadColorScheme scheme, double least) =>
      _Face(
        key: action.key,
        label: action.label,
        onTap: action.onTap,
        color: scheme.primary,
        shape: (pressed) => _shape(0, pressed),
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: least),
          child: Padding(
            padding: const EdgeInsets.only(left: 22, right: 28),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: Spacing.sm,
              children: [
                Icon(action.icon, size: 24, color: scheme.primaryForeground),
                Flexible(
                  child: Text(
                    action.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: words(
                      16,
                      20,
                      weight: 650,
                      spacing: 0.1,
                      color: scheme.primaryForeground,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _side(SideAction action, ShadColorScheme scheme, int index) => _Face(
    key: action.key,
    label: action.label,
    selected: action.on,
    onTap: action.onTap,
    color: action.on ? scheme.primaryContainer : scheme.highest,
    shape: (pressed) => _shape(index, pressed),
    child: SizedBox(
      width: _sideWidth,
      child: Icon(
        action.icon,
        size: 24,
        color: action.on ? scheme.onPrimaryContainer : scheme.foreground,
      ),
    ),
  );
}

class _Face extends StatelessWidget {
  const _Face({
    super.key,
    required this.label,
    required this.onTap,
    required this.color,
    required this.shape,
    required this.child,
    this.selected,
  });

  final String label;
  final VoidCallback? onTap;
  final Color color;
  final BorderRadius Function(bool pressed) shape;
  final Widget child;
  final bool? selected;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: TouchFeel(
      onTap: onTap,
      label: label,
      builder: (context, {required pressed, required hovered}) =>
          ExcludeSemantics(
            child: Opacity(
              opacity: onTap == null ? _asleep : 1,
              child: AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : Motion.regular,
                height: joinedButtonHeight,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: shape(pressed),
                ),
                child: child,
              ),
            ),
          ),
    ),
  );
}
