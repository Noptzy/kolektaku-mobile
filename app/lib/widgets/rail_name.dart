import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/kolektaku_color_scheme.dart';
import '../core/theme/kolektaku_text.dart';
import '../core/theme/kolektaku_tokens.dart';

const _time = Duration(milliseconds: 160);

class RailName extends StatelessWidget {
  const RailName(this.label, {super.key, required this.shown});

  final String label;
  final bool shown;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final still = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      child: ExcludeSemantics(
        child: AnimatedOpacity(
          opacity: shown ? 1 : 0,
          duration: _time,
          child: AnimatedSlide(
            offset: Offset(shown || still ? 0 : -0.08, 0),
            duration: _time,
            curve: Motion.out,
            child: Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: scheme.pick,
                  borderRadius: Radii.chipShape,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: Spacing.sm,
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    style: words(13, 18, weight: 600, color: scheme.onPick),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
