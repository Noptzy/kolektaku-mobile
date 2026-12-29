import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/downloads.dart';
import '../downloads/download_playing_button.dart';
import 'episode_loader.dart';
import 'watch_heading.dart';
import 'watch_labels.dart';

const sourceButtonHeight = 52.0;

class WatchInfo extends StatelessWidget {
  const WatchInfo({
    super.key,
    required this.loaded,
    required this.title,
    required this.episodeLine,
    this.synopsis,
    this.playing = (source: null, server: null),
    this.onChangeServer,
    this.downloadTarget,
    this.showSource = true,
  });

  final LoadedEpisode? loaded;
  final String title;
  final String episodeLine;
  final String? synopsis;
  final PlayingParts playing;
  final VoidCallback? onChangeServer;
  final DownloadTargetDto? downloadTarget;
  final bool showSource;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(Spacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Spacing.sm,
        children: [
          if (loaded?.switchedFrom != null)
            const ShadAlert(
              key: Key('switched-notice'),
              title: Text('Diputar dari sumber lain'),
              description: Text('Sumber sebelumnya sedang bermasalah.'),
            ),
          WatchHeading(
            title: title,
            episodeLine: episodeLine,
            synopsis: synopsis,
          ),
          if (showSource)
            IntrinsicHeight(
              child: Row(
                spacing: Spacing.sm,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SourceButton(
                      source:
                          playing.source ?? playing.server ?? 'Pilih server',
                      server: playing.source == null ? null : playing.server,
                      onPressed: onChangeServer,
                    ),
                  ),
                  if (downloadTarget != null)
                    DownloadPlayingButton(
                      target: downloadTarget!,
                      stream: loaded?.stream,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class SourceButton extends StatelessWidget {
  const SourceButton({
    super.key,
    required this.source,
    this.server,
    this.onPressed,
  });

  final String source;
  final String? server;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final muted = theme.colorScheme.mutedForeground;
    final detail = server;
    return ShadButton.outline(
      key: const Key('change-server'),
      onPressed: onPressed,
      width: double.infinity,
      height: sourceButtonHeight,
      mainAxisAlignment: MainAxisAlignment.start,
      padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
      gap: Spacing.sm,
      leading: Icon(LucideIcons.radio, size: 18, color: muted),
      trailing: Icon(LucideIcons.chevronsUpDown, size: 16, color: muted),
      child: Expanded(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              source,
              key: const Key('playing-label'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.small.copyWith(
                color: theme.colorScheme.foreground,
              ),
            ),
            if (detail != null)
              Text(
                detail,
                key: const Key('playing-server'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.muted.copyWith(
                  fontSize: 12,
                  color: muted,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
