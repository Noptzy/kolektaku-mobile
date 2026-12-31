import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/detail/page/title_page.dart';

import '../support/app_shots.dart';
import '../support/design_sample.dart';
import '../support/real_images.dart';
import '../support/sample_detail.dart';
import '../support/screen_shots.dart';

const _pages = {
  'detail': 10,
  'film': 10,
  'bioskop': 6,
  'komik': 10,
  'novel': 6,
};

void main() {
  setUpAll(loadDesignFonts);

  shotSizes.forEach((device, size) {
    _pages.forEach((name, most) {
      testWidgets('$name di $device', (tester) async {
        useRealImages('$sampleFolder/gambar');
        final sample = samplePage(name);
        await openWholeApp(
          tester,
          at: Routes.schedule,
          size: size,
          harness: sample.harness,
          then: sample.place,
        );
        await loadPictures(tester, turns: 120);
        await shoot('$device-$name');
        for (var page = 2; page <= most; page++) {
          if (!await scrollDetail(tester, size.height)) break;
          await loadPictures(tester, turns: 50);
          await shoot('$device-$name', page: page);
        }
        expect(find.byType(TitlePage), findsOneWidget);
        await closeShots(tester);
      }, skip: !hasDesignSample);
    });
  });
}
