import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/watch_details.dart';

import 'watch_harness.dart';

double _offset(WidgetTester tester) {
  final list = find.descendant(
    of: find.byType(WatchDetails),
    matching: find.byType(CustomScrollView),
  );
  return tester.widget<CustomScrollView>(list).controller!.offset;
}

void main() {
  testWidgets('an early episode leaves the page at the top', (tester) async {
    await WatchHarness(episode: 2, unitCount: 40).open(tester);
    await tester.pump(const Duration(milliseconds: 400));
    expect(_offset(tester), 0);
    expect(find.text('Selanjutnya'), findsOneWidget);
  });

  testWidgets('a late episode is brought into view', (tester) async {
    await WatchHarness(episode: 38, unitCount: 40).open(tester);
    for (var frame = 0; frame < 30; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(_offset(tester), greaterThan(1000));
    expect(find.text('Sedang diputar'), findsOneWidget);
  });
}
