import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_text.dart';
import 'clock_format.dart';

const _above = 36.0;

class SeekBubble extends StatelessWidget {
  const SeekBubble({
    super.key,
    required this.target,
    required this.thumbX,
    this.current,
  });

  final Duration target;
  final Duration? current;
  final double thumbX;

  String _change(Duration from) {
    final change = target - from;
    return '${change.isNegative ? '−' : '+'}${formatClock(change.abs())}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return Positioned(
      left: thumbX,
      bottom: _above,
      child: FractionalTranslation(
        translation: const Offset(-0.5, 0),
        child: IgnorePointer(
          child: Container(
            key: const Key('seek-bubble'),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: ShapeDecoration(
              color: scheme.foreground,
              shape: const StadiumBorder(),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Text(
                  formatClock(target),
                  style: words(
                    14,
                    20,
                    weight: 500,
                    even: true,
                    color: scheme.background,
                  ),
                ),
                if (current case final from?)
                  Text(
                    _change(from),
                    style: words(
                      12,
                      16,
                      even: true,
                      color: scheme.background.withValues(alpha: 0.65),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
