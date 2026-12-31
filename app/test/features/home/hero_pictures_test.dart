import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/title_kind.dart';
import 'package:kolektaku/features/dev/gallery/sample_media.dart';
import 'package:kolektaku/features/home/hero/hero_item.dart';
import 'package:kolektaku/features/home/hero/home_hero.dart';
import 'package:kolektaku/src/rust/dto/art.dart';
import 'package:kolektaku/src/rust/dto/sources.dart';
import 'package:kolektaku/widgets/cover_image.dart';
import 'package:kolektaku/widgets/title_picture.dart';

import '../../support/sample_detail.dart';
import '../../support/screen_harness.dart';

const _wide = Size(1440, 900);
const _phone = Size(390, 844);

Future<TitlePicture> _shown(
  WidgetTester tester, {
  required Size size,
  TitleKind kind = TitleKind.anime,
  void Function(ScreenHarness harness)? prepare,
}) async {
  final harness = ScreenHarness();
  harness.catalog.detailResult = _detail();
  prepare?.call(harness);
  await harness.pump(
    tester,
    HomeHero(
      items: [HeroItem(kind: kind, card: sampleCard(1), place: '')],
      onOpen: (_) {},
      onPlay: (_) {},
    ),
    size: size,
  );
  await tester.pump(const Duration(milliseconds: 50));
  return tester.widget(find.byType(TitlePicture).first);
}

DetailViewDto _detail() => samplePage('detail').harness.catalog.detailResult!;

void main() {
  final known = _detail().catalog!.detail;

  testWidgets('without art the banner of the title fills a wide hero', (
    tester,
  ) async {
    final picture = await _shown(tester, size: _wide);
    expect(known.bannerUrl, isNotNull);
    expect(picture.wideUrl, known.bannerUrl);
  });

  testWidgets('art of the title goes first and nothing else is asked', (
    tester,
  ) async {
    late ScreenHarness used;
    final picture = await _shown(
      tester,
      size: _wide,
      prepare: (harness) {
        used = harness;
        harness.art.anime[1] = const TitleArtDto(wides: ['w'], posters: []);
      },
    );
    expect(picture.wideUrl, 'w');
    expect(used.catalog.detailCalls, 0);
  });

  testWidgets('a book also gets its banner', (tester) async {
    final picture = await _shown(tester, size: _wide, kind: TitleKind.manga);
    expect(picture.wideUrl, known.bannerUrl);
  });

  testWidgets('a phone shows the sharp cover', (tester) async {
    final picture = await _shown(tester, size: _phone);
    expect(picture.coverUrl, known.summary.coverHdUrl);
  });

  testWidgets('a failed request keeps the soft cover', (tester) async {
    final picture = await _shown(
      tester,
      size: _wide,
      prepare: (harness) => harness.catalog.detailError = StateError('mati'),
    );
    expect(picture.wideUrl, isNull);
  });

  testWidgets('a lone cover also stands sharp beside the soft one', (
    tester,
  ) async {
    final picture = await _shown(
      tester,
      size: _wide,
      prepare: (harness) => harness.catalog.detailError = StateError('mati'),
    );
    expect(picture.coverBeside, isTrue);
    final covers = find.descendant(
      of: find.byType(TitlePicture).first,
      matching: find.byType(CoverImage),
    );
    expect(covers, findsNWidgets(2));
    final soft = find.ancestor(
      of: covers.last,
      matching: find.byType(ImageFiltered),
    );
    expect(soft, findsNothing);
  });
}
