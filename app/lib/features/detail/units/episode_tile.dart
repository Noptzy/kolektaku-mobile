import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/dates.dart';
import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../src/rust/dto/episodes.dart';
import '../../../src/rust/dto/library.dart';
import '../../../src/rust/dto/media.dart';
import '../../../src/rust/dto/sources.dart';
import '../../../widgets/touch_feel.dart';
import '../../../widgets/translated_text.dart';
import '../../home/resume_card.dart';
import '../../home/resume_labels.dart';
import '../episode_info_map.dart';
import 'episode_still.dart';
import 'unit_progress.dart';

String episodeLine(UnitDto unit, EpisodeInfoDto? info, ProgressDto? progress) {
  final watching = progress != null && !progress.completed
      ? remainingLabel(progress)
      : null;
  final minutes = info?.minutes;
  final day = info?.airDay;
  return [
    ?rowSubtitle(unit, info, MediaKindDto.anime),
    if (watching != null)
      watching
    else ...[
      if (minutes != null && minutes > 0) '$minutes mnt',
      if (day != null) formatDay(day),
    ],
  ].join(' · ');
}

class EpisodeTile extends StatelessWidget {
  const EpisodeTile({
    super.key,
    required this.unit,
    required this.info,
    required this.progress,
    required this.art,
    required this.current,
    required this.marked,
    required this.shape,
    required this.onTap,
  });

  final UnitDto unit;
  final EpisodeInfoDto? info;
  final ProgressDto? progress;
  final String? art;
  final bool current;
  final bool marked;
  final BorderRadius shape;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final picture = info?.thumbnailUrl;
    final story = episodeSummary(info);
    final seen = progress;
    final done = seen?.completed ?? false;
    final line = current ? 'Sedang diputar' : episodeLine(unit, info, progress);
    final ink = current ? scheme.onPrimaryContainer : scheme.foreground;
    final quiet = current ? scheme.onPrimaryContainer : scheme.mutedForeground;
    return TouchFeel(
      onTap: onTap,
      builder: (context, {required pressed, required hovered}) =>
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.all(8),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Row(
                  spacing: 12,
                  children: [
                    EpisodeStill(
                      number: unit.number,
                      url: picture == null || picture.isEmpty ? art : picture,
                      score: info?.score,
                      done: done,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 2,
                        children: [
                          Text(
                            rowTitle(unit, info, MediaKindDto.anime),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: words(
                              15,
                              20,
                              weight: 500,
                              spacing: 0.15,
                              color: ink,
                            ),
                          ),
                          if (line.isNotEmpty)
                            Text(
                              line,
                              style: words(13, 18, spacing: 0, color: quiet),
                            ),
                          if (seen != null && !done)
                            UnitProgress(share: resumeFraction(seen) ?? 0),
                        ],
                      ),
                    ),
                  ],
                ),
                if (story.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
                    child: TranslatedText(
                      text: story,
                      showNote: false,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: words(13, 18, spacing: 0, color: ink),
                    ),
                  ),
              ],
            ),
          ),
    );
  }
}
