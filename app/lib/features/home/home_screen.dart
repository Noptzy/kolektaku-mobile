import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes.dart';
import '../../data/providers/home_providers.dart';
import '../../data/providers/scroll_providers.dart';
import '../../data/providers/settings_providers.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import '../../widgets/dock_inset.dart';
import '../../widgets/refresh_on_visible.dart';
import '../../widgets/scroll_to_top_host.dart';
import '../detail/detail_request.dart';
import '../films/home_films.dart';
import 'hero_auto_play.dart';
import 'home_actions.dart';
import 'home_first_paint.dart';
import 'home_leave_refresh.dart';
import 'home_mix.dart';
import 'home_skeleton.dart';
import 'home_states.dart';
import 'home_status_bar.dart';
import 'home_view.dart';
import 'home_view_notifier.dart';
import 'mixed_home.dart';
import '../../data/providers/connectivity_providers.dart';
import '../offline/offline_home.dart';

const _kinds = [MediaKindDto.anime, MediaKindDto.manga];

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    _refreshLibrary(ref);
    ref.invalidate(homeFilmsProvider);
    for (final kind in _kinds) {
      ref.invalidate(genresProvider(kind));
    }
    await Future.wait([
      for (final kind in _refreshKinds(ref))
        ref.read(homeViewProvider(kind).notifier).refresh(),
    ]);
  }

  List<MediaKindDto> _refreshKinds(WidgetRef ref) => [
    ..._kinds,
    if (ref.read(homeFirstPaintProvider)) MediaKindDto.novel,
  ];

  void _refreshStale(WidgetRef ref) {
    for (final kind in _refreshKinds(ref)) {
      ref.read(homeViewProvider(kind).notifier).refreshStale();
    }
  }

  void _retry(WidgetRef ref) {
    for (final kind in _refreshKinds(ref)) {
      ref.read(homeViewProvider(kind).notifier).refresh(force: false);
    }
  }

  void _refreshLibrary(WidgetRef ref) {
    for (final kind in MediaKindDto.values) {
      ref.invalidate(continueProvider(kind));
    }
  }

  HomeActions _actions(BuildContext context, WidgetRef ref) {
    Future<void> open(MediaKindDto kind, MediaRefDto reference) async {
      await context.push(
        Routes.detail,
        extra: DetailRequest(kind: kind, reference: reference),
      );
      _refreshLibrary(ref);
    }

    return HomeActions(
      onOpen: (kind, card) => open(kind, card.reference),
      onResume: (ProgressDto progress) =>
          open(progress.kind, progress.reference),
      onGenre: (kind, GenreDto genre) =>
          context.push(Routes.genre, extra: (kind: kind, genre: genre)),
      onAllGenres: (kind) => context.push(Routes.genres, extra: kind),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(offlineProvider)) return const OfflineHome();
    final prefersAnime = ref.watch(currentSettingsProvider).prefersAnime;
    final painted = ref.watch(homeFirstPaintProvider);
    final views = {
      for (final kind in _kinds) kind: ref.watch(homeViewProvider(kind)),
      MediaKindDto.novel: painted
          ? ref.watch(homeViewProvider(MediaKindDto.novel))
          : const HomeView(pending: {}),
    };
    if (!painted && _kinds.any((kind) => views[kind]!.hasCards)) {
      ref.read(homeFirstPaintProvider.notifier).markPaintedAfterThisFrame();
    }
    return HomeLeaveRefresh(
      onLeave: () => _refreshStale(ref),
      child: RefreshOnVisible(
        onVisible: () => _refreshLibrary(ref),
        child: Stack(
          children: [
            ScrollToTopHost(
              signal: homeScrollToTopProvider,
              builder: (context, controller) => CustomScrollView(
                controller: controller,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  CupertinoSliverRefreshControl(onRefresh: () => _refresh(ref)),
                  SliverToBoxAdapter(
                    child: _body(context, ref, views, prefersAnime, painted),
                  ),
                  const SliverToBoxAdapter(child: DockSpace()),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: HomeStatusBar(
                views: [for (final kind in _kinds) views[kind]!],
                now: DateTime.now(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    WidgetRef ref,
    Map<MediaKindDto, HomeView> views,
    bool prefersAnime,
    bool painted,
  ) {
    final anime = views[MediaKindDto.anime]!;
    final manga = views[MediaKindDto.manga]!;
    final novel = views[MediaKindDto.novel]!;
    final resume = mergeResume([
      for (final kind in MediaKindDto.values)
        ref.watch(continueProvider(kind)).value ?? const [],
    ]);
    final anyCards = anime.hasCards || manga.hasCards || resume.isNotEmpty;
    if (!anyCards && (anime.loading || manga.loading)) {
      return const HomeSkeleton();
    }
    if (!anyCards && anime.failed && manga.failed) {
      return HomeFailureState(
        error: anime.failure!,
        onRetry: () => _retry(ref),
      );
    }
    if (!anyCards && !novel.hasCards) {
      return HomeEmptyState(onRetry: () => _retry(ref));
    }
    return MixedHome(
      anime: anime.home,
      manga: manga.home,
      novel: novel.home,
      prefersAnime: prefersAnime,
      resume: resume,
      genres: {
        for (final kind in _kinds)
          kind: ref.watch(genresProvider(kind)).value ?? const [],
      },
      covers: {
        for (final kind in _kinds)
          kind: painted
              ? ref.watch(genreCoversProvider(kind)).value ?? const {}
              : const {},
      },
      actions: _actions(context, ref),
      heroAutoPlay: ref.watch(heroAutoPlayProvider),
    );
  }
}
