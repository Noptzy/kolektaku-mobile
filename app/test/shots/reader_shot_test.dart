import 'dart:ui' as ui;

import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/theme/kolektaku_theme.dart';
import 'package:kolektaku/data/providers/gateway_providers.dart';
import 'package:kolektaku/features/reader/read_request.dart';
import 'package:kolektaku/features/reader/reader_look.dart';
import 'package:kolektaku/features/reader/reader_screen.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../features/reader/reader_harness.dart';
import '../support/fake_settings_gateway.dart';
import '../support/real_images.dart';
import '../support/screen_shots.dart';

late final ImageProvider _page;

Future<void> _cutPage() async {
  final bytes = await rootBundle.load('assets/preview/comic.jpg');
  final codec = await ui.instantiateImageCodec(bytes.buffer.asUint8List());
  final strip = (await codec.getNextFrame()).image;
  final size = Size(strip.width / 4, strip.height.toDouble());
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawImageRect(
    strip,
    Offset.zero & size,
    Offset.zero & (size * 2),
    Paint()..filterQuality = FilterQuality.high,
  );
  final page = await recorder.endRecording().toImage(
    (size.width * 2).round(),
    (size.height * 2).round(),
  );
  final png = await page.toByteData(format: ui.ImageByteFormat.png);
  _page = MemoryImage(png!.buffer.asUint8List());
}

const _looks = <String, ReaderLook>{
  'gulir': plainLook,
  'satu': (view: ComicViewDto.single, leftward: false),
  'dua': (view: ComicViewDto.double, leftward: true),
};

Future<void> _open(WidgetTester tester, Size size, ReaderLook look) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final harness = ReaderHarness(pageCount: 60, unitCount: 205, resume: 6);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        settingsGatewayProvider.overrideWithValue(FakeSettingsGateway()),
      ],
      child: ShadApp(
        debugShowCheckedModeBanner: false,
        darkTheme: kolektakuDarkTheme(),
        themeMode: ThemeMode.dark,
        home: ReaderScreen(
          request: ReadRequest(
            reference: reference,
            title: 'Kimetsu no Yaiba',
            chapter: 1,
          ),
          loader: harness.loader,
          progress: harness.progress,
          imageFor: (url, width) => _page,
          look: look,
        ),
      ),
    ),
  );
  await loadPictures(tester, turns: 70);
}

void main() {
  setUpAll(() async {
    await loadDesignFonts();
    await _cutPage();
  });

  shotSizes.forEach((device, size) {
    _looks.forEach((name, look) {
      testWidgets('baca $name di $device', (tester) async {
        await _open(tester, size, look);
        await shoot('$device-baca-$name');
        expect(find.byType(ReaderScreen), findsOneWidget);
        await closeShots(tester);
      }, skip: device == 'hp' && name == 'dua');
    });

    for (final (key, name) in [
      ('reader-look', 'opsi'),
      ('chapters', 'daftar'),
    ]) {
      testWidgets('baca $name di $device', (tester) async {
        await _open(tester, size, plainLook);
        await tester.tap(find.byKey(Key(key)));
        await loadPictures(tester, turns: 14);
        await shoot('$device-baca-$name');
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        expect(find.byType(ReaderScreen), findsOneWidget);
        await closeShots(tester);
      });
    }
  });
}
