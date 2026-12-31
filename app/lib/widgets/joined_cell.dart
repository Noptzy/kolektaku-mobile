import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/kolektaku_color_scheme.dart';
import 'touch_feel.dart';

const joinedHeight = 44.0;
const joinedGap = 3.0;
const _outer = 22.0;
const _inner = 8.0;
const _squeezed = 16.0;
const _length = Duration(milliseconds: 240);

class JoinedCell extends StatelessWidget {
  const JoinedCell({
    super.key,
    required this.first,
    required this.last,
    required this.selected,
    required this.label,
    required this.padding,
    required this.onTap,
    required this.child,
  });

  final bool first;
  final bool last;
  final bool selected;
  final String label;
  final double padding;
  final VoidCallback onTap;
  final Widget child;

  BorderRadius _shape(bool pressed) {
    if (pressed) return BorderRadius.circular(_squeezed);
    if (selected) return BorderRadius.circular(_outer);
    return BorderRadius.horizontal(
      left: Radius.circular(first ? _outer : _inner),
      right: Radius.circular(last ? _outer : _inner),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      child: TouchFeel(
        onTap: onTap,
        label: label,
        builder: (context, {required pressed, required hovered}) =>
            ExcludeSemantics(
              child: AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : _length,
                curve: Curves.easeOutCubic,
                constraints: const BoxConstraints(minHeight: joinedHeight),
                padding: EdgeInsets.symmetric(horizontal: padding),
                decoration: BoxDecoration(
                  color: selected
                      ? scheme.primaryContainer
                      : hovered
                      ? scheme.secondary
                      : scheme.card,
                  borderRadius: _shape(pressed),
                ),
                child: Align(heightFactor: 1, child: child),
              ),
            ),
      ),
    );
  }
}
