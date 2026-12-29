import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/routes.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/film_detail.dart';
import '../../src/rust/dto/films.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/tab_strip.dart';
import '../detail/cta_plan.dart';
import '../detail/detail_cta_bar.dart';
import '../detail/detail_header.dart';
import '../detail/detail_skeleton.dart';
import '../detail/detail_synopsis.dart';
import '../detail/info_section.dart';
import '../detail/season_picker.dart';
import 'film_cast_sliver.dart';
import 'film_episodes_sliver.dart';
import 'film_failure.dart';
import 'film_info.dart';
import 'film_plan.dart';
import 'film_progress.dart';
import 'film_providers.dart';
import 'film_related_sliver.dart';
import 'film_tabs.dart';
import 'film_trailer_button.dart';
import 'upcoming_note.dart';

class FilmDetailScreen extends ConsumerStatefulWidget {
  const FilmDetailScreen({super.key, required this.film});

  final FilmRefDto film;

  @override
  ConsumerState<FilmDetailScreen> createState() => _FilmDetailScreenState();
}

class _FilmDetailScreenState extends ConsumerState<FilmDetailScreen> {
  int? _season;
  FilmTab? _tab;

  FilmRefDto get _film => widget.film;

  Future<void> _play(FilmDetailDto detail, FilmTargetDto target) async {
    await context.push<void>(
      Routes.filmWatch,
      extra: filmWatchRequest(
        target,
        title: detail.card.title,
        coverUrl: detail.card.posterUrl,
        synopsis: detail.overview,
      ),
    );
    ref
      ..invalidate(filmProgressProvider(_film))
      ..invalidate(waitingFilmsProvider)
      ..invalidate(filmHistoryProvider);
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
    final tabs = filmTabs(detail);
    final tab = tabs.containsKey(_tab) ? _tab! : tabs.keys.first;
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: DetailHeader(info: info)),
        const SliverToBoxAdapter(child: SizedBox(height: Spacing.lg)),
        SliverToBoxAdapter(child: DetailSynopsis(info: info)),
        if (trailer != null)
          SliverToBoxAdapter(child: FilmTrailerButton(trailer: trailer)),
        const SliverToBoxAdapter(child: SizedBox(height: Spacing.lg)),
        SliverToBoxAdapter(
          child: TabStrip(
            tabs: tabs,
            selected: tab,
            onChanged: (picked) => setState(() => _tab = picked),
          ),
        ),
        ...switch (tab) {
          FilmTab.episodes => _episodes(detail, watched, current),
          FilmTab.cast => [FilmCastSliver(cast: detail.cast)],
          FilmTab.info => [
            const SliverToBoxAdapter(child: SizedBox(height: Spacing.sm)),
            InfoSection(rows: filmInfoRows(detail)),
          ],
          FilmTab.related => [
            FilmRelatedSliver(
              films: detail.related,
              onOpen: (film) => context.push<void>(Routes.film, extra: film),
            ),
          ],
        },
        const SliverToBoxAdapter(child: SizedBox(height: Spacing.xxl)),
      ],
    );
  }

  List<Widget> _episodes(
    FilmDetailDto detail,
    List<FilmProgressDto> watched,
    int? current,
  ) {
    final wanted = _season ?? current;
    final season =
        detail.seasons.where((entry) => entry.number == wanted).firstOrNull ??
        detail.seasons.first;
    final upcoming = detail.facts.upcoming;
    return [
      if (detail.seasons.length > 1)
        SliverToBoxAdapter(
          child: SeasonPicker<int>(
            options: filmSeasonOptions(detail),
            selected: season.number,
            onPicked: (number) => setState(() => _season = number),
          ),
        ),
      if (upcoming != null)
        SliverToBoxAdapter(child: UpcomingNote(episode: upcoming)),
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
    ];
  }
}
