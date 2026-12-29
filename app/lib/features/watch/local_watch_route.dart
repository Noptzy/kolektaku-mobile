import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/download_providers.dart';
import '../../data/providers/gateway_providers.dart';
import '../../data/providers/settings_providers.dart';
import '../../src/rust/dto/downloads.dart';
import '../detail/detail_providers.dart';
import '../detail/detail_request.dart';
import '../detail/episode_info_map.dart';
import 'local_cues.dart';
import 'local_playback.dart';
import 'player/cue_loading.dart';
import 'watch_request.dart';
import 'watch_screen.dart';
import 'watch_shelf.dart';

bool sameTitle(DownloadDto job, WatchRequest request) =>
    job.target.reference == request.reference &&
    job.target.kind == request.kind;

class LocalWatchRoute extends ConsumerStatefulWidget {
  const LocalWatchRoute({super.key, required this.request});

  final WatchRequest request;

  @override
  ConsumerState<LocalWatchRoute> createState() => _LocalWatchRouteState();
}

class _LocalWatchRouteState extends ConsumerState<LocalWatchRoute> {
  late final LocalCueBook _cues = LocalCueBook(
    gateway: ref.read(offlineGatewayProvider),
    device: ref.read(downloadDeviceProvider),
  );
  late final LocalEpisodeLoader _loader = LocalEpisodeLoader(
    downloads: [
      for (final job in ref.read(downloadsProvider))
        if (sameTitle(job, widget.request)) job,
    ],
    cues: _cues,
  );

  @override
  Widget build(BuildContext context) {
    final request = widget.request;
    final title = DetailRequest(
      kind: request.kind,
      reference: request.reference,
    );
    final detail = ref.watch(detailProvider(title));
    return WatchScreen(
      request: request,
      loader: _loader,
      cueLoader: _cues.loader(loadCuesFromCore),
      episodeInfos: episodeInfosOf(detail.value),
      episodeArt: artOf(detail.value),
      settings: ref.watch(currentSettingsProvider),
      sourceNames: const {localSource: localSourceName},
      shelf: WatchShelf(
        progress: ref.watch(unitProgressProvider(title)).value ?? const {},
        onEpisode: () => ref.invalidate(unitProgressProvider(title)),
      ),
    );
  }
}
