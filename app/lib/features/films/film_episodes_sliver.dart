import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../src/rust/dto/film_detail.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import '../../widgets/state_view.dart';
import '../detail/episode_section.dart';
import '../detail/units_sliver.dart';
import 'film_failure.dart';
import 'film_info.dart';
import 'film_providers.dart';

const _stateHeight = 280.0;

class FilmEpisodesSliver extends ConsumerStatefulWidget {
  const FilmEpisodesSliver({
    super.key,
    required this.season,
    required this.watched,
    required this.onPlay,
    this.art,
    this.sides,
  });

  final SeasonArgs season;
  final List<FilmProgressDto> watched;
  final ValueChanged<int> onPlay;
  final String? art;
  final EdgeInsets? sides;

  @override
  ConsumerState<FilmEpisodesSliver> createState() => _FilmEpisodesSliverState();
}

class _FilmEpisodesSliverState extends ConsumerState<FilmEpisodesSliver> {
  bool _descending = false;

  Widget _box(Widget child) => SliverToBoxAdapter(
    child: SizedBox(height: _stateHeight, child: child),
  );

  Widget _loading() => UnitsLoading(sides: widget.sides);

  @override
  Widget build(BuildContext context) {
    final args = widget.season;
    final episodes = ref.watch(filmEpisodesProvider(args));
    return episodes.when(
      loading: _loading,
      error: (error, _) => _box(
        FilmFailure(
          error: error,
          onRetry: () => ref.invalidate(filmEpisodesProvider(args)),
        ),
      ),
      data: _list,
    );
  }

  Widget _list(List<FilmEpisodeDto> episodes) {
    if (episodes.isEmpty) {
      return _box(
        const StateView.empty(
          title: 'Belum tayang',
          message: 'Episodenya akan muncul setelah musim ini tayang.',
        ),
      );
    }
    final last = widget.watched.firstOrNull?.target;
    return EpisodeSection(
      key: ValueKey(widget.season),
      units: [
        for (final episode in episodes)
          UnitDto(
            id: '${episode.number}',
            number: episode.number.toDouble(),
            label: 'Episode ${episode.number}',
          ),
      ],
      kind: MediaKindDto.anime,
      infos: filmInfos(episodes),
      art: widget.art,
      sides: widget.sides,
      progress: seasonProgress(widget.watched, widget.season.season),
      focus: last?.season == widget.season.season
          ? last?.episode.toDouble()
          : null,
      descending: _descending,
      onToggleOrder: () => setState(() => _descending = !_descending),
      onOpen: (unit) => widget.onPlay(unit.number.round()),
    );
  }
}
