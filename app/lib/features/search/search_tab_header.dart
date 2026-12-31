import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';

const searchRise = 12.0;
const _solid = 0.82;
const _wideBar = 480.0;

double searchBarHeight(ScreenRoom room) => room.wide ? 52 : 56;

double _bodyGap(ScreenRoom room) => room.wide ? Spacing.md : Spacing.sm;

double _headerHeight(ScreenRoom room) =>
    searchBarHeight(room) + (room.wide ? 28 : 24);

double searchBodyTop(BuildContext context) {
  final room = ScreenRoom.of(context);
  final rise = room.wide ? 0.0 : searchRise;
  return MediaQuery.paddingOf(context).top +
      rise +
      _headerHeight(room) +
      _bodyGap(room);
}

class SearchTabHeader extends StatelessWidget {
  const SearchTabHeader({super.key, required this.bar});

  final Widget bar;

  BoxDecoration _back(Color color, bool wide) => wide
      ? BoxDecoration(color: color)
      : BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color, color, color.withValues(alpha: 0)],
            stops: const [0, _solid, 1],
          ),
        );

  @override
  Widget build(BuildContext context) {
    final room = ScreenRoom.of(context);
    final safe = MediaQuery.paddingOf(context).top;
    return SizedBox(
      height: safe + _headerHeight(room),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: DecoratedBox(
              decoration: _back(
                ShadTheme.of(context).colorScheme.background,
                room.wide,
              ),
            ),
          ),
          Padding(
            padding: room.sides + EdgeInsets.only(top: safe),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: room.wide ? _wideBar : double.infinity,
                ),
                child: bar,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
