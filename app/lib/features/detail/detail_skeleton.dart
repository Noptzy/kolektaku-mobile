import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/screen_room.dart';
import '../../widgets/faded_art.dart';
import '../../widgets/skeleton.dart';
import 'face/face_art.dart';
import 'page/phone_title_tools.dart';
import 'page/title_page.dart';
import 'page/title_tools.dart';

const _bars = [(200.0, 32.0), (240.0, 16.0), (180.0, 16.0)];
const _lines = 4;

class DetailSkeleton extends StatelessWidget {
  const DetailSkeleton({super.key, this.animate = true, this.isBook = false});

  final bool animate;
  final bool isBook;

  Widget _bar(double height, {double? width, double radius = 8}) =>
      Skeleton(width: width, height: height, radius: radius, animate: animate);

  @override
  Widget build(BuildContext context) {
    final room = ScreenRoom.of(context);
    final height = faceArtHeight(MediaQuery.sizeOf(context), wide: room.wide);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [
        for (final (width, tall) in _bars) _bar(tall, width: width),
        Row(
          spacing: 8,
          children: [for (var i = 0; i < 3; i++) _bar(30, width: 74)],
        ),
        for (var line = 0; line < _lines; line++) _bar(14, radius: 4),
      ],
    );
    final page = SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Stack(
        children: [
          FadedArt(
            from: room.wide ? 0.18 : 0.38,
            to: room.wide ? 0.84 : 0.8,
            child: _bar(height, radius: 0),
          ),
          Padding(
            padding: room.sides.copyWith(
              top: height - (room.wide ? wideOverlap : phoneOverlap),
            ),
            child: room.wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 32,
                    children: [
                      _bar(360, width: 240, radius: 24),
                      Expanded(child: words),
                    ],
                  )
                : words,
          ),
        ],
      ),
    );
    return ColoredBox(
      color: ShadTheme.of(context).colorScheme.background,
      child: room.wide
          ? Stack(
              children: [
                page,
                Positioned(
                  left: room.left,
                  top: MediaQuery.paddingOf(context).top + 20,
                  child: const GlassBackButton(),
                ),
              ],
            )
          : Stack(
              children: [
                page,
                PhoneToolsPlace(tools: TitleTools.waiting(isBook: isBook)),
              ],
            ),
    );
  }
}
