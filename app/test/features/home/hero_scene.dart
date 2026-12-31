import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/title_kind.dart';
import 'package:kolektaku/features/dev/gallery/sample_media.dart';
import 'package:kolektaku/features/home/hero/hero_item.dart';
import 'package:kolektaku/features/home/hero/home_hero.dart';

import '../../support/screen_harness.dart';

const every = Duration(seconds: 3);

HeroItem item(int id, {TitleKind kind = TitleKind.anime}) => HeroItem(
  kind: kind,
  card: sampleCard(id, title: 'Judul $id'),
  place: 'Nomor $id di anime paling populer',
);

Future<ScreenHarness> show(
  WidgetTester tester, {
  int count = 3,
  Duration? autoPlay,
  Size size = const Size(390, 844),
  void Function(ScreenHarness harness)? prepare,
  ValueChanged<HeroItem>? onOpen,
  ValueChanged<HeroItem>? onPlay,
}) async {
  final harness = ScreenHarness();
  prepare?.call(harness);
  await harness.pump(
    tester,
    Align(
      alignment: Alignment.topLeft,
      child: HomeHero(
        items: [for (var id = 1; id <= count; id++) item(id)],
        autoPlay: autoPlay,
        onOpen: onOpen ?? (_) {},
        onPlay: onPlay ?? (_) {},
      ),
    ),
    size: size,
  );
  return harness;
}

Finder shown(int id) => find.text('Nomor $id di anime paling populer');

Future<void> turn(WidgetTester tester) async {
  await tester.pump(every);
  await tester.pump(const Duration(milliseconds: 600));
}
