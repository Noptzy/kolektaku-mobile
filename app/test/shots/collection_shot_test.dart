import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/collection/collection_sections.dart';
import 'package:kolektaku/src/rust/dto/cards.dart';
import 'package:kolektaku/src/rust/dto/library.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/dto/sources.dart';

import '../support/app_shots.dart';
import '../support/design_sample.dart';
import '../support/real_images.dart';
import '../support/screen_shots.dart';

FavoriteDto _kept(MediaKindDto kind, MediaCardDto card, int order) =>
    FavoriteDto(
      reference: card.reference,
      kind: kind,
      title: card.title,
      coverUrl: card.coverUrl,
      score: card.score,
      year: card.year,
      format: card.format,
      addedAtSecs: BigInt.from(100 - order),
    );

void main() {
  setUpAll(loadDesignFonts);

  shotSizes.forEach((device, size) {
    testWidgets('koleksi di $device', (tester) async {
      useRealImages('$sampleFolder/gambar');
      final sample = designSample();
      final library = sample.harness.library;
      library.historyResult = library.continueResult;
      final kept = <FavoriteDto>[];
      for (final kind in MediaKindDto.values) {
        final home = await sample.harness.catalog.onHome!(kind);
        for (final card in home.sections.first.cards.take(2)) {
          kept.add(_kept(kind, card, kept.length));
        }
      }
      library.favoriteResult = kept;
      await openWholeApp(
        tester,
        at: Routes.collection,
        size: size,
        harness: sample.harness,
        extra: sample.extra,
      );
      await loadPictures(tester, turns: 260);
      await shoot('$device-koleksi');
      await tester.tap(find.bySemanticsLabel('Lihat semua Riwayat'));
      await loadPictures(tester, turns: 60);
      await shoot('$device-koleksi-riwayat');
      expect(find.byType(SectionTitle), findsOneWidget);
      await closeShots(tester);
    }, skip: !hasDesignSample);

    testWidgets('genre di $device', (tester) async {
      useRealImages('$sampleFolder/gambar');
      final sample = designSample();
      final home = await sample.harness.catalog.onHome!(MediaKindDto.anime);
      sample.harness.catalog.discoverResult = CardPageDto(
        cards: [for (final one in home.sections) ...one.cards],
        hasNextPage: false,
        notices: const [],
      );
      await openWholeApp(
        tester,
        at: Routes.collection,
        size: size,
        harness: sample.harness,
        extra: sample.extra,
        then: (
          path: Routes.genre,
          extra: (
            kind: MediaKindDto.anime,
            genre: const GenreDto(slug: '', name: 'Action'),
          ),
        ),
      );
      await loadPictures(tester, turns: 260);
      await shoot('$device-genre');
      await closeShots(tester);
    }, skip: !hasDesignSample);
  });
}
