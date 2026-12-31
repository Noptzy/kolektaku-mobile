import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/settings/setting_id.dart';

import 'settings_support.dart';

void main() {
  testWidgets('the app page can show the welcome again', (tester) async {
    final harness = await openPage(tester, 'aplikasi');
    expect(find.text('Sambutan'), findsOneWidget);
    await openRow(tester, SettingId.welcome);
    expect(harness.visits.last.path, Routes.welcome);
  });

  testWidgets('the row is easy to reach', (tester) async {
    await openPage(tester, 'aplikasi');
    final size = tester.getSize(settingRow(SettingId.welcome));
    expect(size.height, greaterThanOrEqualTo(48));
  });
}
