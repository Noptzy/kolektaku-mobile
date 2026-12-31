import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_color_scheme.dart';
import '../../core/theme/screen_room.dart';
import '../detail/info/info_grid.dart';
import 'profile_facts_logic.dart';

const _acrossGap = 36.0;
const _wideTint = 0.86;

class ProfileFactBox extends StatelessWidget {
  const ProfileFactBox({super.key, required this.facts});

  final List<ShownFact> facts;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final wide = ScreenRoom.of(context).wide;
    final cells = [
      for (final fact in facts)
        NamedFact(
          key: Key('fact-${fact.kind.name}'),
          name: fact.name,
          child: Text(fact.value, style: infoValueStyle(scheme.foreground)),
        ),
    ];
    return Container(
      padding: wide
          ? const EdgeInsets.symmetric(vertical: 16, horizontal: 22)
          : const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      decoration: BoxDecoration(
        color: wide ? scheme.low.withValues(alpha: _wideTint) : scheme.low,
        borderRadius: BorderRadius.circular(24),
      ),
      child: wide
          ? Wrap(spacing: _acrossGap, runSpacing: infoLineGap, children: cells)
          : InfoGrid(
              cells: [for (final cell in cells) (child: cell, wide: false)],
            ),
    );
  }
}
