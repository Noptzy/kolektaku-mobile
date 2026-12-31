import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import '../downloads/download_play.dart';
import 'offline_cover.dart';
import 'offline_titles.dart';

String episodeChip(double episode) => episode == episode.roundToDouble()
    ? 'Eps ${episode.toInt()}'
    : 'Eps $episode';

class OfflineShelfView extends ConsumerWidget {
  const OfflineShelfView({super.key, required this.shelf});

  final OfflineShelf shelf;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ShadTheme.of(context);
    final count = shelf.episodes.length;
    return Padding(
      padding:
          ScreenRoom.of(context).sides +
          const EdgeInsets.symmetric(vertical: Spacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OfflineCover(shelf: shelf),
          const SizedBox(width: Spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Spacing.xs,
              children: [
                Text(
                  shelf.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.cardTitle,
                ),
                Text(
                  '$count episode tersimpan',
                  style: theme.textTheme.cardMeta.copyWith(
                    color: theme.colorScheme.mutedForeground,
                  ),
                ),
                Wrap(
                  spacing: Spacing.xs,
                  runSpacing: Spacing.xs,
                  children: [
                    for (final job in shelf.episodes)
                      ShadButton.outline(
                        key: Key('offline-play-${job.id}'),
                        size: ShadButtonSize.sm,
                        onPressed: () => playDownload(context, ref, job),
                        child: Text(episodeChip(job.target.episode)),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
