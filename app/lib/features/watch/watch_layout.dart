import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/screen_room.dart';
import '../detail/page/title_page.dart' show infoBesideWidth;
import '../../widgets/wide_frame.dart';
import 'watch_panel.dart';

const _overlap = 24.0;
const _headGap = 20.0;
const _lowLandscape = 520.0;
const _aspect = 16 / 9;
const _afterShelf = 20.0;
const _black = Color(0xFF000000);

bool hasWatchPanel(BuildContext context) =>
    ScreenRoom.of(context).wide &&
    MediaQuery.sizeOf(context).width >= infoBesideWidth;

typedef WatchParts = ({Widget head, List<Widget> side, List<Widget> more});

void fillFrame(BuildContext context, {required bool filled}) {
  final frame = FrameScope.of(context);
  if (frame == null || frame.filled.value == filled) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (context.mounted) frame.filled.value = filled;
  });
}

class WatchLayout extends StatelessWidget {
  const WatchLayout({
    super.key,
    required this.filled,
    required this.stage,
    required this.parts,
    this.panel,
  });

  final bool filled;
  final Widget stage;
  final WatchParts parts;
  final ScrollController? panel;

  @override
  Widget build(BuildContext context) {
    if (filled) return ColoredBox(color: _black, child: stage);
    final surface = ShadTheme.of(context).colorScheme.background;
    if (hasWatchPanel(context)) {
      return ColoredBox(
        color: surface,
        child: SafeArea(bottom: false, child: _panelled(context)),
      );
    }
    if (ScreenRoom.of(context).wide) {
      return ColoredBox(
        color: surface,
        child: SafeArea(bottom: false, child: _wide(context)),
      );
    }
    return ColoredBox(
      color: _black,
      child: SafeArea(
        bottom: false,
        child: ColoredBox(
          color: surface,
          child: LayoutBuilder(builder: _phone),
        ),
      ),
    );
  }

  List<Widget> _rest(BuildContext context) {
    final gap = ScreenRoom.of(context).sectionGap;
    return [
      SliverToBoxAdapter(child: parts.head),
      for (final part in parts.side) _below(gap, part),
      for (final (index, part) in parts.more.indexed)
        _below(
          index == 0 && parts.side.isNotEmpty ? gap + _afterShelf : gap,
          part,
        ),
      _end(context),
    ];
  }

  Widget _below(double gap, Widget part) => SliverPadding(
    padding: EdgeInsets.only(top: gap),
    sliver: part,
  );

  Widget _end(BuildContext context) => SliverToBoxAdapter(
    child: SizedBox(
      height:
          ScreenRoom.of(context).sectionGap +
          MediaQuery.paddingOf(context).bottom,
    ),
  );

  Widget _phone(BuildContext context, BoxConstraints box) {
    final low = box.maxWidth > box.maxHeight && box.maxHeight <= _lowLandscape;
    if (low) {
      return CustomScrollView(
        key: const Key('watch-page'),
        slivers: [
          SliverToBoxAdapter(
            child: SizedBox(height: box.maxHeight, child: stage),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: _headGap)),
          ..._rest(context),
        ],
      );
    }
    final height = box.maxWidth / _aspect;
    return Stack(
      children: [
        Positioned.fill(
          top: height - _overlap,
          child: CustomScrollView(
            key: const Key('watch-page'),
            slivers: [
              const SliverToBoxAdapter(
                child: SizedBox(height: _overlap + _headGap),
              ),
              ..._rest(context),
            ],
          ),
        ),
        Positioned(left: 0, right: 0, top: 0, height: height, child: stage),
      ],
    );
  }

  Widget _wide(BuildContext context) => CustomScrollView(
    key: const Key('watch-page'),
    slivers: [
      _stageSliver(const EdgeInsets.fromLTRB(12, 16, 16, _headGap)),
      _inset(
        const EdgeInsets.only(left: 12, right: 16),
        edge: 8,
        slivers: _rest,
      ),
    ],
  );

  Widget _inset(
    EdgeInsets around, {
    required double edge,
    required List<Widget> Function(BuildContext context) slivers,
  }) => SliverPadding(
    padding: around,
    sliver: RoomScope(
      left: edge,
      right: edge,
      child: Builder(
        builder: (context) => SliverMainAxisGroup(slivers: slivers(context)),
      ),
    ),
  );

  Widget _stageSliver(EdgeInsets around) => SliverToBoxAdapter(
    child: Padding(
      padding: around,
      child: AspectRatio(aspectRatio: _aspect, child: stage),
    ),
  );

  Widget _panelled(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: CustomScrollView(
          key: const Key('watch-page'),
          slivers: [
            _stageSliver(const EdgeInsets.fromLTRB(12, 16, 0, _headGap)),
            _inset(
              const EdgeInsets.only(left: 20, right: 8),
              edge: 0,
              slivers: (context) => [
                SliverToBoxAdapter(child: parts.head),
                for (final (index, part) in parts.more.indexed)
                  _below(index == 0 ? 28 : 36, part),
                _end(context),
              ],
            ),
          ],
        ),
      ),
      if (parts.side.isEmpty)
        const SizedBox(width: 16)
      else
        WatchPanel(slivers: parts.side, scroll: panel),
    ],
  );
}
