import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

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

class _CatLoaderState extends State<CatLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: catLoopMillis),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _loop
        ..stop()
        ..value = 0;
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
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
                child: AnimatedBuilder(
                  animation: _loop,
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
