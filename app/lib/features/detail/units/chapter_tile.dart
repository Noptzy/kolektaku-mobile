import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../src/rust/dto/library.dart';
import '../../../src/rust/dto/media.dart';
import '../../../src/rust/dto/sources.dart';
import '../../../widgets/touch_feel.dart';
import '../../home/resume_card.dart';
import '../../home/resume_labels.dart';
import '../episode_info_map.dart';
import 'unit_progress.dart';

class ChapterTile extends StatelessWidget {
  const ChapterTile({
    super.key,
    required this.unit,
    required this.kind,
    required this.progress,
    required this.current,
    required this.marked,
    required this.shape,
    required this.onTap,
  });

  final UnitDto unit;
  final MediaKindDto kind;
  final ProgressDto? progress;
  final bool current;
  final bool marked;
  final BorderRadius shape;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final seen = progress;
    final done = seen?.completed ?? false;
    final reading = seen != null && !done ? remainingLabel(seen) : null;
    final ink = current ? scheme.onPrimaryContainer : null;
    final quiet = ink ?? scheme.mutedForeground;
    return TouchFeel(
      onTap: onTap,
      builder: (context, {required pressed, required hovered}) =>
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: current
                  ? scheme.primaryContainer
                  : pressed || hovered
                  ? scheme.secondary
                  : scheme.card,
              borderRadius: shape,
              border: marked
                  ? Border.all(color: scheme.primary, width: 2)
                  : null,
            ),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 2,
                    children: [
                      Text(
                        rowTitle(unit, null, kind),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: words(
                          16,
                          24,
                          weight: 500,
                          spacing: 0.15,
                          color:
                              ink ??
                              (done
                                  ? scheme.mutedForeground
                                  : scheme.foreground),
                        ),
                      ),
                      if (reading != null) ...[
                        Text(
                          reading,
                          style: words(14, 20, spacing: 0.25, color: quiet),
                        ),
                        UnitProgress(share: resumeFraction(seen!) ?? 0),
                      ],
                    ],
                  ),
                ),
                if (done)
                  Text(
                    'Sudah dibaca',
                    style: words(
                      12,
                      16,
                      weight: 500,
                      spacing: 0.5,
                      color: quiet,
                    ),
                  ),
                Icon(
                  done ? AppIcons.check : AppIcons.right,
                  size: 20,
                  color: done ? ink ?? scheme.primary : quiet,
                ),
              ],
            ),
          ),
    );
  }
}
