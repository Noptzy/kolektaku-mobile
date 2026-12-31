import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/watch/watch_screen.dart';

import '../support/app_shots.dart';
import '../support/design_sample.dart';
import '../support/real_images.dart';
import '../support/sample_watch.dart';
import '../support/screen_shots.dart';

const _pages = {'tonton': 6, 'tonton-film': 3, 'tonton-series': 4};

void _quietPlatform(WidgetTester tester) {
  final messenger = tester.binding.defaultBinaryMessenger;
  for (final name in const ['pip', 'awake']) {
    final channel = MethodChannel('app.kolektaku.mobile/$name');
    messenger.setMockMethodCallHandler(channel, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }
}

Future<SampleWatch> _open(WidgetTester tester, String name, Size size) async {
  _quietPlatform(tester);
  useRealImages('$sampleFolder/gambar');
  final sample = sampleWatch(name);
  await openWholeApp(
    tester,
    at: Routes.schedule,
    size: size,
    harness: sample.harness,
    extra: sample.extra,
    then: sample.place,
  );
  await loadPictures(tester, turns: 120);
  sample.engine.emit(position: sample.at, playing: true);
  await loadPictures(tester, turns: 12);
  return sample;
}

void main() {
  setUpAll(loadDesignFonts);

  shotSizes.forEach((device, size) {
    _pages.forEach((name, most) {
      testWidgets('$name di $device', (tester) async {
        await _open(tester, name, size);
        await shoot('$device-$name');
        for (var page = 2; page <= most; page++) {
          final moved = await scrollDetail(
            tester,
            size.height,
            screen: WatchScreen,
          );
          if (!moved) break;
          await loadPictures(tester, turns: 40);
          await shoot('$device-$name', page: page);
        }
        expect(find.byType(WatchScreen), findsOneWidget);
        await closeShots(tester);
      }, skip: !hasDesignSample);
    });

    testWidgets('penuh di $device', (tester) async {
      final low = size.width < size.height;
      await _open(tester, 'tonton', low ? size.flipped : size);
      await tester.tap(find.byKey(const Key('fullscreen')));
      await loadPictures(tester, turns: 20);
      await shoot('$device-tonton-penuh');
      expect(find.byType(WatchScreen), findsOneWidget);
      await closeShots(tester);
    }, skip: !hasDesignSample);
  });
}
