import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/theme/screen_room.dart';
import 'package:kolektaku/features/dev/gallery/sample_media.dart';
import 'package:kolektaku/widgets/media_card.dart';
import 'package:kolektaku/widgets/media_grid.dart';
import 'package:kolektaku/widgets/poster_columns.dart';

import 'widget_harness.dart';

Future<void> _open(WidgetTester tester, Size size) => pumpAtSize(
  tester,
  CustomScrollView(slivers: [MediaGridSliver(cards: sampleCards(20))]),
  size: size,
);

void main() {
  testWidgets('a phone fits three posters of at least 104', (tester) async {
    await _open(tester, phoneLarge);
    final cards = find.byType(MediaCard);
    final first = tester.getRect(cards.at(0));
    expect(first.left, 16);
    expect(first.width, closeTo(114, 0.1));
    expect(tester.getRect(cards.at(1)).left - first.right, closeTo(8, 0.1));
    expect(tester.getRect(cards.at(3)).left, 16);
    expect(tester.getRect(cards.at(3)).top - first.bottom, closeTo(18, 0.1));
  });

  testWidgets('a desktop fits eight posters of at least 150', (tester) async {
    await _open(tester, const Size(1440, 900));
    final cards = find.byType(MediaCard);
    final first = tester.getRect(cards.at(0));
    expect(first.left, 124);
    expect(tester.getRect(cards.at(1)).left - first.right, closeTo(12, 0.1));
    expect(tester.getRect(cards.at(7)).right, closeTo(1412, 0.1));
    expect(tester.getRect(cards.at(8)).top - first.bottom, closeTo(24, 0.1));
  });

  testWidgets('a very narrow place still shows one column', (tester) async {
    late PosterColumns columns;
    await pumpAtSize(
      tester,
      Builder(
        builder: (context) {
          columns = PosterColumns.of(ScreenRoom.of(context), 60);
          return const SizedBox();
        },
      ),
    );
    expect(columns.count, 1);
    expect(columns.width, 60);
  });
}
