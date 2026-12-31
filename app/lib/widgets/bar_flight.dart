import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/glass_tokens.dart';
import 'glass_surface.dart';

const _tag = 'bottom-bar';
const _leave = Interval(0, 0.4, curve: Curves.easeOut);
const _arrive = Interval(0.35, 1, curve: Curves.easeOut);

abstract interface class BarFace implements Widget {
  Widget bare(BuildContext context);

  Rect markIn(BuildContext context, Size size);
}

class BarHero extends StatelessWidget {
  const BarHero({super.key, required this.child});

  final BarFace child;

  @override
  Widget build(BuildContext context) => HeroMode(
    enabled: !MediaQuery.disableAnimationsOf(context),
    child: Hero(tag: _tag, flightShuttleBuilder: _fly, child: child),
  );
}

Widget _fly(
  BuildContext context,
  Animation<double> animation,
  HeroFlightDirection direction,
  BuildContext from,
  BuildContext to,
) => BarFlight(
  progress: direction == HeroFlightDirection.push
      ? animation
      : ReverseAnimation(animation),
  from: BarSide.of(from),
  to: BarSide.of(to),
);

class BarSide {
  const BarSide({
    required this.face,
    required this.size,
    required this.mark,
    required this.theme,
  });

  factory BarSide.of(BuildContext hero) {
    final face = (hero.widget as Hero).child as BarFace;
    final size = (hero.findRenderObject()! as RenderBox).size;
    return BarSide(
      face: face,
      size: size,
      mark: face.markIn(hero, size),
      theme: ShadTheme.of(hero, listen: false),
    );
  }

  final BarFace face;
  final Size size;
  final Rect mark;
  final ShadThemeData theme;

  Rect markWithin(double width) =>
      mark.shift(Offset((width - size.width) / 2, 0));
}

class BarFlight extends StatelessWidget {
  const BarFlight({
    super.key,
    required this.progress,
    required this.from,
    required this.to,
  });

  final Animation<double> progress;
  final BarSide from;
  final BarSide to;

  @override
  Widget build(BuildContext context) => ShadTheme(
    data: to.theme,
    child: GlassSurface(
      radius: BorderRadius.circular(DockMetrics.radius),
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: LayoutBuilder(
            builder: (context, box) => AnimatedBuilder(
              animation: progress,
              builder: (context, _) => Stack(
                children: [
                  _mark(box.maxWidth),
                  _side(from, 1 - _leave.transform(progress.value)),
                  _side(to, _arrive.transform(progress.value)),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _mark(double width) {
    final rect = Rect.lerp(
      from.markWithin(width),
      to.markWithin(width),
      progress.value,
    )!;
    return Positioned.fromRect(
      rect: rect,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Color.lerp(
            from.theme.colorScheme.primary,
            to.theme.colorScheme.primary,
            progress.value,
          ),
          borderRadius: BorderRadius.circular(rect.height / 2),
        ),
      ),
    );
  }

  Widget _side(BarSide side, double light) => Positioned.fill(
    child: Opacity(
      opacity: light,
      child: OverflowBox(
        minWidth: side.size.width,
        maxWidth: side.size.width,
        child: ShadTheme(
          data: side.theme,
          child: Builder(builder: side.face.bare),
        ),
      ),
    ),
  );
}
