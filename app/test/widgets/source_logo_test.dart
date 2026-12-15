import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/widgets/source_logo.dart';

import '../support/screen_harness.dart';

Future<ScreenHarness> show(
  WidgetTester tester, {
  Map<String, String> logos = const {},
}) async {
  final harness = ScreenHarness();
  harness.sources.logos = logos;
  await harness.pump(
    tester,
    const Center(
      child: SourceLogo(sourceId: 'kura', label: 'Sumber anime 2'),
    ),
  );
  return harness;
}

void main() {
  test('the initial is the source number, or the first letter', () {
    expect(logoInitial('Sumber anime 2'), '2');
    expect(logoInitial('torrent'), 'T');
    expect(logoInitial('  '), '?');
  });

  testWidgets('without a logo the initial shows in a 20 px square', (
    tester,
  ) async {
    final harness = await show(tester);
    expect(find.text('2'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('source-logo-kura'))),
      const Size.square(20),
    );
    expect(harness.sources.logoAsks, ['kura']);
  });

  testWidgets('a found logo is drawn from the image cache', (tester) async {
    await show(tester, logos: {'kura': 'https://kura.test/logo.png'});
    expect(find.byType(CachedNetworkImage), findsOneWidget);
  });
}
