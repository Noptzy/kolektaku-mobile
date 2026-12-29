import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/settings_providers.dart';
import '../../data/providers/source_providers.dart';
import '../detail/detail_providers.dart';
import '../detail/detail_request.dart';
import '../detail/detail_units.dart';
import '../detail/episode_info_map.dart';
import '../detail/source_names.dart';
import 'episode_loader.dart';
import 'local_watch_route.dart';
import 'quick/quick_episode_loader.dart';
import 'quick/quick_source.dart';
import 'watch_request.dart';
import 'watch_screen.dart';

class WatchRoute extends ConsumerStatefulWidget {
  const WatchRoute({super.key, required this.request});

  final WatchRequest request;

  @override
  ConsumerState<WatchRoute> createState() => _WatchRouteState();
}

class _WatchRouteState extends ConsumerState<WatchRoute> {
  WatchRequest get _request => widget.request;

  late final _detail = detailProvider(
    DetailRequest(kind: _request.kind, reference: _request.reference),
  );

  late final EpisodeLoader _loader = QuickEpisodeLoader(
    rest: EpisodeLoader(),
    wanted: () =>
        ref.read(quickAnimeProvider) &&
        !hasManualSource(ref.read(_detail).value),
    counted: () async =>
        quickUnitsOf(await ref.read(_detail.future), _request.kind)?.units ??
        const [],
  );

  @override
  Widget build(BuildContext context) {
    if (_request.fromDownload) return LocalWatchRoute(request: _request);
    final names = sourceNamesOf(
      ref.watch(sourceStatusProvider).value ?? const [],
      _request.kind,
    );
    final detail = ref.watch(_detail).value;
    return WatchScreen(
      request: _request,
      loader: _loader,
      episodeInfos: episodeInfosOf(detail),
      episodeArt: artOf(detail),
      settings: ref.watch(currentSettingsProvider),
      sourceNames: names.labels,
      sourceSummaries: names.summaries,
      linkedSources: [
        if (detail != null)
          for (final link in pickableLinks(ref, detail, _request.kind))
            link.source,
      ],
    );
  }
}
