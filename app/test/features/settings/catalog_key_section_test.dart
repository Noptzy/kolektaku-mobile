import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/settings/catalog_key_labels.dart';
import 'package:kolektaku/features/settings/catalog_key_section.dart';
import 'package:kolektaku/src/rust/dto/catalog_keys.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../support/fake_catalog_key_gateway.dart';
import '../../support/screen_harness.dart';

Finder _inTmdb(Finder matching) => find.descendant(
  of: find.byKey(const Key('catalog-key-tmdb')),
  matching: matching,
);

Future<FakeCatalogKeyGateway> open(WidgetTester tester) async {
  final harness = ScreenHarness();
  await harness.pump(
    tester,
    const SingleChildScrollView(child: CatalogKeySection()),
  );
  return harness.catalogKeys;
}

Future<void> submit(WidgetTester tester, String key) async {
  await tester.enterText(_inTmdb(find.byType(ShadInput)), key);
  await tester.tap(_inTmdb(find.text('Simpan kunci')));
  await tester.pumpAndSettle();
}

void main() {
  test('the summary names the active services only', () {
    expect(catalogKeySummary(null), 'Kunci belum diisi');
    expect(
      catalogKeySummary(const CatalogKeysDto(tmdb: false, mal: false)),
      'Kunci belum diisi',
    );
    expect(
      catalogKeySummary(const CatalogKeysDto(tmdb: true, mal: true)),
      'TMDB · MyAnimeList',
    );
  });

  test('a rejected key names the kind of key that is needed', () {
    final message = verdictMessage(
      KeyVerdictDto.rejected,
      CatalogServiceDto.tmdb,
    );
    expect(message, contains('API Read Access Token'));
  });

  testWidgets('a saved key becomes active and can be taken back', (
    tester,
  ) async {
    final gateway = await open(tester);
    await submit(tester, 'uji');
    expect(gateway.saved[CatalogServiceDto.tmdb], 'uji');
    expect(find.text('Kunci TMDB aktif.'), findsOneWidget);
    expect(find.text('uji'), findsNothing);
    await tester.tap(_inTmdb(find.text('Cabut kunci')));
    await tester.pumpAndSettle();
    expect(gateway.saved, isEmpty);
    expect(_inTmdb(find.byType(ShadInput)), findsOneWidget);
  });

  testWidgets('a rejected key is explained and not kept', (tester) async {
    final gateway = await open(tester);
    gateway.verdict = KeyVerdictDto.rejected;
    await submit(tester, 'salah');
    expect(gateway.saved, isEmpty);
    expect(find.textContaining('menolak kunci ini'), findsOneWidget);
  });

  testWidgets('an empty field asks nothing and the notices are shown', (
    tester,
  ) async {
    final gateway = await open(tester);
    await submit(tester, '  ');
    expect(gateway.saved, isEmpty);
    expect(find.text(tmdbNotice), findsOneWidget);
    expect(find.textContaining('JustWatch'), findsOneWidget);
  });
}
