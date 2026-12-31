import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/home/home_first_paint.dart';
import 'package:kolektaku/features/search/title_grid.dart';
import 'package:kolektaku/src/rust/dto/cards.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../support/app_shots.dart';
import '../support/design_sample.dart';
import '../support/real_images.dart';
import '../support/screen_shots.dart';

const _query = 'naruto';

class _Painted extends HomeFirstPaint {
  @override
  bool build() => true;
}

void main() {
  setUpAll(loadDesignFonts);

  shotSizes.forEach((device, size) {
    testWidgets('cari di $device', (tester) async {
      useRealImages('$sampleFolder/gambar');
      final sample = designSample();
      final home = await sample.harness.catalog.onHome!(MediaKindDto.anime);
      final cards = home.sections.last.cards.take(2).toList();
      sample.harness.catalog.searchResult = CardPageDto(
        cards: cards,
        hasNextPage: false,
        notices: const [],
      );
      await openWholeApp(
        tester,
        at: Routes.search,
        size: size,
        harness: sample.harness,
        extra: [
          ...sample.extra,
          homeFirstPaintProvider.overrideWith(_Painted.new),
        ],
      );
      await loadPictures(tester, turns: 260);
      await shoot('$device-cari');
      await scrollShot(tester, size.height);
      await loadPictures(tester, turns: 40);
      await shoot('$device-cari', page: 2);
      await tester.enterText(find.byType(EditableText), _query);
      await loadPictures(tester, turns: 120);
      await shoot('$device-cari-isi');
      await tester.tap(find.byKey(const Key('open-filters')));
      await loadPictures(tester, turns: 60);
      await shoot('$device-cari-filter');
      expect(find.byType(TitleGrid), findsOneWidget);
      await closeShots(tester);
    }, skip: !hasDesignSample);
  });
}
