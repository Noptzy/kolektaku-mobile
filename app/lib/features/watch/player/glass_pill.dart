import 'package:flutter/widgets.dart';

import '../../../core/theme/kolektaku_text.dart';
import '../../../widgets/touch_feel.dart';
import 'player_button.dart';
import 'player_glass.dart';

class GlassPill extends StatelessWidget {
  const GlassPill({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => PlayerGlass(
    radius: toolSize / 2,
    child: TouchFeel(
      onTap: onTap,
      label: label,
      builder: (context, {required pressed, required hovered}) => Container(
        height: toolSize,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        color: playerWhite.withValues(alpha: pressed || hovered ? 0.1 : 0),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            if (icon case final mark?) Icon(mark, size: 20, color: playerWhite),
            Flexible(
              child: ExcludeSemantics(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: words(
                    14,
                    20,
                    weight: 500,
                    spacing: 0.1,
                    color: playerWhite,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
