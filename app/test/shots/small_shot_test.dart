import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/downloads/downloads_screen.dart';
import 'package:kolektaku/features/key_prompt/key_prompt_dialog.dart';
import 'package:kolektaku/features/offline/offline_home.dart';
import 'package:kolektaku/features/scene_search/scene_search_screen.dart';
import 'package:kolektaku/features/welcome/welcome_screen.dart';
import 'package:kolektaku/src/rust/dto/catalog_keys.dart';
import 'package:kolektaku/src/rust/dto/downloads.dart';

import '../features/downloads/download_support.dart';
import '../support/real_images.dart';
import '../support/screen_harness.dart';
import '../support/screen_shots.dart';

final _screens = <String, Widget>{
  'unduhan': const DownloadsScreen(),
  'gambar': const SceneSearchScreen(),
  'sambutan': const WelcomeScreen(),
  'kunci': const KeyPromptDialog(services: CatalogServiceDto.values),
  'offline': const OfflineHome(),
};

void main() {
  setUpAll(loadDesignFonts);

  shotSizes.forEach((device, size) {
    _screens.forEach((name, screen) {
      testWidgets('$name di $device', (tester) async {
        final harness = ScreenHarness();
        harness.downloads.jobs = [
          job(1, DownloadPhaseDto.fetching, progress: 0.4, bytes: 90000000),
          job(2, DownloadPhaseDto.done, episode: 2, filePath: 'dua.mkv'),
          job(3, DownloadPhaseDto.failed, episode: 3),
        ];
        await harness.pump(tester, screen, size: size, settle: false);
        await loadPictures(tester, turns: 20);
        await shoot('$device-kecil-$name');
        expect(find.byWidget(screen), findsOneWidget);
        await closeShots(tester);
      });
    });
  });
}
