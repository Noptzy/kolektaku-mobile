import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/theme/logo_light.dart';
import 'package:kolektaku/widgets/title_logo.dart';

import '../support/screen_harness.dart';

Uint8List _pixels(List<List<int>> pixels) =>
    Uint8List.fromList([for (final one in pixels) ...one]);

void main() {
  group('titleLogoSize', () {
    test('follows the design for the hero and the title page', () {
      final phone = titleLogoSize(ratio: 3.46, side: 136, tall: 104, room: 308);
      expect(phone.width, closeTo(252.95, 0.1));
      expect(phone.height, closeTo(73.1, 0.1));
    });

    test('a square logo is held back by its height', () {
      final size = titleLogoSize(ratio: 0.5, side: 136, tall: 104, room: 400);
      expect(size, const Size(52, 104));
    });

    test('a very wide logo never leaves its room', () {
      final size = titleLogoSize(ratio: 9, side: 136, tall: 104, room: 300);
      expect(size.width, 300);
      expect(size.height, closeTo(33.3, 0.1));
    });

    test('each place has its own share of the room', () {
      expect(LogoScale.face.of(20, 358).width, closeTo(307.88, 0.01));
      expect(LogoScale.wideHero.of(20, 900).width, 480);
      expect(LogoScale.watch.of(1, 358), const Size(80, 80));
    });
  });

  group('logoIsTooDark', () {
    const black = [0, 0, 0, 255];
    const white = [255, 255, 255, 255];
    const clear = [255, 255, 255, 0];

    test('a black logo on nothing is too dark', () {
      expect(logoIsTooDark(_pixels([black, black, clear])), isTrue);
    });

    test('light letters with a dark edge are fine', () {
      expect(logoIsTooDark(_pixels([black, white, black])), isFalse);
    });

    test('an empty picture is left alone', () {
      expect(logoIsTooDark(_pixels([clear])), isFalse);
    });
  });

  Future<void> show(WidgetTester tester, String? url) => ScreenHarness().pump(
    tester,
    Align(
      child: TitleLogo(
        title: 'Judul',
        url: url,
        ratio: 2,
        scale: LogoScale.face,
        fallback: const Text('Judul'),
      ),
    ),
    settle: false,
  );

  testWidgets('without a logo the title is written out', (tester) async {
    await show(tester, null);
    expect(find.text('Judul'), findsOneWidget);
    expect(find.byType(CachedNetworkImage), findsNothing);
  });

  testWidgets('a logo that fails to load falls back to the title', (
    tester,
  ) async {
    await show(tester, 'https://x.test/logo.png');
    final image = tester.widget<CachedNetworkImage>(
      find.byType(CachedNetworkImage),
    );
    final shown = image.errorWidget!(
      tester.element(find.byType(TitleLogo)),
      '',
      '',
    );
    expect(shown, isA<Text>());
  });
}
