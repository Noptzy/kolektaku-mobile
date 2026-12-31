import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

class EvenRow extends MultiChildRenderObjectWidget {
  const EvenRow({
    super.key,
    required this.columns,
    required this.gap,
    required super.children,
  });

  final int columns;
  final double gap;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderEvenRow(columns, gap);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderEvenRow).fit(columns, gap);
}

class _Place extends ContainerBoxParentData<RenderBox> {}

class _RenderEvenRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _Place>,
        RenderBoxContainerDefaultsMixin<RenderBox, _Place> {
  _RenderEvenRow(this._columns, this._gap);

  int _columns;
  double _gap;

  void fit(int columns, double gap) {
    if (_columns == columns && _gap == gap) return;
    _columns = columns;
    _gap = gap;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _Place) child.parentData = _Place();
  }

  @override
  void performLayout() {
    final width = (constraints.maxWidth - _gap * (_columns - 1)) / _columns;
    var tallest = 0.0;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      child.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);
      tallest = max(tallest, child.size.height);
    }
    var left = 0.0;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      if (child.size.height < tallest) {
        child.layout(
          BoxConstraints.tightFor(width: width, height: tallest),
          parentUsesSize: true,
        );
      }
      (child.parentData! as _Place).offset = Offset(left, 0);
      left += width + _gap;
    }
    size = constraints.constrain(Size(constraints.maxWidth, tallest));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
