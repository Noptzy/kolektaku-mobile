import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/settings/setting_id.dart';
import 'package:kolektaku/src/rust/dto/downloads.dart';

import 'settings_support.dart';

void main() {
  testWidgets('choosing subtitles and quality saves both', (tester) async {
    final harness = await openPage(tester, 'unduhan');
    await choose(tester, SettingId.saveSubtitle, 'Teks asli');
    expect(harness.downloads.saved.subtitles, DownloadSubtitlesDto.original);
    await choose(tester, SettingId.saveQuality, '480p');
    expect(harness.downloads.saved.quality, '480');
    expect(harness.downloads.saved.subtitles, DownloadSubtitlesDto.original);
  });

  testWidgets('the app page leads to the list of downloads', (tester) async {
    final harness = await openPage(tester, 'aplikasi');
    await openRow(tester, SettingId.downloads);
    expect(harness.visits.last.path, '/unduhan');
  });
}
