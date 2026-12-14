import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/download_providers.dart';
import '../../data/providers/gateway_providers.dart';
import '../../src/rust/dto/downloads.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/offline.dart';

const needsInternet = 'Butuh internet';

typedef TitleKey = ({MediaKindDto kind, MediaRefDto reference});

class OfflineShelf {
  const OfflineShelf({
    required this.kind,
    required this.reference,
    required this.title,
    required this.episodes,
    this.coverUrl,
    this.lastWatchedSecs = 0,
  });

  final MediaKindDto kind;
  final MediaRefDto reference;
  final String title;
  final String? coverUrl;
  final List<DownloadDto> episodes;
  final int lastWatchedSecs;
}

bool playable(DownloadDto job) =>
    job.phase == DownloadPhaseDto.done && job.filePath != null;

TitleKey keyOf(DownloadDto job) =>
    (kind: job.target.kind, reference: job.target.reference);

List<OfflineShelf> offlineShelves(
  List<DownloadDto> downloads,
  List<ProgressDto> history,
) {
  final groups = <TitleKey, List<DownloadDto>>{};
  for (final job in downloads.where(playable)) {
    groups.putIfAbsent(keyOf(job), () => []).add(job);
  }
  int watched(TitleKey key) => history
      .where((item) => item.kind == key.kind && item.reference == key.reference)
      .fold(0, (latest, item) {
        final secs = item.updatedAtSecs.toInt();
        return secs > latest ? secs : latest;
      });
  final shelves = [
    for (final entry in groups.entries)
      OfflineShelf(
        kind: entry.key.kind,
        reference: entry.key.reference,
        title: entry.value.first.target.title,
        coverUrl: entry.value.first.target.coverUrl,
        episodes: [...entry.value]
          ..sort((a, b) => a.target.episode.compareTo(b.target.episode)),
        lastWatchedSecs: watched(entry.key),
      ),
  ];
  int newest(OfflineShelf shelf) =>
      shelf.episodes.map((job) => job.id).reduce((a, b) => a > b ? a : b);
  shelves.sort((a, b) {
    final byWatch = b.lastWatchedSecs.compareTo(a.lastWatchedSecs);
    return byWatch != 0 ? byWatch : newest(b).compareTo(newest(a));
  });
  return shelves;
}

final downloadedTitlesProvider = Provider<Set<TitleKey>>((ref) {
  return {
    for (final job in ref.watch(downloadsProvider))
      if (playable(job)) keyOf(job),
  };
});

final offlineTitleProvider = FutureProvider.family<OfflineTitleDto?, TitleKey>((
  ref,
  key,
) async {
  try {
    return await ref
        .watch(offlineGatewayProvider)
        .title(key.kind, key.reference);
  } on Object {
    return null;
  }
});
