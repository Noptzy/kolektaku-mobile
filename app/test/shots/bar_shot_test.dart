import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/detail/page/title_page.dart';
import 'package:kolektaku/features/home/home_busy.dart';
import 'package:kolektaku/widgets/floating_dock.dart';

import '../support/app_shots.dart';
import '../support/design_sample.dart';
import '../support/real_images.dart';
import '../support/sample_detail.dart';
import '../support/screen_shots.dart';

const _moments = [80, 80, 80, 80, 400];

void main() {
  setUpAll(loadDesignFonts);

  testWidgets('navbar jadi bilah judul', (tester) async {
    useRealImages('$sampleFolder/gambar');
    final sample = samplePage('detail');
    await openWholeApp(
      tester,
      at: Routes.collection,
      size: shotSizes['hp']!,
      harness: sample.harness,
    );
    await loadPictures(tester, turns: 20);
    final router = GoRouter.of(tester.element(find.byType(FloatingDock)));
    unawaited(router.push<void>(sample.place.path, extra: sample.place.extra));
    await tester.pump();
    for (final (index, wait) in _moments.indexed) {
      await tester.pump(Duration(milliseconds: wait));
      await shoot('hp-lebur', page: index + 1);
    }
    await loadPictures(tester, turns: 60);
    await shoot('hp-lebur', page: _moments.length + 1);
    expect(find.byType(TitlePage), findsOneWidget);
    await closeShots(tester);
  }, skip: !hasDesignSample);

  shotSizes.forEach((device, size) {
    testWidgets('beranda memuat di $device', (tester) async {
      await openWholeApp(
        tester,
        at: Routes.home,
        size: size,
        extra: [homeBusyProvider.overrideWithValue(true)],
      );
      await tester.pump(const Duration(milliseconds: 700));
      await shoot('$device-beranda-memuat');
      await closeShots(tester);
    });
  });
}
