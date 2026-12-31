import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/search/search_busy.dart';
import 'package:kolektaku/features/search/search_tab_screen.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../../support/screen_harness.dart';
import 'search_screen_scene.dart';
import 'search_support.dart';

bool _busy(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(SearchTabScreen)))
        .read(searchTabBusyProvider);

void main() {
  testWidgets('the bar runs while a search is on its way', (tester) async {
    final gate = Completer<void>();
    late ScreenHarness harness;
    await open(
      tester,
      prepare: (made) {
        harness = made;
        made.catalog.searchResult = page([card(1)]);
      },
    );
    expect(_busy(tester), isFalse);
    harness.catalog.onSearch = (_, _, _) async {
      await gate.future;
      return page([card(1)]);
    };
    await type(tester, 'frieren');
    expect(_busy(tester), isTrue);
    gate.complete();
    await tester.pumpAndSettle();
    expect(_busy(tester), isFalse);
  });

  testWidgets('comics and novels are asked as a side search', (tester) async {
    late ScreenHarness harness;
    await open(
      tester,
      prepare: (made) {
        harness = made;
        made.catalog.searchResult = page([card(1)]);
      },
    );
    await type(tester, 'frieren');
    expect(harness.catalog.besideAsks.toSet(), {
      MediaKindDto.manga,
      MediaKindDto.novel,
    });
  });
}
