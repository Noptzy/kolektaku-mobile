import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/loop_clock.dart';
import '../core/theme/kolektaku_color_scheme.dart';
import '../core/theme/kolektaku_tokens.dart';

const _breath = Duration(milliseconds: 1400);

class Skeleton extends StatefulWidget {
  const Skeleton({
    super.key,
    this.width,
    this.height,
    this.radius = Radii.poster,
    this.animate = true,
  });

  final double? width;
  final double? height;
  final double radius;
  final bool animate;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> {
  final LoopClock _clock = LoopClock(_breath, sways: true);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _clock.follow(context, wanted: widget.animate);
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, box) {
        final width =
            widget.width ?? (box.hasBoundedWidth ? box.maxWidth : null);
        return ListenableBuilder(
          listenable: _clock,
          builder: (context, child) => DecoratedBox(
            decoration: BoxDecoration(
              color: Color.lerp(
                scheme.secondary,
                scheme.low,
                Curves.easeInOut.transform(_clock.value),
              ),
              borderRadius: BorderRadius.circular(widget.radius),
            ),
            child: SizedBox(width: width, height: widget.height),
          ),
        );
      },
    );
  }
}
