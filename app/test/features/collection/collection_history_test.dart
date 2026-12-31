import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/reader/read_request.dart';
import 'package:kolektaku/features/watch/watch_request.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../detail/detail_support.dart' show ref;

import 'collection_support.dart';

void main() {
  testWidgets('a history row plays that episode where it was left', (
    tester,
  ) async {
    final harness = await open(tester, history: [progress(5, title: 'Buka')]);
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
    final visit = harness.visits.single;
    expect(visit.path, Routes.watch);
    final request = visit.extra! as WatchRequest;
    expect(request.reference, ref(5));
    expect(request.episode, 2);
    expect(request.startAt, const Duration(seconds: 600));
  });

  testWidgets('a finished history row replays from the start', (tester) async {
    final harness = await open(
      tester,
      history: [progress(5, title: 'Tamat', completed: true)],
    );
    await tester.tap(find.text('Tamat'));
    await tester.pumpAndSettle();
    expect((harness.visits.single.extra! as WatchRequest).startAt, isNull);
  });

  testWidgets('a comic history row reads that chapter', (tester) async {
    final harness = await open(
      tester,
      history: [
        progress(8, kind: MediaKindDto.manga, title: 'Bacaan', unit: 7),
      ],
    );
    await pickKind(tester, 'manga');
    await tester.tap(find.text('Bacaan'));
    await tester.pumpAndSettle();
    final visit = harness.visits.single;
    expect(visit.path, Routes.read);
    expect((visit.extra! as ReadRequest).chapter, 7);
  });

  testWidgets('a long history is reached by scrolling the page', (
    tester,
  ) async {
    await open(
      tester,
      history: [for (var i = 1; i <= 30; i++) progress(i, title: 'Judul $i')],
    );
    await openWhole(tester);
    expect(find.text('Judul 30'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Judul 30'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Judul 30'), findsOneWidget);
  });
}
