import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/gateway_providers.dart';
import 'package:kolektaku/features/watch/player/picture_light_page.dart';
import 'package:kolektaku/features/watch/player/playback_engine.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';

import '../../support/fake_settings_gateway.dart';
import 'fake_engine.dart';
import 'player_settings_support.dart';
import 'watch_harness.dart';

class _LightEngine extends FakeEngine implements PictureLightControl {
  final List<PictureLightDto> lights = [];

  @override
  final ValueNotifier<bool> deepColor = ValueNotifier(false);

  @override
  void setLight(PictureLightDto light) => lights.add(light);
}

class _SavingHarness extends WatchHarness {
  _SavingHarness({super.engine});

  final FakeSettingsGateway settings = FakeSettingsGateway();

  @override
  Widget app() => ProviderScope(
    overrides: [settingsGatewayProvider.overrideWithValue(settings)],
    child: super.app(),
  );
}

void main() {
  test('a deep colour video is named next to the chosen light', () {
    expect(pictureLightLabel(PictureLightDto.auto, deep: false), 'Otomatis');
    expect(
      pictureLightLabel(PictureLightDto.auto, deep: true),
      contains('HDR'),
    );
  });

  testWidgets('the light is picked in the player and remembered', (
    tester,
  ) async {
    final engine = _LightEngine();
    final harness = _SavingHarness(engine: engine);
    await harness.open(tester);
    expect(engine.lights, [PictureLightDto.auto]);
    await openRow(tester, 'light');
    expect(isChosen(tester, 'Otomatis'), isTrue);
    await pick(tester, 'Lebih terang');
    expect(engine.lights.last, PictureLightDto.brighter);
    expect(harness.settings.saves.last.pictureLight, PictureLightDto.brighter);
  });

  testWidgets('a player that cannot change the light does not offer it', (
    tester,
  ) async {
    await WatchHarness().open(tester);
    await openMore(tester);
    expect(find.text('Terang gambar'), findsNothing);
  });
}
