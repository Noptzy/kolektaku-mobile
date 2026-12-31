import 'package:flutter/widgets.dart';

import '../../../core/theme/glass_tokens.dart';
import '../../../core/theme/screen_room.dart';
import '../../../widgets/wide_frame.dart';

const _phoneShare = 0.54;
const _phoneMost = 260.0;
const _wideWidth = 360.0;
const _phoneEdge = 12.0;
const _wideEdge = 24.0;
const _aspect = 16 / 9;

class MiniPlace {
  const MiniPlace({required this.size, required this.bounds});

  factory MiniPlace.of(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final safe = MediaQuery.paddingOf(context);
    final wide = ScreenRoom.of(context).wide;
    final width = wide
        ? _wideWidth
        : (screen.width * _phoneShare).clamp(0.0, _phoneMost);
    final size = Size(width, width / _aspect);
    final edge = wide ? _wideEdge : _phoneEdge;
    final left = wide ? railRoom + edge : edge;
    final top = safe.top + edge;
    final low = wide ? safe.bottom + edge : DockMetrics.clearance(safe.bottom);
    return MiniPlace(
      size: size,
      bounds: Rect.fromLTRB(
        left,
        top,
        (screen.width - edge - size.width).clamp(left, double.infinity),
        (screen.height - low - size.height).clamp(top, double.infinity),
      ),
    );
  }

  final Size size;
  final Rect bounds;

  Offset at(Alignment corner) => Offset(
    corner.x < 0 ? bounds.left : bounds.right,
    corner.y < 0 ? bounds.top : bounds.bottom,
  );

  Offset inside(Offset spot) => Offset(
    spot.dx.clamp(bounds.left, bounds.right),
    spot.dy.clamp(bounds.top, bounds.bottom),
  );

  Alignment cornerNear(Offset spot) => Alignment(
    spot.dx < bounds.center.dx ? -1 : 1,
    spot.dy < bounds.center.dy ? -1 : 1,
  );
}
