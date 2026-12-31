import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/routes.dart';
import '../../core/theme/screen_room.dart';
import '../../data/providers/connectivity_providers.dart';
import '../../src/rust/dto/media.dart';
import '../../widgets/filter_sheet.dart';
import '../films/film_search_body.dart';
import '../films/films_notifier.dart';
import '../offline/offline_search_note.dart';
import 'media_search_body.dart';
import 'search_bar.dart';
import 'search_busy.dart';
import 'search_filter_menu.dart';
import 'search_filters.dart';
import 'search_notifier.dart';
import 'search_scope.dart';
import 'search_seed.dart';
import 'search_tab_header.dart';

const searchPlaceholder = 'Cari anime, film, komik, novel';

class SearchTabScreen extends ConsumerStatefulWidget {
  const SearchTabScreen({super.key});

  @override
  ConsumerState<SearchTabScreen> createState() => _SearchTabScreenState();
}

class _SearchTabScreenState extends ConsumerState<SearchTabScreen> {
  final TextEditingController _controller = TextEditingController();
  final ValueNotifier<double> _risen = ValueNotifier(0);

  SearchScope get _scope => ref.read(searchScopeProvider);

  MediaKindDto get _kind => _scope.media ?? MediaKindDto.anime;

  bool get _onFilms => _scope.films != null;

  FilmsNotifier get _films => ref.read(filmsProvider.notifier);

  SearchNotifier get _notifier => ref.read(searchProvider(_kind).notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final seed = ref.read(searchSeedProvider);
      if (mounted && seed != null) _plant(seed);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _risen.dispose();
    super.dispose();
  }

  void _typed(String text) =>
      _onFilms ? _films.type(text) : _notifier.onQueryChanged(text);

  void _submitted(String text) =>
      _onFilms ? _films.search(text) : _notifier.submit();

  Future<void> _show(SearchScope scope) async {
    if (scope == _scope) return;
    ref.read(searchScopeProvider.notifier).pick(scope);
    _risen.value = 0;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final text = _controller.text;
    if (_scope.films case final kind?) return _films.open(kind, text);
    _notifier.onQueryChanged(text);
    if (text.trim().isNotEmpty) _notifier.submit();
  }

  Future<void> _plant(SearchSeed seed) async {
    ref.read(searchSeedProvider.notifier).consume();
    _controller.text = seed.query;
    final scope = seed.only ?? seedScope(seed.kind);
    if (scope != _scope) {
      ref.read(searchScopeProvider.notifier).pick(scope);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
    }
    if (scope.films case final kind?) return _films.open(kind, seed.query);
    final notifier = ref.read(searchProvider(seed.kind).notifier);
    notifier.onQueryChanged(seed.query);
    await notifier.applyFilters(
      format: seed.format,
      order: SearchOrder.relevance,
      genre: seed.genre,
      airing: seed.airing,
      origin: seed.origin,
    );
  }

  void _searchFor(String text) {
    if (!mounted) return;
    _controller.text = text;
    _typed(text);
    _notifier.submit();
  }

  bool _scrolled(Notification notice) {
    final metrics = switch (notice) {
      ScrollNotification(depth: 0, :final metrics) => metrics,
      ScrollMetricsNotification(depth: 0, :final metrics) => metrics,
      _ => null,
    };
    if (metrics != null && metrics.axis == Axis.vertical) {
      _risen.value = metrics.pixels.clamp(0, searchRise);
    }
    return false;
  }

  Future<void> _openFilters() async {
    final year = DateTime.now().year;
    final choice = await showFilterSheet(
      context,
      sections: const [],
      menuOf: (draft) =>
          searchMenu(draft, now: _scope, year: year, onStudio: _searchFor),
      current: searchChoice(_scope, ref.read(searchProvider(_kind))),
      initial: searchInitialChoice,
    );
    if (choice == null || !mounted) return;
    await _show(scopeOfChoice(choice));
    if (mounted && !_onFilms) await applySearchChoice(_notifier, choice);
  }

  int _activeCount() {
    final kinds = _scope == SearchScope.all ? 0 : 1;
    if (_onFilms) return kinds;
    final state = ref.watch(searchProvider(_kind));
    return kinds + activeSearchFilters(state, _notifier).length;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<SearchSeed?>(searchSeedProvider, (previous, next) {
      if (next != null) _plant(next);
    });
    ref.watch(searchScopeProvider);
    return ColoredBox(
      color: ShadTheme.of(context).colorScheme.background,
      child: NotificationListener<Notification>(
        onNotification: _scrolled,
        child: Stack(
          children: [
            Positioned.fill(child: _body()),
            ValueListenableBuilder(
              valueListenable: _risen,
              builder: (context, risen, child) => Positioned(
                top: ScreenRoom.of(context).wide ? 0 : searchRise - risen,
                left: 0,
                right: 0,
                child: child!,
              ),
              child: SearchTabHeader(bar: _bar(context)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bar(BuildContext context) => SearchBarField(
    controller: _controller,
    placeholder: searchPlaceholder,
    height: searchBarHeight(ScreenRoom.of(context)),
    onChanged: _typed,
    onSubmitted: _submitted,
    onCamera: () => context.push(Routes.sceneSearch),
    onFilter: _openFilters,
    filterCount: _activeCount(),
  );

  Widget _body() {
    if (ref.watch(offlineProvider)) return const OfflineSearchNote();
    if (_onFilms) {
      return FilmSearchBody(
        key: ValueKey(_scope),
        scope: _scope,
        scopeFilter: scopeFilter(_scope, _show),
      );
    }
    return MediaSearchBody(
      key: ValueKey(_scope),
      scope: _scope,
      kind: _kind,
      onPick: _searchFor,
      scopeFilter: scopeFilter(_scope, _show),
    );
  }
}
