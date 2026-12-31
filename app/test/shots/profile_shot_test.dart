import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/profile/profile_screen.dart';

import '../support/app_shots.dart';
import '../support/design_sample.dart';
import '../support/real_images.dart';
import '../support/sample_profile.dart';
import '../support/screen_shots.dart';

const _pages = {'orang': 4, 'karakter': 3, 'studio': 3};

void main() {
  setUpAll(loadDesignFonts);

  shotSizes.forEach((device, size) {
    _pages.forEach((name, most) {
      testWidgets('$name di $device', (tester) async {
        useRealImages('$sampleFolder/gambar');
        final sample = sampleProfile(name);
        await openWholeApp(
          tester,
          at: Routes.home,
          size: size,
          harness: sample.harness,
          then: sample.place,
        );
        await loadPictures(tester, turns: 120);
        await shoot('$device-$name');
        for (var page = 2; page <= most; page++) {
          final moved = await scrollDetail(
            tester,
            size.height,
            screen: ProfileScreen,
          );
          if (!moved) break;
          await loadPictures(tester, turns: 50);
          await shoot('$device-$name', page: page);
        }
        expect(find.byType(ProfileScreen), findsOneWidget);
        await closeShots(tester);
      }, skip: !hasDesignSample);
    });
  });
}
