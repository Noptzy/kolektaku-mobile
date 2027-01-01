import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/settings/sheets/release_sheet.dart';
import 'package:kolektaku/features/update/update_labels.dart';
import 'package:kolektaku/features/update/update_panel.dart';
import 'package:kolektaku/features/update/update_providers.dart';
import 'package:kolektaku/features/update/update_state.dart';
import 'package:kolektaku/platform/apk_installer.dart';
import 'package:kolektaku/platform/url_opener.dart';
import 'package:kolektaku/src/rust/error.dart';

import '../../support/fake_update.dart';
import '../../support/fake_url_opener.dart';
import 'update_controller_test.dart' as logic;
import 'update_ui_support.dart';

void main() {
  test('a release without a build for this device is not an update', () async {
    final rig = logic.Rig();
    rig.gateway.checkError = const BridgeError(
      kind: BridgeErrorKind.unsupported,
      detail: 'no build for this device',
    );
    await rig.controller.checkNow();
    expect(rig.state.phase, UpdatePhase.upToDate);
  });

  testWidgets('a copy without an installer opens the release page', (
    tester,
  ) async {
    final rig = Rig();
    final opener = FakeUrlOpener();
    rig.gateway.offer = offerOf();
    await rig.harness.pump(
      tester,
      const UpdatePanel(),
      extra: [
        ...rig.overrides,
        updatesInPlaceProvider.overrideWithValue(false),
        urlOpenerProvider.overrideWithValue(opener),
      ],
    );
    await tester.tap(find.byKey(const Key('update-check')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('update-download')), findsNothing);
    await tester.tap(find.byKey(const Key('update-open-page')));
    expect(opener.opened, [releasePage]);
  });

  testWidgets('the release notes send such a copy there too', (tester) async {
    final rig = Rig();
    final opener = FakeUrlOpener();
    rig.gateway.offer = offerOf();
    await rig.harness.pump(
      tester,
      Builder(
        builder: (context) => GestureDetector(
          onTap: () => showReleaseSheet(context),
          child: const Text('buka'),
        ),
      ),
      extra: [
        ...rig.overrides,
        updatesInPlaceProvider.overrideWithValue(false),
        urlOpenerProvider.overrideWithValue(opener),
      ],
    );
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('release-update')));
    await tester.pumpAndSettle();
    expect(find.text('Buka unduhan'), findsOneWidget);
    await tester.tap(find.byKey(const Key('release-update')));
    expect(opener.opened, [releasePage]);
    expect(rig.gateway.downloads, isEmpty);
  });

  test('an install that fails does not blame the connection', () async {
    final rig = logic.Rig(auto: true);
    rig.gateway.offer = offerOf();
    rig.gateway.events = [progressOf(4, 4, path: '/cache/k.exe')];
    rig.installer.installError = const InstallFailure('terkunci');
    await rig.controller.checkNow();
    await rig.controller.install();
    expect(rig.state.phase, UpdatePhase.failed);
    expect(updateStatus(rig.state), 'Versi 2.1.0 belum terpasang. Coba lagi.');
  });
}
