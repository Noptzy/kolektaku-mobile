import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/data/providers/connectivity_providers.dart';
import 'package:kolektaku/data/providers/library_providers.dart';
import 'package:kolektaku/data/providers/schedule_providers.dart';
import 'package:kolektaku/features/films/film_providers.dart';
import 'package:kolektaku/src/rust/dto/schedule.dart';
import 'package:kolektaku/widgets/shell_busy.dart';

void main() {
  test('the bar runs while the schedule is on its way', () async {
    final titles = Completer<List<ScheduledTitleDto>>();
    final container = ProviderContainer(
      overrides: [
        offlineProvider.overrideWithValue(false),
        scheduleProvider.overrideWith((ref) => titles.future),
      ],
    );
    addTearDown(container.dispose);
    final busy = container.listen(
      shellBusyProvider(Routes.schedule),
      (_, _) {},
    );
    expect(busy.read(), isTrue);
    titles.complete(const []);
    await container.read(scheduleProvider.future);
    expect(busy.read(), isFalse);
  });

  test('the bar runs while the collection is being read', () async {
    final films = Completer<Never>();
    final container = ProviderContainer(
      overrides: [
        offlineProvider.overrideWithValue(false),
        historyProvider.overrideWith((ref, kind) async => const []),
        favoritesProvider.overrideWith((ref, kind) async => const []),
        filmHistoryProvider.overrideWith((ref) async => const []),
        favoriteFilmsProvider.overrideWith((ref) => films.future),
      ],
    );
    addTearDown(container.dispose);
    final busy = container.listen(
      shellBusyProvider(Routes.collection),
      (_, _) {},
    );
    await pumpEventQueue();
    expect(busy.read(), isTrue);
  });

  test('without internet nothing is on its way', () {
    final container = ProviderContainer(
      overrides: [offlineProvider.overrideWithValue(true)],
    );
    addTearDown(container.dispose);
    expect(container.read(shellBusyProvider(Routes.schedule)), isFalse);
  });
}
