import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/loop_clock.dart';
import 'cat_loader_motion.dart';
import 'cat_loader_painter.dart';

const catFaceAsset = 'assets/brand/kolektaku-cat-transparent.png';
const _faceShare = 0.64;
const _facePixels = 256;

class CatLoader extends StatefulWidget {
  const CatLoader({super.key, this.size = 84});

  final double size;

  @override
  State<CatLoader> createState() => _CatLoaderState();
}

class _CatLoaderState extends State<CatLoader> {
  final LoopClock _loop = LoopClock(
    const Duration(milliseconds: catLoopMillis),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loop.follow(context);
    if (MediaQuery.disableAnimationsOf(context)) _loop.rewind();
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  Widget _face(BuildContext context, Widget? child) {
    final pose = catPoseAt(_loop.value);
    return Transform(
      alignment: const Alignment(0, 0.8),
      transform: Matrix4.identity()
        ..translateByDouble(0, -pose.lift * widget.size, 0, 1)
        ..rotateZ(-pose.tilt)
        ..scaleByDouble(pose.wide, pose.tall, 1, 1),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return Semantics(
      label: 'Memuat',
      liveRegion: true,
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: SizedBox.square(
            dimension: widget.size,
            child: CustomPaint(
              painter: CatPlatePainter(
                loop: _loop,
                plate: scheme.primary,
                ring: scheme.foreground,
              ),
              foregroundPainter: CatSnackPainter(
                loop: _loop,
                color: scheme.foreground,
              ),
              child: Center(
                child: ListenableBuilder(
                  listenable: _loop,
                  builder: _face,
                  child: Image.asset(
                    catFaceAsset,
                    width: widget.size * _faceShare,
                    cacheWidth: _facePixels,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
