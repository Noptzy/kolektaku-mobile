import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/connectivity_providers.dart';
import '../../data/providers/settings_providers.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/settings.dart';
import '../films/film_home.dart';
import 'home_first_paint.dart';
import 'home_view_notifier.dart';

const firstHomeKinds = [MediaKindDto.anime, MediaKindDto.manga];

final homeBusyProvider = Provider.autoDispose<bool>((ref) {
  if (ref.watch(offlineProvider)) return false;
  final novels =
      ref.watch(homeFirstPaintProvider) ||
      ref.watch(
        currentSettingsProvider.select(
          (settings) => settings.homeFocus == HomeFocusDto.novel,
        ),
      );
  final kinds = [...firstHomeKinds, if (novels) MediaKindDto.novel];
  final waiting = [
    for (final kind in kinds)
      ref.watch(homeViewProvider(kind).select((view) => view.busy)),
    ref.watch(filmHomeProvider.select((films) => films.isLoading)),
  ];
  return waiting.contains(true);
});
