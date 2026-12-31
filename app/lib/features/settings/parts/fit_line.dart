import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

const _gap = 16.0;
const _runGap = 12.0;
const _longest = 0.6;

class FitLine extends MultiChildRenderObjectWidget {
  FitLine({
    super.key,
    required Widget words,
    required Widget control,
    this.wraps = true,
  }) : super(children: [words, control]);

  final bool wraps;

  @override
  RenderFitLine createRenderObject(BuildContext context) =>
      RenderFitLine(wraps);

  @override
  void updateRenderObject(BuildContext context, RenderFitLine renderObject) =>
      renderObject.wraps = wraps;
}

class _Place extends ContainerBoxParentData<RenderBox> {}

typedef _Measure = Size Function(RenderBox child, BoxConstraints limits);

class RenderFitLine extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _Place>,
        RenderBoxContainerDefaultsMixin<RenderBox, _Place> {
  RenderFitLine(this._wraps);

  bool _wraps;

  set wraps(bool value) {
    if (value == _wraps) return;
    _wraps = value;
    markNeedsLayout();
  }

  RenderBox get _words => firstChild!;
  RenderBox get _control => lastChild!;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _Place) child.parentData = _Place();
  }

  double _wish(RenderBox child) => child.getMaxIntrinsicWidth(double.infinity);

  bool _beside(double room) =>
      !_wraps || _wish(_words) + _gap + _wish(_control) <= room;

  double _controlWidth(double room) {
    final wish = _wish(_control).ceilToDouble();
    return _wraps ? wish : math.min(wish, room * _longest);
  }

  @override
  double computeMinIntrinsicWidth(double height) => math.max(
    _words.getMinIntrinsicWidth(height),
    _control.getMinIntrinsicWidth(height),
  );

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _wish(_words) + _gap + _wish(_control);

  @override
  double computeMinIntrinsicHeight(double width) {
    if (!width.isFinite) {
      return math.max(
        _words.getMaxIntrinsicHeight(width),
        _control.getMaxIntrinsicHeight(width),
      );
    }
    if (!_beside(width)) {
      return _words.getMaxIntrinsicHeight(width) +
          _runGap +
          _control.getMaxIntrinsicHeight(width);
    }
    final own = _controlWidth(width);
    return math.max(
      _words.getMaxIntrinsicHeight(width - _gap - own),
      _control.getMaxIntrinsicHeight(own),
    );
  }

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) =>
      _arrange(constraints, (child, limits) => child.getDryLayout(limits));

  Size _arrange(
    BoxConstraints limits,
    _Measure measure, {
    void Function(RenderBox child, Offset at)? place,
  }) {
    final room = limits.maxWidth;
    if (_beside(room)) {
      final own = measure(
        _control,
        BoxConstraints.tightFor(width: _controlWidth(room)),
      );
      final words = measure(
        _words,
        BoxConstraints.tightFor(width: room - _gap - own.width),
      );
      final height = math.max(
        limits.minHeight,
        math.max(own.height, words.height),
      );
      place?.call(_words, Offset(0, (height - words.height) / 2));
      place?.call(
        _control,
        Offset(room - own.width, (height - own.height) / 2),
      );
      return limits.constrain(Size(room, height));
    }
    final full = BoxConstraints.tightFor(width: room);
    final words = measure(_words, full);
    final own = measure(_control, full);
    final natural = words.height + _runGap + own.height;
    final height = math.max(limits.minHeight, natural);
    final top = (height - natural) / 2;
    place?.call(_words, Offset(0, top));
    place?.call(_control, Offset(0, top + words.height + _runGap));
    return limits.constrain(Size(room, height));
  }

  @override
  void performLayout() {
    size = _arrange(constraints, (child, limits) {
      child.layout(limits, parentUsesSize: true);
      return child.size;
    }, place: (child, at) => (child.parentData! as _Place).offset = at);
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
