import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/data/providers/schedule_providers.dart';
import 'package:kolektaku/widgets/timeline/time_card.dart';

import '../support/app_shots.dart';
import '../support/design_sample.dart';
import '../support/real_images.dart';
import '../support/sample_schedule.dart';
import '../support/screen_shots.dart';

void main() {
  setUpAll(loadDesignFonts);

  shotSizes.forEach((device, size) {
    testWidgets('jadwal di $device', (tester) async {
      useRealImages('$sampleFolder/gambar');
      final sample = designSample();
      sample.harness.schedule.titles = sampleSchedule();
      await openWholeApp(
        tester,
        at: Routes.schedule,
        size: size,
        harness: sample.harness,
        extra: [
          ...sample.extra,
          clockProvider.overrideWithValue(() => sampleNow),
        ],
      );
      await loadPictures(tester, turns: 300);
      await shoot('$device-jadwal');
      for (var page = 2; page <= 3; page++) {
        await scrollShot(tester, size.height);
        await loadPictures(tester, turns: 60);
        await shoot('$device-jadwal', page: page);
      }
      expect(find.byType(TimeCard), findsWidgets);
      await closeShots(tester);
    }, skip: !hasDesignSample);
  });
}
