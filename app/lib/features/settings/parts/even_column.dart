import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

class EvenColumn extends MultiChildRenderObjectWidget {
  const EvenColumn({
    super.key,
    required this.spacing,
    this.fixed = 0,
    required super.children,
  });

  final double spacing;
  final int fixed;

  @override
  RenderEvenColumn createRenderObject(BuildContext context) =>
      RenderEvenColumn(spacing, fixed);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderEvenColumn renderObject,
  ) => renderObject.update(spacing, fixed);
}

class _Place extends ContainerBoxParentData<RenderBox> {}

typedef _Measure = Size Function(RenderBox child, BoxConstraints limits);

class RenderEvenColumn extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _Place>,
        RenderBoxContainerDefaultsMixin<RenderBox, _Place> {
  RenderEvenColumn(this._spacing, this._fixed);

  double _spacing;
  int _fixed;

  void update(double spacing, int fixed) {
    if (spacing == _spacing && fixed == _fixed) return;
    _spacing = spacing;
    _fixed = fixed;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _Place) child.parentData = _Place();
  }

  double _stacked(double Function(RenderBox child) heightOf) {
    var total = 0.0;
    var seen = 0;
    for (final child in getChildrenAsList()) {
      final height = heightOf(child);
      if (height <= 0) continue;
      total += height;
      seen++;
    }
    return total + _spacing * math.max(0, seen - 1);
  }

  double _widest(double Function(RenderBox child) widthOf) =>
      getChildrenAsList().fold(0, (best, one) => math.max(best, widthOf(one)));

  @override
  double computeMinIntrinsicWidth(double height) =>
      _widest((child) => child.getMinIntrinsicWidth(double.infinity));

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _widest((child) => child.getMaxIntrinsicWidth(double.infinity));

  @override
  double computeMinIntrinsicHeight(double width) =>
      _stacked((child) => child.getMaxIntrinsicHeight(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) =>
      _arrange(constraints, (child, limits) => child.getDryLayout(limits));

  Size _arrange(
    BoxConstraints limits,
    _Measure measure, {
    void Function(RenderBox child, double top)? place,
  }) {
    final loose = BoxConstraints.tightFor(width: limits.maxWidth);
    final children = getChildrenAsList();
    final heights = [
      for (final child in children) measure(child, loose).height,
    ];
    final shown = heights.where((height) => height > 0).length;
    final growing = [
      for (final (index, height) in heights.indexed)
        height > 0 && index >= _fixed,
    ];
    final natural =
        heights.fold(0.0, (sum, one) => sum + one) +
        _spacing * math.max(0, shown - 1);
    final extra = math.max(0.0, limits.minHeight - natural);
    final sharers = growing.where((one) => one).length;
    final share = sharers == 0 ? 0.0 : extra / sharers;
    var top = 0.0;
    for (final (index, child) in children.indexed) {
      final height = heights[index];
      final grown = growing[index] ? height + share : height;
      if (place != null) {
        if (grown != height) {
          measure(child, loose.tighten(height: grown));
        }
        place(child, top);
      }
      if (height > 0) top += grown + _spacing;
    }
    return limits.constrain(
      Size(limits.maxWidth, math.max(natural, limits.minHeight)),
    );
  }

  @override
  void performLayout() {
    size = _arrange(
      constraints,
      (child, limits) {
        child.layout(limits, parentUsesSize: true);
        return child.size;
      },
      place: (child, top) =>
          (child.parentData! as _Place).offset = Offset(0, top),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
