import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/films/film_home.dart';
import 'package:kolektaku/features/key_prompt/key_prompt_dialog.dart';
import 'package:kolektaku/features/key_prompt/key_prompt_host.dart';
import 'package:kolektaku/features/key_prompt/key_prompt_providers.dart';
import 'package:kolektaku/features/settings/catalog_key_labels.dart';
import 'package:kolektaku/features/welcome/welcome_store.dart';
import 'package:kolektaku/platform/url_opener.dart';
import 'package:kolektaku/src/rust/dto/catalog_keys.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../support/screen_harness.dart';

class _Store implements WelcomeStore {
  bool done = false;

  @override
  Future<bool> seen() async => done;

  @override
  Future<void> markSeen() async => done = true;
}

class _Opener implements UrlOpener {
  final List<String> opened = [];

  @override
  Future<bool> open(String url) async {
    opened.add(url);
    return true;
  }
}

void main() {
  late ScreenHarness harness;
  late _Store store;
  late _Opener opener;

  setUp(() {
    harness = ScreenHarness();
    store = _Store();
    opener = _Opener();
  });

  Future<void> open(WidgetTester tester, {Size size = const Size(390, 844)}) =>
      harness.pump(
        tester,
        const KeyPromptHost(child: Text('beranda')),
        size: size,
        extra: [
          keyPromptStoreProvider.overrideWithValue(store),
          urlOpenerProvider.overrideWithValue(opener),
        ],
      );

  final prompt = find.byKey(const Key('key-prompt'));

  test('only the services without a key are asked for', () {
    expect(missingKeys(const CatalogKeysDto(tmdb: true, mal: false)), [
      CatalogServiceDto.mal,
    ]);
    expect(missingKeys(const CatalogKeysDto(tmdb: true, mal: true)), isEmpty);
    expect(
      keyPromptReason(CatalogServiceDto.values),
      contains('TMDB dan MyAnimeList'),
    );
  });

  testWidgets('the first open without keys explains how to get them', (
    tester,
  ) async {
    await open(tester);
    expect(prompt, findsOneWidget);
    expect(find.text(keyPromptTitle), findsOneWidget);
    for (final step in catalogKeyCopy(CatalogServiceDto.tmdb).steps) {
      expect(find.text(step), findsOneWidget);
    }
    await tester.tap(find.text('Ambil kunci'));
    expect(opener.opened, [catalogKeyCopy(CatalogServiceDto.tmdb).page]);
    expect(store.done, isTrue);
  });

  testWidgets('it is not shown again nor when both keys are there', (
    tester,
  ) async {
    store.done = true;
    await open(tester);
    expect(prompt, findsNothing);
    store.done = false;
    harness.catalogKeys.saved.addAll({
      CatalogServiceDto.tmdb: 'a',
      CatalogServiceDto.mal: 'b',
    });
    await tester.pumpWidget(const SizedBox());
    await open(tester);
    expect(prompt, findsNothing);
    expect(store.done, isFalse);
  });

  testWidgets('both keys are filled in from the same dialog', (tester) async {
    await open(tester);
    for (final service in CatalogServiceDto.values) {
      await tester.tap(find.byKey(Key('key-prompt-${service.name}')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(ShadInput), 'kunci');
      await tester.ensureVisible(find.text('Simpan kunci'));
      await tester.tap(find.text('Simpan kunci'));
      await tester.pumpAndSettle();
    }
    expect(harness.catalogKeys.saved, hasLength(2));
    await tester.tap(find.text('Selesai'));
    await tester.pumpAndSettle();
    expect(prompt, findsNothing);
  });

  testWidgets('a small screen can still reach the later button', (
    tester,
  ) async {
    await open(tester, size: const Size(320, 520));
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Nanti saja'));
    await tester.tap(find.text('Nanti saja'));
    await tester.pumpAndSettle();
    expect(prompt, findsNothing);
  });

  testWidgets('a new key loads the film rows again', (tester) async {
    await open(tester);
    final scope = ProviderScope.containerOf(tester.element(prompt));
    var loads = 0;
    scope.listen(filmHomeProvider, (_, _) => loads++);
    await tester.pumpAndSettle();
    loads = 0;
    await tester.enterText(find.byType(ShadInput), 'kunci');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Simpan kunci'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan kunci'));
    await tester.pumpAndSettle();
    expect(loads, greaterThan(0));
  });
}
