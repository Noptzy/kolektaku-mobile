import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

class WishedWidth extends SingleChildRenderObjectWidget {
  const WishedWidth({super.key, required this.width, super.child});

  final double width;

  @override
  RenderWishedWidth createRenderObject(BuildContext context) =>
      RenderWishedWidth(width);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderWishedWidth renderObject,
  ) => renderObject.width = width;
}

class RenderWishedWidth extends RenderProxyBox {
  RenderWishedWidth(this._width);

  double _width;

  set width(double value) {
    if (value == _width) return;
    _width = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMaxIntrinsicWidth(double height) => _width;
}
