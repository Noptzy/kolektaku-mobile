import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/screen_room.dart';
import '../../../widgets/faded_art.dart';
import '../../../widgets/title_picture.dart';

const _shade = 0.88;
const _shadeSolid = 0.35;
const _shadeRadius = Size(0.75, 0.85);
const _shadeCentre = Offset(0.3, 0.88);

double faceArtHeight(Size screen, {required bool wide}) => wide
    ? (screen.height * 0.66).clamp(420.0, 700.0)
    : (screen.height * 0.58).clamp(380.0, 540.0);

class FaceArt extends StatelessWidget {
  const FaceArt({
    super.key,
    required this.coverUrl,
    required this.wideUrl,
    required this.waiting,
    required this.onTap,
  });

  final String? coverUrl;
  final String? wideUrl;
  final bool waiting;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final wide = ScreenRoom.of(context).wide;
    final height = faceArtHeight(MediaQuery.sizeOf(context), wide: wide);
    final picture = TitlePicture(
      wide: wide,
      coverUrl: coverUrl,
      wideUrl: wideUrl,
      waiting: waiting,
    );
    if (wide) {
      return SizedBox(
        height: height,
        child: FadedArt(
          from: 0.18,
          to: 0.84,
          child: ClipRect(
            child: CustomPaint(
              foregroundPainter: _CornerShade(
                ShadTheme.of(context).colorScheme.background,
              ),
              child: picture,
            ),
          ),
        ),
      );
    }
    return Semantics(
      button: onTap != null,
      label: 'Lihat poster',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: height,
          child: FadedArt(from: 0.38, to: 0.8, child: picture),
        ),
      ),
    );
  }
}

class _CornerShade extends CustomPainter {
  const _CornerShade(this.ground);

  final Color ground;

  @override
  void paint(Canvas canvas, Size size) {
    final reach = Size(
      size.width * _shadeRadius.width,
      size.height * _shadeRadius.height,
    );
    final centre = Offset(
      size.width * _shadeCentre.dx,
      size.height * _shadeCentre.dy,
    );
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(centre.dx, centre.dy)
      ..scale(reach.width, reach.height);
    final unit = Rect.fromCircle(center: Offset.zero, radius: 1);
    canvas
      ..drawRect(
        unit.inflate(1),
        Paint()
          ..shader = RadialGradient(
            colors: [
              ground.withValues(alpha: _shade),
              ground.withValues(alpha: _shade),
              ground.withValues(alpha: 0),
            ],
            stops: const [0, _shadeSolid, 1],
          ).createShader(unit),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_CornerShade old) => old.ground != ground;
}
