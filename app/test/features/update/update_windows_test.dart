import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/update/update_panel.dart';
import 'package:kolektaku/features/update/update_providers.dart';
import 'package:kolektaku/features/update/update_state.dart';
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

  testWidgets('windows opens the release page instead of installing', (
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
}
