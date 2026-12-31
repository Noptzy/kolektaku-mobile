import 'package:flutter/widgets.dart';

import 'kolektaku_tokens.dart';

const wideWidth = 840.0;
const wideHeight = 480.0;
const _railRoom = 124.0;
const _wideEdge = 28.0;

class ScreenRoom {
  const ScreenRoom._(this.wide, this.left, this.right);

  factory ScreenRoom.of(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= wideWidth && size.height >= wideHeight;
    final own = RoomScope._of(context);
    if (own != null) return ScreenRoom._(wide, own.left, own.right);
    return wide
        ? const ScreenRoom._(true, _railRoom, _wideEdge)
        : const ScreenRoom._(false, Spacing.screenGutter, Spacing.screenGutter);
  }

  final bool wide;
  final double left;
  final double right;

  double get sectionGap => wide ? 36 : 30;
  double get cardGap => wide ? 12 : 8;
  double get posterWidth =>
      wide ? Sizes.widePosterWidth : Sizes.railPosterWidth;
  double get openedWidth => wide ? 300 : 256;
  EdgeInsets get sides => EdgeInsets.only(left: left, right: right);
}

class RoomScope extends InheritedWidget {
  const RoomScope({
    super.key,
    required this.left,
    required this.right,
    required super.child,
  });

  final double left;
  final double right;

  static RoomScope? _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RoomScope>();

  @override
  bool updateShouldNotify(RoomScope old) =>
      old.left != left || old.right != right;
}
