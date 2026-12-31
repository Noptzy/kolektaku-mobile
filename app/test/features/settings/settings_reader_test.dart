import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/settings_providers.dart';
import 'package:kolektaku/features/settings/setting_id.dart';
import 'package:kolektaku/features/settings/settings_edit.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';

import 'settings_support.dart';

void main() {
  testWidgets('continuing into the next chapter is on and can be turned off', (
    tester,
  ) async {
    final harness = await openPage(tester, 'pembaca');
    expect(find.text('Membaca'), findsOneWidget);
    expect(isOn(tester, SettingId.continuous), isTrue);
    await openRow(tester, SettingId.continuous);
    expect(harness.settings.saves.last.continuousReading, isFalse);
  });

  testWidgets('a phone offers two ways to read a comic, a wide window three', (
    tester,
  ) async {
    await openPage(tester, 'membaca');
    expect(find.text('2 halaman'), findsNothing);
    await openPage(tester, 'membaca', size: const Size(1440, 900));
    expect(find.text('2 halaman'), findsOneWidget);
  });

  testWidgets('two pages chosen on a computer read as one page on a phone', (
    tester,
  ) async {
    await openPage(
      tester,
      'membaca',
      stored: defaultSettings.copyWith(comicView: ComicViewDto.double),
    );
    expect(
      chosen<ComicViewDto>(tester, SettingId.comicView),
      ComicViewDto.single,
    );
  });

  testWidgets('the direction waits until pages are turned', (tester) async {
    final harness = await openPage(tester, 'membaca');
    await tester.tap(find.text('Ke kiri'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(harness.settings.saves, isEmpty);
    await choose(tester, SettingId.comicView, '1 halaman');
    await choose(tester, SettingId.comicDirection, 'Ke kiri');
    final saved = harness.settings.saves.last;
    expect(saved.comicView, ComicViewDto.single);
    expect(saved.comicDirection, ComicDirectionDto.rightToLeft);
  });

  testWidgets('the novel look is saved piece by piece', (tester) async {
    final harness = await openPage(tester, 'membaca');
    await choose(tester, SettingId.readingSize, 'Besar');
    await choose(tester, SettingId.readingSpacing, 'Renggang');
    await choose(tester, SettingId.readingFace, 'Berkait');
    await choose(tester, SettingId.readingPaper, 'Krem');
    final saved = harness.settings.saves.last;
    expect(saved.readingSize, ReadingSizeDto.large);
    expect(saved.readingSpacing, ReadingSpacingDto.loose);
    expect(saved.readingFace, ReadingFaceDto.serif);
    expect(saved.readingPaper, ReadingPaperDto.cream);
  });
}
