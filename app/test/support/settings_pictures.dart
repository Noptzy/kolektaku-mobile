import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/dto/sources.dart';
import 'package:kolektaku/widgets/cat_loader.dart' show catFaceAsset;

import 'screen_harness.dart';

const _pictures = [
  'assets/preview/scene.jpg',
  'assets/preview/comic.jpg',
  catFaceAsset,
];

Future<void> loadSettingsPictures(WidgetTester tester) async {
  final context = tester.element(find.byType(Navigator).first);
  await tester.runAsync(() async {
    for (final picture in _pictures) {
      await precacheImage(AssetImage(picture), context);
    }
  });
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

SourceStatusDto sampleSource(
  String id, {
  MediaKindDto kind = MediaKindDto.anime,
  bool enabled = true,
}) => SourceStatusDto(
  id: id,
  name: id,
  kind: kind,
  enabled: enabled,
  skipped: false,
  summary: 'Server cadangan',
);

ScreenHarness settingsHarness() {
  final harness = ScreenHarness();
  harness.sources.statuses = [
    for (var at = 1; at <= 5; at++) sampleSource('a$at', enabled: at != 4),
    for (var at = 1; at <= 3; at++)
      sampleSource('k$at', kind: MediaKindDto.manga),
    for (var at = 1; at <= 2; at++)
      sampleSource('n$at', kind: MediaKindDto.novel),
  ];
  return harness;
}
