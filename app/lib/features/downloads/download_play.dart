import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes.dart';
import '../../data/providers/download_providers.dart';
import '../../data/providers/home_providers.dart';
import '../../data/providers/library_providers.dart';
import '../../platform/device_kind.dart';
import '../../src/rust/dto/downloads.dart';
import '../collection/confirm_sheet.dart';
import '../watch/watch_request.dart';

WatchRequest downloadRequest(DownloadDto job) {
  final target = job.target;
  return WatchRequest(
    reference: target.reference,
    kind: target.kind,
    title: target.title,
    episode: target.episode,
    coverUrl: target.coverUrl,
    downloadId: job.id,
  );
}

Future<void> playDownload(
  BuildContext context,
  WidgetRef ref,
  DownloadDto job,
) async {
  final board = ref.read(downloadsProvider.notifier);
  if (!await board.fileExists(job)) {
    if (!context.mounted) return;
    final agreed = await confirmSheet(
      context,
      title: 'File tidak ditemukan',
      message:
          'File episode ini sudah tidak ada di $deviceName, mungkin terhapus atau '
          'dipindah. Hapus dari daftar unduhan?',
      confirmLabel: 'Hapus dari daftar',
    );
    if (agreed) await board.remove(job, deleteFile: false);
    return;
  }
  if (!context.mounted) return;
  await context.push(Routes.watch, extra: downloadRequest(job));
  ref.invalidate(historyProvider(job.target.kind));
  ref.invalidate(continueProvider(job.target.kind));
}
