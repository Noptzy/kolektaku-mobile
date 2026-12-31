import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/kolektaku_color_scheme.dart';
import '../core/theme/kolektaku_text.dart';
import '../core/theme/screen_room.dart';
import 'joined_cell.dart';

typedef JoinedToggle = ({
  Key key,
  String label,
  IconData icon,
  bool on,
  VoidCallback onTap,
});

class JoinedToggles extends StatelessWidget {
  const JoinedToggles({super.key, required this.toggles});

  final List<JoinedToggle> toggles;

  @override
  Widget build(BuildContext context) {
    final wide = ScreenRoom.of(context).wide;
    final scheme = ShadTheme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: joinedGap,
      children: [
        for (final (index, toggle) in toggles.indexed)
          JoinedCell(
            key: toggle.key,
            first: index == 0,
            last: index == toggles.length - 1,
            selected: toggle.on,
            label: toggle.label,
            padding: wide ? 18 : 12,
            onTap: toggle.onTap,
            child: _content(
              toggle,
              wide,
              toggle.on ? scheme.onPrimaryContainer : scheme.foreground,
            ),
          ),
      ],
    );
  }

  Widget _content(JoinedToggle toggle, bool wide, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 7,
    children: [
      Icon(toggle.icon, size: 20, color: color),
      if (wide)
        Text(
          toggle.label,
          maxLines: 1,
          style: words(15, 20, weight: 600, color: color),
        ),
    ],
  );
}
