import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/routes.dart';
import '../data/providers/connectivity_providers.dart';
import '../data/providers/schedule_providers.dart';
import '../features/collection/collection_shelf.dart';
import '../features/home/home_busy.dart';
import '../features/search/search_busy.dart';

final shellBusyProvider = Provider.autoDispose.family<bool, String>((
  ref,
  path,
) {
  if (ref.watch(offlineProvider)) return false;
  return switch (path) {
    Routes.home => ref.watch(homeBusyProvider),
    Routes.schedule => ref.watch(
      scheduleProvider.select((titles) => titles.isLoading),
    ),
    Routes.search => ref.watch(searchTabBusyProvider),
    Routes.collection =>
      ref.watch(gatheredHistoryProvider(null)).loading ||
          ref.watch(gatheredFavoritesProvider(null)).loading,
    _ => false,
  };
});
