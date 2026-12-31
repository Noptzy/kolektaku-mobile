import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../widgets/glass_edge.dart';

const phoneStageHeight = 208.0;
const _plateFill = 0.86;

class StageFrame extends StatelessWidget {
  const StageFrame({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: label,
    child: ExcludeSemantics(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Radii.sheet),
            child: ColoredBox(
              color: ShadTheme.of(context).colorScheme.low,
              child: MediaQuery.withNoTextScaling(child: child),
            ),
          ),
        ),
      ),
    ),
  );
}

class StagePlate extends StatelessWidget {
  const StagePlate({
    super.key,
    required this.child,
    required this.padding,
    this.radius = Radii.chip,
    this.color,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    return CustomPaint(
      foregroundPainter: GlassEdgePainter(shape),
      child: AnimatedContainer(
        duration: Motion.regular,
        padding: padding,
        decoration: BoxDecoration(
          color:
              color ??
              ShadTheme.of(context).colorScheme.card
                  .withValues(alpha: _plateFill),
          borderRadius: shape,
        ),
        child: child,
      ),
    );
  }
}

class StageLoop extends StatefulWidget {
  const StageLoop({
    super.key,
    required this.time,
    required this.builder,
    this.still = 0,
    this.sways = false,
    this.restartOn,
  });

  final Object? restartOn;
  final Duration time;
  final double still;
  final bool sways;
  final Widget Function(BuildContext context, double at) builder;

  @override
  State<StageLoop> createState() => _StageLoopState();
}

class _StageLoopState extends State<StageLoop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: widget.time,
  );

  @override
  void didUpdateWidget(StageLoop old) {
    super.didUpdateWidget(old);
    if (old.restartOn == widget.restartOn || !_loop.isAnimating) return;
    _loop
      ..value = 0
      ..repeat(reverse: widget.sways);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _loop
        ..stop()
        ..value = widget.still;
    } else if (!_loop.isAnimating) {
      _loop.repeat(reverse: widget.sways);
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _loop,
    builder: (context, _) => widget.builder(context, _loop.value),
  );
}

typedef StageStep = (double from, double to, double value);

double stagedValue(double at, List<StageStep> steps, Curve curve) {
  for (var index = 0; index < steps.length; index++) {
    final (from, to, value) = steps[index];
    if (at <= to) {
      if (at >= from || index == 0) return value;
      final (_, left, before) = steps[index - 1];
      final share = curve.transform(((at - left) / (from - left)).clamp(0, 1));
      return before + (value - before) * share;
    }
  }
  return steps.last.$3;
}
