import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/app_icons.dart';
import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import '../../src/rust/dto/downloads.dart';
import '../../widgets/poster.dart';
import 'download_logic.dart';

class DownloadRow extends StatelessWidget {
  const DownloadRow({
    super.key,
    required this.job,
    required this.onCancel,
    required this.onRetry,
    required this.onOpen,
    required this.onRemove,
    this.onPlay,
  });

  final DownloadDto job;
  final VoidCallback onCancel;
  final VoidCallback onRetry;
  final VoidCallback onOpen;
  final VoidCallback onRemove;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final muted = words(13, 18, color: theme.colorScheme.mutedForeground);
    final failed = job.phase == DownloadPhaseDto.failed;
    final status = job.bytes > BigInt.zero && isActive(job)
        ? '${phaseLabel(job)} · ${sizeLabel(job.bytes)}'
        : phaseLabel(job);
    return Padding(
      padding:
          ScreenRoom.of(context).sides +
          const EdgeInsets.symmetric(vertical: Spacing.sm),
      child: Row(
        spacing: Spacing.md,
        children: [
          SizedBox(
            width: 52,
            child: Poster(url: job.target.coverUrl, radius: 12),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  job.target.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: words(
                    15,
                    20,
                    weight: 500,
                    spacing: 0.15,
                    color: theme.colorScheme.foreground,
                  ),
                ),
                Text(episodeLabel(job.target), style: muted),
                Text(
                  status,
                  key: Key('download-status-${job.id}'),
                  style: failed
                      ? muted.copyWith(color: theme.colorScheme.destructive)
                      : muted,
                ),
                if (isActive(job))
                  Padding(
                    padding: const EdgeInsets.only(top: Spacing.xs),
                    child: ShadProgress(
                      value: job.phase == DownloadPhaseDto.queued
                          ? null
                          : job.progress,
                      minHeight: 4,
                    ),
                  ),
              ],
            ),
          ),
          ..._actions(theme.colorScheme.mutedForeground),
        ],
      ),
    );
  }

  List<Widget> _actions(Color ink) {
    Widget button(String key, IconData icon, VoidCallback onPressed) =>
        ShadIconButton.ghost(
          key: Key('$key-${job.id}'),
          icon: Icon(icon, size: 24),
          foregroundColor: ink,
          onPressed: onPressed,
        );
    return [
      if (isActive(job)) button('download-cancel', AppIcons.close, onCancel),
      if (canRetry(job)) button('download-retry', AppIcons.refresh, onRetry),
      if (job.phase == DownloadPhaseDto.done) ...[
        button('download-play', AppIcons.play, onPlay ?? onOpen),
        button('download-open', LucideIcons.externalLink, onOpen),
      ],
      if (!isActive(job)) button('download-remove', AppIcons.delete, onRemove),
    ];
  }
}
