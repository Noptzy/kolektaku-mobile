import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/settings/settings_screen.dart';
import 'package:kolektaku/platform/url_opener.dart';

import '../../support/fake_url_opener.dart';
import '../../support/screen_harness.dart';
import 'settings_support.dart';

const _row = Key('support-row');

Future<FakeUrlOpener> _open(WidgetTester tester, Size size) async {
  stopMotion(tester);
  final opener = FakeUrlOpener();
  await ScreenHarness().pump(
    tester,
    const SettingsScreen(),
    size: size,
    extra: [urlOpenerProvider.overrideWithValue(opener)],
  );
  return opener;
}

void main() {
  for (final size in const [Size(390, 844), Size(1440, 790)]) {
    testWidgets('one tap opens the support page at $size', (tester) async {
      final opener = await _open(tester, size);
      await tester.ensureVisible(find.byKey(_row));
      await tester.tap(find.byKey(_row));
      await tester.pumpAndSettle();
      expect(opener.opened, ['https://saweria.co/noptzy']);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('searching for a donation finds it', (tester) async {
    await _open(tester, const Size(390, 844));
    await tester.enterText(find.byKey(const Key('settings-search')), 'donasi');
    await tester.pumpAndSettle();
    expect(find.byKey(_row), findsOneWidget);
  });
}
