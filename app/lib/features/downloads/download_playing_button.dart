import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../data/providers/download_providers.dart';
import '../../platform/stream_resolver.dart';
import '../../src/rust/dto/downloads.dart';
import '../watch/player/menu/menu_item.dart';
import '../watch/watch_request.dart';
import 'download_launch.dart';
import 'download_starter.dart';

DownloadTargetDto playingTarget(WatchRequest request) => DownloadTargetDto(
  reference: request.reference,
  kind: request.kind,
  title: request.title,
  episode: request.episode,
  coverUrl: request.coverUrl,
);

class DownloadPlayingRow extends ConsumerWidget {
  const DownloadPlayingRow({
    super.key,
    required this.target,
    required this.stream,
    this.onStarted,
  });

  final DownloadTargetDto target;
  final ResolvedStream? stream;
  final VoidCallback? onStarted;

  Future<void> _start(BuildContext context, WidgetRef ref) async {
    final resolved = stream;
    if (resolved == null) return;
    final toaster = ShadToaster.of(context);
    final board = ref.read(downloadsProvider.notifier);
    final gateway = ref.read(downloadGatewayProvider);
    onStarted?.call();
    await board.ready;
    final ok = await DownloadStarter(gateway: gateway)
        .enqueueResolved(target, resolved);
    await board.refresh();
    final message = ok
        ? 'Episode ini masuk antrean unduhan.'
        : 'Episode ini belum bisa diunduh.';
    toaster.show(ShadToast(description: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = savedEpisodes(
      ref.watch(downloadsProvider),
      target.reference,
    ).contains(target.episode);
    return PlayerMenuItem(
      key: const Key('download-playing'),
      icon: saved ? LucideIcons.check : LucideIcons.download,
      label: saved ? 'Episode sudah disimpan' : 'Unduh episode ini',
      onTap: stream == null || saved ? null : () => _start(context, ref),
    );
  }
}
