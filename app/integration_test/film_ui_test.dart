import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kolektaku/app.dart';
import 'package:kolektaku/app_scope.dart';
import 'package:kolektaku/core/router.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/data/core_session.dart';
import 'package:kolektaku/features/films/film_cards.dart';
import 'package:kolektaku/features/watch/watch_request.dart';
import 'package:kolektaku/src/rust/api/films.dart' as films;
import 'package:kolektaku/src/rust/dto/films.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/frb_generated.dart';

import 'support/watch_driver.dart';

const _dune = FilmRefDto(kind: FilmKindDto.movie, id: 693134);

Future<void> _set(WidgetTester tester, String row, String option) async {
  await showControls(tester);
  await tester.tap(find.byKey(const Key('player-settings')));
  await tester.pump(const Duration(seconds: 1));
  await tester.tap(find.byKey(Key('settings-row-$row')));
  await tester.pump(const Duration(seconds: 1));
  await tester.tap(find.byKey(Key(option)));
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await RustLib.init();
    await startCore();
    await films.filmsForget(reference: _dune);
  });

  testWidgets('a film plays, skips, changes quality and speed and is saved', (
    tester,
  ) async {
    await tester.pumpWidget(kolektakuScope(child: const KolektakuApp()));
    await tester.pump(const Duration(seconds: 1));
    kolektakuRouter.push(
      Routes.filmWatch,
      extra: WatchRequest(
        reference: filmReference(_dune),
        kind: MediaKindDto.anime,
        title: 'Dune: Part Two',
        episode: 1,
        startAt: const Duration(minutes: 10),
        film: (reference: _dune, season: 0),
      ),
    );
    final started = await waitFor(
      tester,
      () =>
          (shownPosition(tester) ?? Duration.zero) >
          const Duration(minutes: 10, seconds: 3),
      timeout: const Duration(seconds: 60),
    );
    expect(started, isTrue, reason: 'the film never started');

    final before = shownPosition(tester)!;
    await doubleTap(tester, const Key('zone-forward'));
    await tester.pump(const Duration(seconds: 5));
    expect(
      shownPosition(tester)! - before,
      greaterThanOrEqualTo(const Duration(seconds: 9)),
    );

    await _set(tester, 'quality', 'option-480p');
    await _set(tester, 'speed', 'option-1.5x');
    final fast = shownPosition(tester)!;
    await tester.pump(const Duration(seconds: 6));
    expect(
      shownPosition(tester)! - fast,
      greaterThanOrEqualTo(const Duration(seconds: 8)),
    );

    await showControls(tester);
    await tester.tap(find.byKey(const Key('play-pause')));
    await tester.pump(const Duration(seconds: 2));
    final paused = shownPosition(tester)!;
    await tester.pump(const Duration(seconds: 4));
    expect(shownPosition(tester), paused);

    kolektakuRouter.pop();
    await tester.pump(const Duration(seconds: 2));
    final saved = await films.filmsProgressOf(reference: _dune);
    expect(saved.single.positionSecs, greaterThan(600));
    await films.filmsForget(reference: _dune);
  }, timeout: const Timeout(Duration(minutes: 4)));
}
