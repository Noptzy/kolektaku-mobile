import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/detail/gallery/shot_tile.dart';
import 'package:kolektaku/features/detail/gallery/title_gallery.dart';

import '../support/app_shots.dart';
import '../support/design_sample.dart';
import '../support/real_images.dart';
import '../support/sample_detail.dart';
import '../support/screen_shots.dart';

void main() {
  setUpAll(loadDesignFonts);

  shotSizes.forEach((device, size) {
    testWidgets('galeri di $device', (tester) async {
      useRealImages('$sampleFolder/gambar');
      final sample = samplePage('detail');
      await openWholeApp(
        tester,
        at: Routes.schedule,
        size: size,
        harness: sample.harness,
        then: sample.place,
      );
      await loadPictures(tester, turns: 60);
      for (var turn = 0; turn < 8; turn++) {
        if (find.byType(TitleGallery).evaluate().isNotEmpty) break;
        await scrollDetail(tester, 300);
      }
      await tester.ensureVisible(find.byKey(const Key('gallery-count')));
      await loadPictures(tester, turns: 60);
      await shoot('$device-galeri');
      final tile = find.byType(ShotTile).at(1);
      await tester.ensureVisible(tile);
      await tester.pump();
      await tester.tap(tile);
      await loadPictures(tester, turns: 40);
      await shoot('$device-galeri-besar');
      expect(find.byKey(const Key('picture-pages')), findsOneWidget);
      await closeShots(tester);
    }, skip: !hasDesignSample);
  });
}
