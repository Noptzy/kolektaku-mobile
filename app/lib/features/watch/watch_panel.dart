import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_color_scheme.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';

const watchPanelWidth = 420.0;
const _gap = 28.0;
const _inside = 16.0;

class WatchPanel extends StatelessWidget {
  const WatchPanel({super.key, required this.slivers, this.scroll});

  final List<Widget> slivers;
  final ScrollController? scroll;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
    child: SizedBox(
      width: watchPanelWidth,
      child: ClipRRect(
        key: const Key('watch-panel'),
        borderRadius: BorderRadius.circular(Radii.sheet),
        child: ColoredBox(
          color: ShadTheme.of(context).colorScheme.low,
          child: RoomScope(
            left: _inside,
            right: _inside,
            child: CustomScrollView(
              controller: scroll,
              shrinkWrap: true,
              slivers: [
                const SliverToBoxAdapter(child: SizedBox(height: _inside)),
                for (final (index, part) in slivers.indexed)
                  SliverPadding(
                    padding: EdgeInsets.only(top: index == 0 ? 0 : _gap),
                    sliver: part,
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: _inside)),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
