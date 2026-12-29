import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kolektaku/app.dart';
import 'package:kolektaku/app_scope.dart';
import 'package:kolektaku/core/router.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/data/core_session.dart';
import 'package:kolektaku/features/films/film_cards.dart';
import 'package:kolektaku/features/watch/player/own_controls_view.dart';
import 'package:kolektaku/features/watch/player/player_session.dart';
import 'package:kolektaku/features/watch/watch_request.dart';
import 'package:kolektaku/src/rust/api/films.dart' as films;
import 'package:kolektaku/src/rust/dto/films.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/frb_generated.dart';

import 'support/watch_driver.dart';

const _dune = FilmRefDto(kind: FilmKindDto.movie, id: 693134);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await RustLib.init();
    await startCore();
    await films.filmsForget(reference: _dune);
  });

  testWidgets('a film plays, seeks, pauses and saves its progress', (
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
    PlayerSession? session() {
      final view = find.byType(OwnControlsView);
      if (view.evaluate().isEmpty) return null;
      return tester.widget<OwnControlsView>(view).session;
    }

    Duration position() =>
        session()?.engine.snapshot.value.position ?? Duration.zero;

    final started = await waitFor(
      tester,
      () => position() > const Duration(minutes: 10, seconds: 3),
      timeout: const Duration(seconds: 60),
    );
    expect(started, isTrue, reason: 'the film never started');
    expect(find.byKey(const Key('controls-fade')), findsNothing);

    final before = position();
    await session()!.skip(const Duration(seconds: 30));
    await tester.pump(const Duration(seconds: 5));
    expect(
      position() - before,
      greaterThanOrEqualTo(const Duration(seconds: 29)),
    );

    session()!.togglePlay();
    await tester.pump(const Duration(seconds: 2));
    final paused = position();
    await tester.pump(const Duration(seconds: 4));
    expect(position(), paused);

    kolektakuRouter.pop();
    await tester.pump(const Duration(seconds: 2));
    final saved = await films.filmsProgressOf(reference: _dune);
    expect(saved.single.positionSecs, greaterThan(600));
    await films.filmsForget(reference: _dune);
  }, timeout: const Timeout(Duration(minutes: 4)));
}
