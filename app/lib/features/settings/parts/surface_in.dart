import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

const _rise = 22.0;
const _small = 0.04;
const _faint = 0.8;
const _doneAt = 0.9;

double surfaceProgress({
  required double top,
  required double height,
  required double viewport,
}) {
  if (height <= 0) return 1;
  return ((viewport - top) / (height * _doneAt)).clamp(0.0, 1.0);
}

class SurfaceIn extends StatelessWidget {
  const SurfaceIn({super.key, required this.child, this.still = false});

  final Widget child;
  final bool still;

  @override
  Widget build(BuildContext context) {
    if (still || MediaQuery.disableAnimationsOf(context)) return child;
    final position = Scrollable.maybeOf(context)?.position;
    if (position == null) return child;
    return _Surface(position: position, child: child);
  }
}

class _Surface extends SingleChildRenderObjectWidget {
  const _Surface({required this.position, super.child});

  final ScrollPosition position;

  @override
  _RenderSurface createRenderObject(BuildContext context) =>
      _RenderSurface(position);

  @override
  void updateRenderObject(BuildContext context, _RenderSurface renderObject) =>
      renderObject.position = position;
}

class _RenderSurface extends RenderProxyBox {
  _RenderSurface(this._position);

  ScrollPosition _position;
  final LayerHandle<OpacityLayer> _faded = LayerHandle();

  set position(ScrollPosition value) {
    if (value == _position) return;
    if (attached) _position.removeListener(markNeedsPaint);
    _position = value;
    if (attached) _position.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _position.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _position.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void dispose() {
    _faded.layer = null;
    super.dispose();
  }

  double _progress() {
    final view = RenderAbstractViewport.maybeOf(this);
    if (view is! RenderBox || !_position.hasPixels) return 1;
    final area = view as RenderBox;
    return surfaceProgress(
      top: localToGlobal(Offset.zero, ancestor: area).dy,
      height: size.height,
      viewport: area.size.height,
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final progress = _progress();
    if (progress >= 1) {
      _faded.layer = null;
      super.paint(context, offset);
      return;
    }
    final left = 1 - progress;
    final scale = 1 - _small * left;
    final center = size.center(Offset.zero);
    final move = Matrix4.identity()
      ..translateByDouble(center.dx, center.dy + _rise * left, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1)
      ..translateByDouble(-center.dx, -center.dy, 0, 1);
    _faded.layer = context.pushOpacity(
      offset,
      ((1 - _faint * left) * 255).round(),
      (inner, at) =>
          inner.pushTransform(needsCompositing, at, move, super.paint),
      oldLayer: _faded.layer,
    );
  }
}
