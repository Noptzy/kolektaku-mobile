import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'menu_panel.dart';

export 'menu_panel.dart' show MenuChoice;

const _gap = 8.0;
const _edge = 8.0;
const _leastHeight = 200.0;

Future<T?> showAnchoredMenu<T>(
  BuildContext anchor, {
  required String label,
  required List<MenuChoice<T>> choices,
}) {
  final navigator = Navigator.of(anchor);
  final box = anchor.findRenderObject()! as RenderBox;
  final ground = navigator.context.findRenderObject()! as RenderBox;
  final place = box.localToGlobal(Offset.zero, ancestor: ground) & box.size;
  return navigator.push(
    _MenuRoute<T>(
      place: place,
      label: label,
      choices: choices,
      theme: ShadTheme.of(anchor, listen: false),
    ),
  );
}

class _MenuRoute<T> extends PopupRoute<T> {
  _MenuRoute({
    required this.place,
    required this.label,
    required this.choices,
    required this.theme,
  });

  final Rect place;
  final String label;
  final List<MenuChoice<T>> choices;
  final ShadThemeData theme;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  String get barrierLabel => 'Tutup menu';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 160);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> a,
    Animation<double> b,
  ) => ShadTheme(
    data: theme,
    child: CustomSingleChildLayout(
      delegate: _MenuPlace(place),
      child: MenuPanel<T>(
        label: label,
        choices: choices,
        leastWidth: place.width,
      ),
    ),
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondary,
    Widget child,
  ) => FadeTransition(opacity: animation, child: child);
}

class _MenuPlace extends SingleChildLayoutDelegate {
  const _MenuPlace(this.anchor);

  final Rect anchor;

  double _below(Size screen) => screen.height - anchor.bottom - _gap - _edge;

  bool _opensDown(Size screen) =>
      _below(screen) >= _leastHeight || _below(screen) >= anchor.top;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final screen = constraints.biggest;
    final height = _opensDown(screen)
        ? _below(screen)
        : anchor.top - _gap - _edge;
    return BoxConstraints(
      maxWidth: screen.width - _edge * 2,
      maxHeight: max(height, menuRowHeight),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size child) => Offset(
    anchor.left.clamp(_edge, max(_edge, size.width - child.width - _edge)),
    _opensDown(size)
        ? anchor.bottom + _gap
        : max(_edge, anchor.top - _gap - child.height),
  );

  @override
  bool shouldRelayout(_MenuPlace old) => old.anchor != anchor;
}
