import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/episodes.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import '../home/resume_card.dart';
import 'episode_info_map.dart';
import 'episode_thumb.dart';

class EpisodeLine extends StatelessWidget {
  const EpisodeLine({
    super.key,
    required this.unit,
    required this.kind,
    required this.info,
    required this.progress,
    required this.nowPlaying,
    required this.art,
  });

  final UnitDto unit;
  final MediaKindDto kind;
  final EpisodeInfoDto? info;
  final ProgressDto? progress;
  final bool nowPlaying;
  final String? art;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final scheme = theme.colorScheme;
    final fraction = progress == null ? null : resumeFraction(progress!);
    final done = progress?.completed ?? false;
    final meta = episodeMeta(info);
    final subtitle = [
      ?rowSubtitle(unit, info, kind),
      if (meta.isNotEmpty) meta,
    ].join(' · ');
    return Row(
      spacing: Spacing.md,
      children: [
        EpisodeThumb(
          number: unit.number,
          url: info?.thumbnailUrl,
          score: info?.score,
          art: art,
          done: done,
          nowPlaying: nowPlaying,
        ),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Spacing.xs,
            children: [
              Text(
                rowTitle(unit, info, kind),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.cardTitle.copyWith(
                  fontSize: 14,
                  color: done ? scheme.mutedForeground : scheme.foreground,
                ),
              ),
              if (subtitle.isNotEmpty || nowPlaying)
                Text(
                  nowPlaying ? 'Sedang diputar' : subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.cardMeta.copyWith(
                    color: nowPlaying ? scheme.primary : scheme.mutedForeground,
                  ),
                ),
              if (fraction != null && !done)
                ShadProgress(value: fraction, minHeight: 3),
            ],
          ),
        ),
      ],
    );
  }
}
