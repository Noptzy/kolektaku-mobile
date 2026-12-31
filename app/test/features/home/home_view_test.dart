import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/home/home_status_bar.dart';
import 'package:kolektaku/features/home/home_view.dart';
import 'package:kolektaku/src/rust/dto/cards.dart';
import 'package:kolektaku/src/rust/dto/home.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../../support/fake_home_parts.dart';
import 'home_support.dart';

HomePartOutcomeDto part(
  HomePartDto which, {
  bool fresh = true,
  int at = 1000,
}) => partOfHome(
  homeOf('A'),
  MediaKindDto.anime,
  which,
  fresh: fresh,
  fetchedAtSecs: at,
);

void main() {
  test('a new view waits for every part', () {
    const view = HomeView();
    expect(view.waiting, isTrue);
    expect(view.home, isNull);
  });

  test('a view with stored cards that is still loading is not waiting', () {
    final view = const HomeView().withPart(
      HomePartDto.top,
      part(HomePartDto.top),
    );
    expect(view.waiting, isFalse);
  });

  test('parts are merged top, rest, latest whatever order they arrived in', () {
    final view = const HomeView()
        .withPart(HomePartDto.latest, part(HomePartDto.latest))
        .withPart(HomePartDto.top, part(HomePartDto.top))
        .withPart(HomePartDto.rest, part(HomePartDto.rest));
    final ids = view.home!.sections.map((section) => section.id).toList();
    expect(ids.first, 'trending');
    expect(ids.last, 'latest');
    expect(ids.indexOf('seasonal'), lessThan(ids.indexOf('latest')));
  });

  test('a view fails only when nothing is loading and nothing is shown', () {
    final empty = HomeView(pending: const {}, failure: Exception('down'));
    expect(empty.failed, isTrue);
    final kept = empty.withPart(HomePartDto.top, part(HomePartDto.top));
    expect(kept.failed, isFalse);
  });

  test('the oldest part decides how old the screen is', () {
    final view = const HomeView()
        .withPart(HomePartDto.top, part(HomePartDto.top, at: 500))
        .withPart(HomePartDto.rest, part(HomePartDto.rest, at: 900));
    expect(view.oldestFetchSecs, BigInt.from(500));
  });

  test('the updated label reads naturally', () {
    final now = DateTime.fromMillisecondsSinceEpoch(10_000 * 1000, isUtc: true);
    expect(
      updatedLabel(now, BigInt.from(10_000 - 300)),
      'Diperbarui 5 mnt lalu',
    );
    expect(updatedLabel(now, BigInt.from(10_000)), 'Diperbarui baru saja');
  });

  test(
    'the updated label shows only when a refresh failed over stored cards',
    () {
      final stale = HomeView(
        pending: const {},
        failure: Exception('offline'),
      ).withPart(HomePartDto.top, part(HomePartDto.top, fresh: false));
      expect(showsUpdatedLabel(stale), isTrue);
      final fine = HomeView(pending: const {})
          .withPart(HomePartDto.top, part(HomePartDto.top, fresh: false));
      expect(showsUpdatedLabel(fine), isFalse);
    },
  );

  test('no part means no cards', () {
    expect(const HomeView(pending: {}).hasCards, isFalse);
    final emptyPart = HomePartOutcomeDto(
      sections: const [HomeSectionDto(id: 'trending', cards: [])],
      notices: const [],
      fetchedAtSecs: BigInt.one,
      fresh: true,
    );
    expect(
      const HomeView().withPart(HomePartDto.top, emptyPart).hasCards,
      isFalse,
    );
  });

  test('refreshing new episodes that are already shown is not busy', () {
    final outcome = HomePartOutcomeDto(
      sections: const [],
      notices: const [],
      fetchedAtSecs: BigInt.zero,
      fresh: false,
    );
    const waiting = HomeView(pending: {HomePartDto.latest});
    expect(waiting.busy, isTrue);
    final shown = waiting.withPart(HomePartDto.latest, outcome);
    expect(shown.loading, isTrue);
    expect(shown.busy, isFalse);
    expect(shown.reloading(const [HomePartDto.top]).busy, isTrue);
  });
}
