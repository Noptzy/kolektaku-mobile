import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/gateways/catalog_gateway.dart';
import '../../data/providers/gateway_providers.dart';
import '../../data/providers/home_providers.dart';
import '../../src/rust/dto/home.dart';
import '../../src/rust/dto/media.dart';
import 'home_view.dart';
import '../../data/providers/connectivity_providers.dart';

class HomeViewNotifier extends Notifier<HomeView> {
  HomeViewNotifier(this.kind);

  final MediaKindDto kind;

  CatalogGateway get _gateway => ref.read(catalogGatewayProvider);

  @override
  HomeView build() {
    Future.microtask(_open);
    return const HomeView();
  }

  Future<void> _open() async {
    await Future.wait([for (final part in allHomeParts) _openPart(part)]);
  }

  Future<void> _openPart(HomePartDto part) async {
    final stored = await _stored(part);
    if (stored != null) _put(part, stored);
    if (stored != null && stored.fresh) {
      _settle(part);
      return;
    }
    if (stored == null && part == HomePartDto.latest) await _quickLatest();
    await _fetch(part, force: false);
  }

  Future<HomePartOutcomeDto?> _stored(HomePartDto part) async {
    try {
      return await _gateway.homeStored(kind, part);
    } on Object {
      return null;
    }
  }

  Future<void> _quickLatest() async {
    try {
      final quick = await _gateway.homeQuickLatest(kind);
      final hasCards = quick.sections.any(
        (section) => section.cards.isNotEmpty,
      );
      if (hasCards && !state.parts.containsKey(HomePartDto.latest)) {
        _put(HomePartDto.latest, quick);
      }
    } on Object {
      return;
    }
  }

  Future<void> _fetch(HomePartDto part, {required bool force}) async {
    try {
      final outcome = await _gateway.homePart(kind, part, force: force);
      _put(part, outcome);
      if (ref.mounted) ref.invalidate(homeProvider(kind));
      _noteNetwork(reached: outcome.fresh);
    } on Object catch (error) {
      if (ref.mounted) state = state.failedWith(error);
      _noteNetwork(reached: false);
    } finally {
      _settle(part);
    }
  }

  void _noteNetwork({required bool reached}) {
    if (!ref.mounted) return;
    final trouble = ref.read(networkTroubleProvider.notifier);
    if (reached) {
      trouble.clear();
    } else {
      unawaited(trouble.check());
    }
  }

  void _put(HomePartDto part, HomePartOutcomeDto outcome) {
    if (ref.mounted) state = state.withPart(part, outcome);
  }

  void _settle(HomePartDto part) {
    if (ref.mounted) state = state.settled(part);
  }

  Future<void> refresh({bool force = true}) async {
    state = state.reloading(allHomeParts);
    await Future.wait([
      for (final part in allHomeParts) _fetch(part, force: force),
    ]);
  }

  Future<void> refreshStale() async {
    final stale = [
      for (final part in allHomeParts)
        if (state.parts[part]?.fresh != true) part,
    ];
    if (stale.isEmpty) return;
    state = state.reloading(stale);
    await Future.wait([for (final part in stale) _fetch(part, force: false)]);
  }
}

final homeViewProvider =
    NotifierProvider.family<HomeViewNotifier, HomeView, MediaKindDto>(
      HomeViewNotifier.new,
    );
