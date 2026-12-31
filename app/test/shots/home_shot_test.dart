import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/widgets/shelf.dart';

import '../support/app_shots.dart';
import '../support/design_sample.dart';
import '../support/real_images.dart';
import '../support/screen_shots.dart';

void main() {
  setUpAll(loadDesignFonts);

  shotSizes.forEach((device, size) {
    testWidgets('beranda di $device', (tester) async {
      useRealImages('$sampleFolder/gambar');
      final sample = designSample();
      await openWholeApp(
        tester,
        at: Routes.home,
        size: size,
        harness: sample.harness,
        extra: sample.extra,
      );
      await loadPictures(tester, turns: 160);
      await shoot('$device-beranda');
      for (var page = 2; page <= 4; page++) {
        await scrollShot(tester, size.height);
        await loadPictures(tester, turns: 40);
        await shoot('$device-beranda', page: page);
      }
      expect(find.byType(Shelf), findsWidgets);
      await closeShots(tester);
    }, skip: !hasDesignSample);
  });
}
