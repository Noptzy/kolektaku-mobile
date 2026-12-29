import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/sources.dart';
import '../detail/episode_info_map.dart';
import '../detail/episode_row.dart';
import '../detail/episode_section.dart';
import '../downloads/download_playing_button.dart';
import 'scene_estimate_bar.dart';
import 'watch_section_heading.dart';
import 'watch_shelf.dart';
import 'episode_follower.dart';
import 'server_flow.dart';
import 'watch_controller.dart';
import 'watch_info.dart';
import 'short_film_notice.dart';
import 'watch_labels.dart';

class WatchDetails extends StatefulWidget {
  const WatchDetails({
    super.key,
    required this.controller,
    this.infos = const {},
    this.art,
    this.sourceNames = const {},
    this.sourceSummaries = const {},
    this.linkedSources = const [],
    this.shelf = const WatchShelf(),
  });

  final WatchController controller;
  final EpisodeInfos infos;
  final String? art;
  final Map<String, String> sourceNames;
  final Map<String, String> sourceSummaries;
  final List<String> linkedSources;
  final WatchShelf shelf;

  @override
  State<WatchDetails> createState() => _WatchDetailsState();
}

class _WatchDetailsState extends State<WatchDetails> {
  final EpisodeFollower _follower = EpisodeFollower();
  bool _descending = false;

  WatchController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_follow);
    _follow();
  }

  @override
  void dispose() {
    _controller.removeListener(_follow);
    _follower.dispose();
    super.dispose();
  }

  void _follow() {
    if (widget.shelf.away != null) return;
    _follower.follow(_controller.current, _controller.units);
  }

  void _go(UnitDto? unit) {
    if (unit != null) _controller.goTo(unit);
  }

  Future<void> _changeServer() => changeServer(
    context,
    _controller,
    linkedSources: widget.linkedSources,
    sourceNames: widget.sourceNames,
    sourceSummaries: widget.sourceSummaries,
  );

  Widget _next(UnitDto unit) => EpisodeRow(
    art: widget.art,
    unit: unit,
    kind: _controller.request.kind,
    info: widget.infos[unit.number],
    progress: widget.shelf.progress[unit.number],
    brief: true,
    onTap: () => _go(unit),
  );

  Widget _playingSeason() => EpisodeSection(
    units: _controller.units,
    kind: _controller.request.kind,
    infos: widget.infos,
    art: widget.art,
    progress: widget.shelf.progress,
    focus: _controller.current,
    nowPlaying: _controller.current,
    playingKey: _follower.playing,
    descending: _descending,
    onToggleOrder: () => setState(() => _descending = !_descending),
    onOpen: _go,
  );

  @override
  Widget build(BuildContext context) {
    final units = _controller.units;
    final picker = widget.shelf.picker;
    final next = _controller.next;
    final theme = ShadTheme.of(context);
    return ColoredBox(
      color: theme.colorScheme.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WatchInfo(
            loaded: _controller.loaded,
            title: _controller.request.title,
            episodeLine: watchEpisodeLine(
              _controller.request,
              widget.infos,
              _controller.current,
            ),
            synopsis: _controller.request.synopsis,
            playing: playingParts(_controller.loaded, widget.sourceNames),
            onChangeServer: _changeServer,
            downloadTarget: playingTarget(_controller.request),
            showSource: !_controller.request.isFilm,
          ),
          ShortFilmGuard(controller: _controller),
          Expanded(
            child: CustomScrollView(
              controller: _follower.scroll,
              slivers: [
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_controller.request.scene != null &&
                          _controller.session != null)
                        SceneEstimateBar(
                          session: _controller.session!,
                          estimate: _controller.request.scene!,
                          onOthers: () => Navigator.of(context).maybePop(),
                        ),
                      if (next != null) ...[
                        const WatchSectionHeading(text: 'Selanjutnya'),
                        _next(next),
                      ],
                      if (units.isNotEmpty)
                        const WatchSectionHeading(text: 'Semua episode'),
                    ],
                  ),
                ),
                if (picker != null) SliverToBoxAdapter(child: picker),
                if (widget.shelf.away case final away?)
                  away
                else if (units.isNotEmpty)
                  _playingSeason(),
                const SliverToBoxAdapter(child: SizedBox(height: Spacing.xl)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
