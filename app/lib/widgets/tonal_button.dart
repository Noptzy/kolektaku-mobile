import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/kolektaku_color_scheme.dart';
import '../core/theme/kolektaku_text.dart';
import 'touch_feel.dart';

const _height = 48.0;

class TonalButton extends StatelessWidget {
  const TonalButton({
    super.key,
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return TouchFeel(
      onTap: onTap,
      builder: (context, {required pressed, required hovered}) =>
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            constraints: const BoxConstraints(minHeight: _height),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            decoration: BoxDecoration(
              color: filled
                  ? scheme.primary.withValues(alpha: hovered ? 0.92 : 1)
                  : hovered
                  ? scheme.outline
                  : scheme.highest,
              borderRadius: BorderRadius.circular(
                pressed ? _height / 4 : _height / 2,
              ),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: words(
                14,
                20,
                weight: 500,
                spacing: 0.1,
                color: filled ? scheme.primaryForeground : scheme.foreground,
              ),
            ),
          ),
    );
  }
}
