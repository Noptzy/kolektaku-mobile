import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/collection/collection_screen.dart';
import 'package:kolektaku/features/offline/offline_titles.dart';
import 'package:kolektaku/src/rust/dto/downloads.dart';
import 'package:kolektaku/widgets/media_card.dart';

import '../../support/screen_harness.dart';
import '../collection/collection_support.dart';
import '../downloads/download_support.dart';

void main() {
  testWidgets('offline, titles without downloads are dimmed and stay shut', (
    tester,
  ) async {
    final harness = ScreenHarness();
    harness.network.offlineMode = true;
    harness.library.favoriteResult = [
      favorite(1, title: 'Terunduh'),
      favorite(2, title: 'Belum diunduh'),
    ];
    harness.downloads.jobs = [
      job(5, DownloadPhaseDto.done, episode: 1, filePath: '/f/5.mkv'),
    ];
    await harness.pump(tester, const CollectionScreen());
    await tester.pump(const Duration(milliseconds: 100));
    MediaCard cardOf(String title) => tester.widget<MediaCard>(
      find.ancestor(of: find.text(title), matching: find.byType(MediaCard)),
    );
    expect(cardOf('Terunduh').dimmed, isFalse);
    expect(cardOf('Belum diunduh').dimmed, isTrue);
    expect(cardOf('Belum diunduh').tag, needsInternet);
    await tester.tap(find.text('Belum diunduh'));
    await tester.pump();
    expect(harness.visits, isEmpty);
    await tester.tap(find.text('Terunduh'));
    await tester.pumpAndSettle();
    expect(harness.visits, hasLength(1));
  });
}
