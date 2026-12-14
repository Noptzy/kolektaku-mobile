import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/data/providers/library_providers.dart';
import 'package:kolektaku/features/downloads/downloads_screen.dart';
import 'package:kolektaku/features/watch/watch_request.dart';
import 'package:kolektaku/src/rust/dto/downloads.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../../support/screen_harness.dart';
import 'download_support.dart';

Future<ScreenHarness> open(WidgetTester tester) async {
  final harness = ScreenHarness();
  harness.downloads.jobs = [
    job(3, DownloadPhaseDto.done, episode: 3, filePath: 'content://media/3'),
  ];
  await harness.pump(tester, const DownloadsScreen(), settle: false);
  await tester.pump(const Duration(milliseconds: 100));
  return harness;
}

void main() {
  testWidgets('play opens the downloaded episode in the app player', (
    tester,
  ) async {
    final harness = await open(tester);
    await tester.tap(find.byKey(const Key('download-play-3')));
    await tester.pumpAndSettle();
    final visit = harness.visits.single;
    expect(visit.path, Routes.watch);
    final request = visit.extra! as WatchRequest;
    expect(
      (request.downloadId, request.episode, request.title),
      (3, 3.0, 'Judul'),
    );
    expect(harness.device.opened, isEmpty);
    final container = ProviderScope.containerOf(
      tester.element(find.text('stub:${Routes.watch}')),
    );
    container.listen(historyProvider(MediaKindDto.anime), (_, _) {});
    await tester.pump();
    final asked = harness.library.historyCalls;
    Navigator.of(tester.element(find.text('stub:${Routes.watch}'))).pop();
    await tester.pumpAndSettle();
    expect(harness.library.historyCalls, greaterThan(asked));
  });

  testWidgets('another app is still one tap away', (tester) async {
    final harness = await open(tester);
    await tester.tap(find.byKey(const Key('download-open-3')));
    await tester.pump();
    expect(harness.device.opened, ['content://media/3']);
    expect(harness.visits, isEmpty);
  });

  testWidgets('a missing file says so and can leave the list', (tester) async {
    final harness = await open(tester);
    harness.device.missing = {'content://media/3'};
    await tester.tap(find.byKey(const Key('download-play-3')));
    await tester.pumpAndSettle();
    expect(find.text('File tidak ditemukan'), findsOneWidget);
    await tester.tap(find.text('Hapus dari daftar'));
    await tester.pumpAndSettle();
    expect(harness.downloads.removed, [(3, false)]);
    expect(harness.visits, isEmpty);
  });
}
