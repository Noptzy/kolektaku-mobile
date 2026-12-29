import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/gateway_providers.dart';
import '../../src/rust/dto/films.dart';
import 'films_state.dart';

const filmTypingPause = Duration(milliseconds: 450);

class FilmsNotifier extends Notifier<FilmsState> {
  int _request = 0;
  Timer? _typing;

  @override
  FilmsState build() {
    ref.onDispose(() => _typing?.cancel());
    Future.microtask(() => _load(1));
    return const FilmsState();
  }

  Future<void> retry() => _restart(state.asking());

  Future<void> showKind(FilmKindDto kind) async {
    if (kind != state.kind) await _restart(state.asking(kind: kind));
  }

  Future<void> showShelf(FilmShelfDto shelf) async {
    if (shelf != state.shelf) await _restart(state.asking(shelf: shelf));
  }

  void type(String text) {
    _typing?.cancel();
    _typing = Timer(filmTypingPause, () => search(text));
  }

  Future<void> search(String text) async {
    _typing?.cancel();
    final query = text.trim();
    if (query != state.query) await _restart(state.asking(query: query));
  }

  Future<void> loadMore() async {
    if (!state.hasNext || state.status == FilmsStatus.loadingMore) return;
    state = state.withStatus(FilmsStatus.loadingMore);
    await _load(state.page + 1);
  }

  Future<void> _restart(FilmsState next) {
    state = next;
    return _load(1);
  }

  Future<void> _load(int page) async {
    final request = ++_request;
    try {
      final result = await ref
          .read(filmGatewayProvider)
          .browse(state.kind, state.shelf, state.query, page);
      if (request == _request) state = state.withPage(result, page);
    } on Object catch (error) {
      if (request != _request) return;
      state = state.withStatus(FilmsStatus.failed, error: error);
    }
  }
}

final filmsProvider = NotifierProvider.autoDispose<FilmsNotifier, FilmsState>(
  FilmsNotifier.new,
);
