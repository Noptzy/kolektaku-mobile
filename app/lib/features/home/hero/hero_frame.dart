import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/fine_gradient.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../core/theme/screen_room.dart';
import '../../../widgets/faded_art.dart';
import 'hero_brand.dart';

const _overlap = 202.0;
const _wideBottom = 36.0;
const _roomyWidth = 1240.0;

double heroHeight(Size screen, {required bool wide}) => wide
    ? (screen.height * 0.82).clamp(520.0, 860.0)
    : (screen.height * 0.6).clamp(400.0, 560.0);

class HeroFrame extends StatelessWidget {
  const HeroFrame({
    super.key,
    required this.art,
    required this.panel,
    this.picks,
  });

  final Widget art;
  final Widget panel;
  final Widget? picks;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final room = ScreenRoom.of(context);
    final height = heroHeight(screen, wide: room.wide);
    final dots = picks;
    if (!room.wide) {
      return Stack(
        children: [
          SizedBox(
            height: height,
            child: FadedArt(from: 0.46, to: 0.94, child: art),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              Spacing.screenGutter,
              height - _overlap,
              Spacing.screenGutter,
              0,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 6,
              children: [panel, ?dots],
            ),
          ),
        ],
      );
    }
    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          FadedArt(from: 0.55, to: 0.98, child: art),
          const IgnorePointer(child: _SideShade()),
          Positioned(left: room.left, top: 20, child: const HeroBrand()),
          Positioned(
            left: room.left,
            right: room.right,
            bottom: _wideBottom,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 48,
              children: [
                SizedBox(
                  width: screen.width >= _roomyWidth ? 480 : 400,
                  child: panel,
                ),
                if (dots != null)
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      heightFactor: 1,
                      child: dots,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SideShade extends StatelessWidget {
  const _SideShade();

  @override
  Widget build(BuildContext context) {
    final ground = ShadTheme.of(context).colorScheme.background;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: fineGradient([
          (0, ground.withValues(alpha: 0.9)),
          (0.28, ground.withValues(alpha: 0.78)),
          (0.62, ground.withValues(alpha: 0)),
        ]),
      ),
    );
  }
}
