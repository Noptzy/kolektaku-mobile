import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/glass_tokens.dart';
import '../../../core/theme/screen_room.dart';
import '../../../widgets/status_shade.dart';
import '../face/face_art.dart';
import 'phone_title_tools.dart';
import 'title_tools.dart';

const infoBesideWidth = 1180.0;
const _infoWidth = 380.0;
const _infoGap = 28.0;
const phoneOverlap = 84.0;
const wideOverlap = 280.0;
const _infoOverlap = 400.0;

bool infoSitsBeside(BuildContext context) =>
    ScreenRoom.of(context).wide &&
    MediaQuery.sizeOf(context).width >= infoBesideWidth;

typedef LeadBuilder = Widget Function(EdgeInsets sides);

class TitlePage extends StatelessWidget {
  const TitlePage({
    super.key,
    required this.art,
    required this.lead,
    required this.tools,
    required this.sections,
    this.info,
    this.below,
  });

  final Widget art;
  final LeadBuilder lead;
  final Widget? info;
  final TitleTools tools;
  final List<Widget> sections;
  final GlobalKey? below;

  @override
  Widget build(BuildContext context) {
    final room = ScreenRoom.of(context);
    final beside = infoSitsBeside(context) && info != null;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final scroll = StatusShade(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _head(context, room, beside: beside)),
          SliverToBoxAdapter(child: SizedBox(key: below)),
          if (info case final panel? when !beside)
            SliverPadding(
              padding: room.sides.copyWith(top: room.sectionGap),
              sliver: SliverToBoxAdapter(child: panel),
            ),
          for (final section in sections)
            SliverPadding(
              padding: EdgeInsets.only(top: room.sectionGap),
              sliver: section,
            ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: room.wide
                  ? room.sectionGap
                  : DockMetrics.gapAboveSystem +
                        phoneToolsHeight +
                        DockMetrics.contentGap +
                        bottom,
            ),
          ),
        ],
      ),
    );
    return ColoredBox(
      color: ShadTheme.of(context).colorScheme.background,
      child: room.wide
          ? scroll
          : Stack(
              children: [
                scroll,
                PhoneToolsPlace(tools: tools),
              ],
            ),
    );
  }

  Widget _head(BuildContext context, ScreenRoom room, {required bool beside}) {
    final height = faceArtHeight(MediaQuery.sizeOf(context), wide: room.wide);
    final top = MediaQuery.paddingOf(context).top;
    return Stack(
      children: [
        Positioned(left: 0, right: 0, top: 0, child: art),
        Padding(
          padding: EdgeInsets.only(
            top:
                height -
                (beside
                    ? _infoOverlap
                    : room.wide
                    ? wideOverlap
                    : phoneOverlap),
          ),
          child: beside ? _besideInfo(room) : lead(room.sides),
        ),
        if (room.wide)
          Positioned(
            left: room.left,
            top: top + 20,
            child: const GlassBackButton(),
          ),
      ],
    );
  }

  Widget _besideInfo(ScreenRoom room) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(top: _infoOverlap - wideOverlap),
          child: lead(EdgeInsets.only(left: room.left)),
        ),
      ),
      Padding(
        padding: EdgeInsets.only(left: _infoGap, right: room.right),
        child: SizedBox(width: _infoWidth, child: info),
      ),
    ],
  );
}
