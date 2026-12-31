import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/detail/detail_request.dart';
import 'package:kolektaku/features/detail/trailer_player.dart';
import 'package:kolektaku/src/rust/dto/credits.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import 'detail_opening.dart';
import 'detail_support.dart';

void main() {
  group('extras', () {
    final fakePlayer = trailerPlayerProvider.overrideWithValue(
      (context, trailer) => Text('player ${trailer.site}/${trailer.videoId}'),
    );

    testWidgets('the trailer plays in a modal inside the app', (tester) async {
      final opened = await open(
        tester,
        extra: [fakePlayer],
        view: catalogView(
          head: detail(
            trailer: const TrailerDto(site: 'youtube', videoId: 'abc123'),
          ),
        ),
      );
      await scrollTo(tester, find.byKey(const Key('trailer-card')));
      await tester.tap(find.byKey(const Key('trailer-card')));
      await tester.pumpAndSettle();
      expect(find.text('player youtube/abc123'), findsOneWidget);
      expect(opened.opener.opened, isEmpty);
    });

    testWidgets('closing the overlay dismisses the trailer', (tester) async {
      await open(
        tester,
        extra: [fakePlayer],
        view: catalogView(
          head: detail(
            trailer: const TrailerDto(site: 'dailymotion', videoId: 'x8abc'),
          ),
        ),
      );
      await scrollTo(tester, find.byKey(const Key('trailer-card')));
      await tester.tap(find.byKey(const Key('trailer-card')));
      await tester.pumpAndSettle();
      expect(find.text('player dailymotion/x8abc'), findsOneWidget);
      await tester.tap(find.byKey(const Key('overlay-close')));
      await tester.pumpAndSettle();
      expect(find.text('player dailymotion/x8abc'), findsNothing);
    });

    testWidgets('the sheet always offers to open the trailer elsewhere', (
      tester,
    ) async {
      final opened = await open(
        tester,
        extra: [fakePlayer],
        view: catalogView(
          head: detail(
            trailer: const TrailerDto(site: 'youtube', videoId: 'abc123'),
          ),
        ),
      );
      await scrollTo(tester, find.byKey(const Key('trailer-card')));
      await tester.tap(find.byKey(const Key('trailer-card')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('trailer-external')));
      await tester.pumpAndSettle();
      expect(opened.opener.opened, ['https://www.youtube.com/watch?v=abc123']);
    });

    testWidgets('a trailer id that cannot be embedded opens outside', (
      tester,
    ) async {
      final opened = await open(
        tester,
        extra: [fakePlayer],
        view: catalogView(
          head: detail(
            trailer: const TrailerDto(site: 'youtube', videoId: 'a b'),
          ),
        ),
      );
      await scrollTo(tester, find.byKey(const Key('trailer-card')));
      await tester.tap(find.byKey(const Key('trailer-card')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('trailer-external')), findsNothing);
      expect(opened.opener.opened, ['https://www.youtube.com/watch?v=a b']);
    });

    testWidgets('no trailer, no button', (tester) async {
      await open(tester);
      expect(find.byKey(const Key('trailer-card')), findsNothing);
    });

    testWidgets('an anime with a manga adaptation offers to read it', (
      tester,
    ) async {
      final opened = await open(
        tester,
        view: catalogView(
          head: detail(
            relations: [
              RelationDto(
                relationType: 'ADAPTATION',
                media: summary(
                  id: 99,
                  kind: MediaKindDto.manga,
                  title: 'Manga Asli',
                  format: 'MANGA',
                ),
              ),
            ],
          ),
        ),
      );
      await pickFromMenu(tester, 'Baca komiknya');
      final visit = opened.harness.visits.single;
      expect(visit.path, Routes.detail);
      final next = visit.extra! as DetailRequest;
      expect(next.kind, MediaKindDto.manga);
      expect(next.reference, ref(99));
    });

    for (final (type, label) in [
      ('ADAPTATION', 'an adaptation'),
      ('SOURCE', 'a source'),
    ]) {
      testWidgets('an anime with $label light novel offers to read it', (
        tester,
      ) async {
        final opened = await open(
          tester,
          view: catalogView(
            head: detail(
              relations: [
                RelationDto(
                  relationType: type,
                  media: summary(
                    id: 77,
                    kind: MediaKindDto.novel,
                    title: 'Novel Asli',
                    format: 'NOVEL',
                  ),
                ),
              ],
            ),
          ),
        );
        await openMenu(tester);
        expect(find.text('Baca komiknya'), findsNothing);
        await tester.tap(find.text('Baca novelnya'));
        await tester.pumpAndSettle();
        final visit = opened.harness.visits.single;
        expect(visit.path, Routes.detail);
        final next = visit.extra! as DetailRequest;
        expect(next.kind, MediaKindDto.novel);
        expect(next.reference, ref(77));
      });
    }

    testWidgets('a related novel never becomes the comic button', (
      tester,
    ) async {
      await open(
        tester,
        view: catalogView(
          head: detail(
            relations: [
              RelationDto(
                relationType: 'ADAPTATION',
                media: summary(
                  id: 77,
                  kind: MediaKindDto.novel,
                  title: 'Novel Asli',
                  format: 'NOVEL',
                ),
              ),
            ],
          ),
        ),
      );
      await openMenu(tester);
      expect(find.text('Baca komiknya'), findsNothing);
      expect(find.text('Baca novelnya'), findsOneWidget);
    });

    testWidgets('a title with no novel relation has no novel button', (
      tester,
    ) async {
      await open(tester);
      await openMenu(tester);
      expect(find.text('Baca novelnya'), findsNothing);
    });
  });
}
