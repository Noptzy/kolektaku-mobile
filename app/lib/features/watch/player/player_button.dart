import 'package:flutter/widgets.dart';

import '../../../widgets/touch_feel.dart';
import 'player_glass.dart';

const playerWhite = Color(0xFFFFFFFF);
const toolSize = 44.0;
const _asleep = 0.45;
const _hoverGlow = 0.08;
const _pressGlow = 0.12;

class PlayerButton extends StatelessWidget {
  const PlayerButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.size = toolSize,
    this.glass = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final double size;
  final bool glass;

  @override
  Widget build(BuildContext context) {
    final face = TouchFeel(
      onTap: onTap,
      label: label,
      builder: (context, {required pressed, required hovered}) =>
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: playerWhite.withValues(
                alpha: onTap == null
                    ? 0
                    : pressed
                    ? _pressGlow
                    : hovered
                    ? _hoverGlow
                    : 0,
              ),
            ),
            child: Icon(icon, size: 24, color: playerWhite),
          ),
    );
    return Opacity(
      opacity: onTap == null ? _asleep : 1,
      child: glass ? PlayerGlass(radius: size / 2, child: face) : face,
    );
  }
}
