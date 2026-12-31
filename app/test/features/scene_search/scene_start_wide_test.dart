import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'scene_start_test.dart' show open;

void main() {
  const wide = Size(1440, 790);

  testWidgets('the computer only offers a file, never a camera', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    await open(tester, size: wide);
    final camera = find.byKey(const Key('take-photo')).evaluate().length;
    final file = find.byKey(const Key('pick-file')).evaluate().length;
    debugDefaultTargetPlatformOverride = null;
    expect((camera, file), (0, 1));
  });

  testWidgets('a wide window shows the whole page without scrolling', (
    tester,
  ) async {
    await open(tester, size: wide);
    final cards = [
      for (final name in ['good', 'tilted', 'fanart'])
        tester.getRect(find.byKey(Key('example-$name'))),
    ];
    expect(cards.map((one) => one.top).toSet(), hasLength(1));
    expect(cards.last.bottom, lessThan(wide.height));
    expect(tester.takeException(), isNull);
  });
}
