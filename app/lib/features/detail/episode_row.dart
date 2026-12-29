import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/episodes.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import '../../widgets/pressable.dart';
import '../../widgets/translated_text.dart';
import 'episode_info_map.dart';
import 'episode_line.dart';

const episodeRowHeight = 96.0;

class EpisodeRow extends StatelessWidget {
  const EpisodeRow({
    super.key,
    required this.unit,
    required this.kind,
    required this.onTap,
    this.info,
    this.note,
    this.progress,
    this.highlighted = false,
    this.nowPlaying = false,
    this.art,
  });

  final UnitDto unit;
  final MediaKindDto kind;
  final VoidCallback onTap;
  final EpisodeInfoDto? info;
  final EpisodeNote? note;
  final ProgressDto? progress;
  final bool highlighted;
  final bool nowPlaying;
  final String? art;

  @override
  Widget build(BuildContext context) {
    final summary = note?.summary ?? '';
    return SizedBox(
      height: summary.isEmpty ? episodeRowHeight : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Spacing.screenGutter,
          vertical: Spacing.xs,
        ),
        child: Pressable(
          onTap: onTap,
          label: rowTitle(unit, info, kind),
          minSize: 56,
          child: _card(context, summary),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, String summary) {
    final theme = ShadTheme.of(context);
    final scheme = theme.colorScheme;
    final emphasised = highlighted || nowPlaying;
    final line = EpisodeLine(
      unit: unit,
      kind: kind,
      info: info,
      meta: note?.meta ?? '',
      progress: progress,
      nowPlaying: nowPlaying,
      art: art,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.card,
        borderRadius: Radii.cardShape,
        border: Border.all(
          color: emphasised ? scheme.primary : scheme.border,
          width: emphasised ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Spacing.sm),
        child: summary.isEmpty
            ? line
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: Spacing.sm,
                children: [
                  line,
                  TranslatedText(
                    text: summary,
                    showNote: false,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.muted,
                  ),
                ],
              ),
      ),
    );
  }
}
