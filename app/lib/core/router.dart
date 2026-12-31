import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../features/dev/gallery/gallery_screen.dart';
import '../features/dev/gate/gate_screen.dart';
import '../features/collection/collection_screen.dart';
import '../features/detail/detail_request.dart';
import '../features/detail/detail_screen.dart';
import '../features/downloads/downloads_screen.dart';
import '../features/films/film_detail_screen.dart';
import '../features/films/film_watch_route.dart';
import '../features/genre/genre_titles_screen.dart';
import '../features/home/home_screen.dart';
import '../features/key_prompt/key_prompt_host.dart';
import '../features/profile/profile_request.dart';
import '../features/novel_reader/novel_request.dart';
import '../features/novel_reader/novel_screen.dart';
import '../features/reader/continuous_setting.dart';
import '../features/reader/read_request.dart';
import '../features/reader/reader_route.dart';
import '../features/profile/profile_screen.dart';
import '../features/scene_search/scene_search_screen.dart';
import '../features/schedule/schedule_screen.dart';
import '../features/settings/settings_page_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/search/search_tab_screen.dart';
import '../features/update/update_host.dart';
import '../features/watch/watch_request.dart';
import '../features/watch/watch_route.dart';
import '../features/welcome/welcome_gate.dart';
import '../features/welcome/welcome_screen.dart';
import '../widgets/app_shell.dart';
import '../widgets/fade_branches.dart';
import '../widgets/wide_frame.dart';
import 'page_cover.dart';
import 'page_transitions.dart';
import 'routes.dart';
import '../src/rust/dto/films.dart';

const startRoute = String.fromEnvironment(
  'START_ROUTE',
  defaultValue: Routes.home,
);

StatefulShellBranch _branch(String path, Widget Function() screen) {
  return StatefulShellBranch(
    routes: [GoRoute(path: path, builder: (context, state) => screen())],
  );
}

enum RailRoom { none, beside, over }

GoRoute _route(
  String path,
  Widget Function(GoRouterState state) screen, {
  PageMotion motion = PageMotion.slide,
  RailRoom rail = RailRoom.beside,
}) {
  return GoRoute(
    path: path,
    pageBuilder: (context, state) => motionPage(
      state: state,
      motion: motion,
      child: rail == RailRoom.none
          ? screen(state)
          : WideFrame(bleeds: rail == RailRoom.over, child: screen(state)),
    ),
  );
}

GoRouter createRouter({
  String initialLocation = startRoute,
  WelcomeGate? gate,
}) {
  final welcome = gate ?? welcomeGate;
  return GoRouter(
    initialLocation: initialLocation,
    observers: [pageObserver],
    refreshListenable: welcome,
    redirect: (context, state) =>
        welcomeRedirect(welcome, state.matchedLocation),
    routes: [
      GoRoute(path: '/', redirect: (context, state) => Routes.home),
      StatefulShellRoute(
        builder: (context, state, shell) => UpdateHost(
          child: KeyPromptHost(child: AppShell(shell: shell)),
        ),
        navigatorContainerBuilder: (context, shell, children) =>
            FadeBranches(index: shell.currentIndex, children: children),
        branches: [
          _branch(Routes.home, () => const HomeScreen()),
          _branch(Routes.schedule, () => const ScheduleScreen()),
          _branch(Routes.search, () => const SearchTabScreen()),
          _branch(Routes.collection, () => const CollectionScreen()),
          _branch(Routes.settings, () => const SettingsScreen()),
        ],
      ),
      _route(
        Routes.welcome,
        (state) => WelcomeScreen(gate: welcome),
        motion: PageMotion.fade,
        rail: RailRoom.none,
      ),
      _route(Routes.gate, (state) => const GateScreen(), rail: RailRoom.none),
      _route(
        Routes.gallery,
        (state) => const GalleryScreen(),
        rail: RailRoom.none,
      ),
      _route(
        Routes.downloads,
        rail: RailRoom.over,
        (state) => const DownloadsScreen(),
      ),
      _route(
        Routes.settingsPage,
        (state) => SettingsPageScreen(
          slug: state.pathParameters['page'] ?? '',
          spot: state.uri.queryParameters['setelan'],
        ),
        rail: RailRoom.over,
      ),
      _route(Routes.genre, rail: RailRoom.over, (state) {
        final args = state.extra! as GenreRouteArgs;
        return GenreTitlesScreen(kind: args.kind, genre: args.genre);
      }),
      _route(
        Routes.detail,
        rail: RailRoom.over,
        (state) => DetailScreen(request: state.extra! as DetailRequest),
      ),
      _route(
        Routes.film,
        rail: RailRoom.over,
        (state) => FilmDetailScreen(film: state.extra! as FilmRefDto),
      ),
      _route(
        Routes.filmWatch,
        (state) => FilmWatchRoute(request: state.extra! as WatchRequest),
        motion: PageMotion.fade,
      ),
      _route(
        Routes.profile,
        rail: RailRoom.over,
        (state) => ProfileScreen(request: state.extra! as ProfileRequest),
      ),
      _route(Routes.sceneSearch, rail: RailRoom.over, (state) {
        final shared = state.extra as Uint8List?;
        return SceneSearchScreen(initialImage: shared);
      }),
      _route(
        Routes.read,
        rail: RailRoom.none,
        (state) => WithContinuous(
          builder: (auto) => ReaderRoute(
            request: state.extra! as ReadRequest,
            autoContinue: auto,
          ),
        ),
      ),
      _route(
        Routes.novel,
        rail: RailRoom.none,
        (state) => WithContinuous(
          builder: (auto) => NovelScreen(
            request: state.extra! as NovelRequest,
            autoContinue: auto,
          ),
        ),
      ),
      _route(
        Routes.watch,
        (state) => WatchRoute(request: state.extra! as WatchRequest),
        motion: PageMotion.fade,
      ),
    ],
  );
}

final kolektakuRouter = createRouter();
