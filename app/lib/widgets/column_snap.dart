import 'package:flutter/widgets.dart';

class ColumnSnap extends ScrollPhysics {
  const ColumnSnap({required this.step, super.parent});

  final double step;

  @override
  ColumnSnap applyTo(ScrollPhysics? ancestor) =>
      ColumnSnap(step: step, parent: buildParent(ancestor));

  double _target(ScrollMetrics position, double velocity) {
    final settled =
        parent
            ?.createBallisticSimulation(position, velocity)
            ?.x(double.maxFinite) ??
        position.pixels;
    final far = settled.isFinite ? settled : position.pixels;
    if (far >= position.maxScrollExtent) return position.maxScrollExtent;
    return ((far / step).round() * step).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (position.outOfRange) {
      return super.createBallisticSimulation(position, velocity);
    }
    final target = _target(position, velocity);
    if ((target - position.pixels).abs() < toleranceFor(position).distance) {
      return null;
    }
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: toleranceFor(position),
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}
