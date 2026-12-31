import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import '../../widgets/pressable.dart';

const _narrowWidth = 40.0;

class SearchBarIcon extends StatelessWidget {
  const SearchBarIcon({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return Pressable(
      onTap: onTap,
      label: label,
      child: SizedBox(
        width: ScreenRoom.of(context).wide ? Sizes.touchTarget : _narrowWidth,
        height: Sizes.touchTarget,
        child: Icon(icon, size: 24, color: color ?? scheme.mutedForeground),
      ),
    );
  }
}
