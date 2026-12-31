import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../../core/theme/screen_room.dart';
import '../../../../widgets/swipe_sheet.dart';
import 'menu_frame.dart';

const _drop = 52.0;
const _edge = 8.0;
const _shade = Color(0x80000000);

typedef MenuBuilder = Widget Function(BuildContext context, VoidCallback close);

Future<void> showPlayerMenu(BuildContext anchor, {required MenuBuilder menu}) {
  final navigator = Navigator.of(anchor, rootNavigator: true);
  final box = anchor.findRenderObject()! as RenderBox;
  final ground = navigator.context.findRenderObject()! as RenderBox;
  return navigator.push<void>(
    _PlayerMenuRoute(
      wide: ScreenRoom.of(anchor).wide,
      place: box.localToGlobal(Offset.zero, ancestor: ground) & box.size,
      menu: menu,
      theme: ShadTheme.of(anchor, listen: false),
    ),
  );
}

class _PlayerMenuRoute extends PopupRoute<void> {
  _PlayerMenuRoute({
    required this.wide,
    required this.place,
    required this.menu,
    required this.theme,
  });

  final bool wide;
  final Rect place;
  final MenuBuilder menu;
  final ShadThemeData theme;

  @override
  Color? get barrierColor => wide ? null : _shade;

  @override
  bool get barrierDismissible => true;

  @override
  String get barrierLabel => 'Tutup menu';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 180);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> a,
    Animation<double> b,
  ) {
    final body = Builder(
      builder: (context) =>
          menu(context, () => Navigator.of(context).maybePop()),
    );
    return ShadTheme(
      data: theme,
      child: wide
          ? CustomSingleChildLayout(delegate: _MenuPlace(place), child: body)
          : Align(
              alignment: Alignment.bottomCenter,
              child: SwipeDismiss(child: body),
            ),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondary,
    Widget child,
  ) {
    final eased = CurvedAnimation(
      parent: animation,
      curve: const Cubic(0.05, 0.7, 0.1, 1),
    );
    return FadeTransition(
      opacity: eased,
      child: AnimatedBuilder(
        animation: eased,
        builder: (context, inner) => Transform.translate(
          offset: Offset(0, (1 - eased.value) * (wide ? 8 : 80)),
          child: inner,
        ),
        child: child,
      ),
    );
  }
}

class _MenuPlace extends SingleChildLayoutDelegate {
  const _MenuPlace(this.anchor);

  final Rect anchor;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        maxWidth: menuWidth,
        minWidth: menuWidth,
        maxHeight: min(
          menuHeight,
          max(0, constraints.maxHeight - anchor.top - _drop - _edge),
        ),
      );

  @override
  Offset getPositionForChild(Size size, Size child) => Offset(
    (anchor.right - child.width).clamp(
      _edge,
      max(_edge, size.width - child.width - _edge),
    ),
    anchor.top + _drop,
  );

  @override
  bool shouldRelayout(_MenuPlace old) => old.anchor != anchor;
}
