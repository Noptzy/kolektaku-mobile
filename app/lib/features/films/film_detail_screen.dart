import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/routes.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/film_detail.dart';
import '../../src/rust/dto/films.dart';
import '../../src/rust/dto/media.dart';
import '../../widgets/screen_header.dart';
import '../detail/cta_plan.dart';
import '../detail/detail_cta_bar.dart';
import '../detail/detail_header.dart';
import '../detail/detail_skeleton.dart';
import '../detail/detail_synopsis.dart';
import '../watch/watch_request.dart';
import 'film_cards.dart';
import 'film_episodes_sliver.dart';
import 'film_failure.dart';
import 'film_info.dart';
import 'film_plan.dart';
import 'film_providers.dart';
import 'film_trailer_button.dart';
import 'season_picker.dart';

class FilmDetailScreen extends ConsumerStatefulWidget {
  const FilmDetailScreen({super.key, required this.film});

  final FilmRefDto film;

  @override
  ConsumerState<FilmDetailScreen> createState() => _FilmDetailScreenState();
}

class _FilmDetailScreenState extends ConsumerState<FilmDetailScreen> {
  int? _season;

  FilmRefDto get _film => widget.film;

  Future<void> _play(FilmDetailDto detail, FilmTargetDto target) async {
    final movie = target.reference.kind == FilmKindDto.movie;
    await context.push<void>(
      Routes.filmWatch,
      extra: WatchRequest(
        reference: filmReference(target.reference),
        kind: MediaKindDto.anime,
        title: detail.card.title,
        episode: movie ? 1 : target.episode.toDouble(),
        coverUrl: detail.card.posterUrl,
        synopsis: detail.overview,
        film: (reference: target.reference, season: target.season),
      ),
    );
    ref
      ..invalidate(filmProgressProvider(_film))
      ..invalidate(waitingFilmsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(filmDetailProvider(_film));
    return ColoredBox(
      color: ShadTheme.of(context).colorScheme.background,
      child: SafeArea(
        bottom: false,
        child: detail.when(
          loading: () => const SingleChildScrollView(child: DetailSkeleton()),
          error: (error, _) => Column(
            children: [
              const ScreenHeader(title: ''),
              Expanded(
                child: FilmFailure(
                  error: error,
                  onRetry: () => ref.invalidate(filmDetailProvider(_film)),
                ),
              ),
            ],
          ),
          data: _content,
        ),
      ),
    );
  }

  Widget _content(FilmDetailDto detail) {
    final watched = ref.watch(filmProgressProvider(_film)).value ?? const [];
    final plan = planFilm(detail, watched);
    final target = plan.target;
    return Column(
      children: [
        Expanded(child: _scroll(detail, watched, target?.season)),
        DetailCtaBar(
          plan: CtaPlan(label: plan.label, enabled: target != null),
          onPlay: target == null ? null : () => _play(detail, target),
        ),
      ],
    );
  }

  Widget _scroll(
    FilmDetailDto detail,
    List<FilmProgressDto> watched,
    int? current,
  ) {
    final info = filmInfo(detail);
    final trailer = detail.trailer;
    final wanted = _season ?? current;
    final season =
        detail.seasons.where((entry) => entry.number == wanted).firstOrNull ??
        detail.seasons.firstOrNull;
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: DetailHeader(info: info)),
        const SliverToBoxAdapter(child: SizedBox(height: Spacing.lg)),
        SliverToBoxAdapter(child: DetailSynopsis(info: info)),
        if (trailer != null)
          SliverToBoxAdapter(child: FilmTrailerButton(trailer: trailer)),
        if (season != null) ...[
          SliverToBoxAdapter(
            child: SeasonPicker(
              seasons: detail.seasons,
              selected: season,
              onPicked: (number) => setState(() => _season = number),
            ),
          ),
          FilmEpisodesSliver(
            season: (series: _film.id, season: season.number),
            watched: watched,
            art: detail.backdropUrl ?? detail.card.posterUrl,
            onPlay: (episode) => _play(
              detail,
              FilmTargetDto(
                reference: _film,
                season: season.number,
                episode: episode,
              ),
            ),
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: Spacing.xxl)),
      ],
    );
  }
}
